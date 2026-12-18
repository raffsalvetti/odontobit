package local

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/storage"
)

var (
	ErrInvalidKey     = errors.New("storage/local: chave de objeto inválida")
	ErrInvalidRequest = errors.New("storage/local: parâmetros de presign inválidos")
)

// Client implementa storage.Client com URLs assinadas HMAC-SHA256 exclusivamente para APP_ENV=local.
type Client struct {
	baseDir       string
	baseURL       string
	signingSecret []byte
	now           func() time.Time
}

var _ storage.Client = (*Client)(nil)

// NewClient cria o adaptador de armazenamento local em disco com assinatura HMAC-SHA256.
func NewClient(baseDir, baseURL, signingSecret string) (*Client, error) {
	if strings.TrimSpace(baseDir) == "" || strings.TrimSpace(signingSecret) == "" {
		return nil, ErrInvalidRequest
	}
	absDir, err := filepath.Abs(baseDir)
	if err != nil {
		return nil, fmt.Errorf("storage/local: diretório inválido: %w", err)
	}
	return &Client{
		baseDir:       absDir,
		baseURL:       strings.TrimRight(baseURL, "/"),
		signingSecret: []byte(signingSecret),
		now:           time.Now,
	}, nil
}

// WithClock permite injetar relógio determinístico em testes.
func (c *Client) WithClock(now func() time.Time) *Client {
	c.now = now
	return c
}

// PresignUpload gera uma URL assinada apontando para /dev/storage/upload.
func (c *Client) PresignUpload(_ context.Context, req storage.UploadPresignRequest) (storage.SignedURL, error) {
	if err := validateObjectKey(req.ObjectKey); err != nil {
		return storage.SignedURL{}, err
	}
	if req.MaxBytes <= 0 || req.TTL <= 0 {
		return storage.SignedURL{}, ErrInvalidRequest
	}

	contentType := strings.TrimSpace(req.ContentType)
	expiresAt := c.now().UTC().Add(req.TTL)
	expUnix := strconv.FormatInt(expiresAt.Unix(), 10)
	maxBytesStr := strconv.FormatInt(req.MaxBytes, 10)
	sig := c.sign(http.MethodPut, req.ObjectKey, expUnix, maxBytesStr, contentType)

	q := url.Values{}
	q.Set("key", req.ObjectKey)
	q.Set("exp", expUnix)
	q.Set("max_bytes", maxBytesStr)
	q.Set("content_type", contentType)
	q.Set("sig", sig)

	requiredHeaders := map[string]string{
		"x-goog-content-length-range": "0," + maxBytesStr,
	}
	if contentType != "" {
		requiredHeaders["Content-Type"] = contentType
	}

	return storage.SignedURL{
		URL:             c.baseURL + "/dev/storage/upload?" + q.Encode(),
		Method:          http.MethodPut,
		ExpiresAt:       expiresAt,
		RequiredHeaders: requiredHeaders,
	}, nil
}

// Handler retorna o http.Handler dev-only montado em /dev/storage/* diretamente no chi.
func (c *Client) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/upload", c.handleUpload)
	mux.HandleFunc("/download", c.handleDownload)
	return mux
}

// PresignDownload gera uma URL assinada temporária apontando para /dev/storage/download.
func (c *Client) PresignDownload(_ context.Context, req storage.DownloadPresignRequest) (storage.SignedURL, error) {
	if err := validateObjectKey(req.ObjectKey); err != nil {
		return storage.SignedURL{}, err
	}
	if req.TTL <= 0 {
		return storage.SignedURL{}, ErrInvalidRequest
	}

	contentType := strings.TrimSpace(req.ContentType)
	expiresAt := c.now().UTC().Add(req.TTL)
	expUnix := strconv.FormatInt(expiresAt.Unix(), 10)
	sig := c.sign(http.MethodGet, req.ObjectKey, expUnix, "", contentType)

	q := url.Values{}
	q.Set("key", req.ObjectKey)
	q.Set("exp", expUnix)
	if contentType != "" {
		q.Set("content_type", contentType)
	}
	q.Set("sig", sig)

	return storage.SignedURL{
		URL:       c.baseURL + "/dev/storage/download?" + q.Encode(),
		Method:    http.MethodGet,
		ExpiresAt: expiresAt,
	}, nil
}

// Stat consulta metadados de um objeto armazenado no diretório local.
func (c *Client) Stat(_ context.Context, objectKey string) (objInfo storage.ObjectInfo, err error) {
	if keyErr := validateObjectKey(objectKey); keyErr != nil {
		return storage.ObjectInfo{}, keyErr
	}
	destPath, err := c.safeDestPath(objectKey)
	if err != nil {
		return storage.ObjectInfo{}, err
	}
	info, err := os.Stat(destPath)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return storage.ObjectInfo{}, storage.ErrObjectNotFound
		}
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao consultar objeto: %w", err)
	}
	if info.IsDir() {
		return storage.ObjectInfo{}, storage.ErrObjectNotFound
	}

	f, openErr := os.Open(destPath) // #nosec G304 -- caminho validado por validateObjectKey e safeDestPath
	if openErr != nil {
		if errors.Is(openErr, os.ErrNotExist) {
			return storage.ObjectInfo{}, storage.ErrObjectNotFound
		}
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao abrir objeto: %w", openErr)
	}
	defer func() {
		if closeErr := f.Close(); closeErr != nil && err == nil {
			err = fmt.Errorf("storage/local: falha ao fechar objeto: %w", closeErr)
		}
	}()

	ct := detectContentTypeFromReader(f)
	return storage.ObjectInfo{
		Key:         objectKey,
		SizeBytes:   info.Size(),
		ContentType: ct,
	}, nil
}

// Get abre um objeto armazenado para leitura controlada pelo chamador.
func (c *Client) Get(_ context.Context, objectKey string) (io.ReadCloser, storage.ObjectInfo, error) {
	if err := validateObjectKey(objectKey); err != nil {
		return nil, storage.ObjectInfo{}, err
	}
	destPath, err := c.safeDestPath(objectKey)
	if err != nil {
		return nil, storage.ObjectInfo{}, err
	}
	f, err := os.Open(destPath) // #nosec G304 -- caminho validado por validateObjectKey e safeDestPath
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return nil, storage.ObjectInfo{}, storage.ErrObjectNotFound
		}
		return nil, storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao abrir objeto: %w", err)
	}

	info, err := f.Stat()
	if err != nil || info.IsDir() {
		if closeErr := f.Close(); closeErr != nil && err == nil {
			return nil, storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao fechar objeto: %w", closeErr)
		}
		if err == nil {
			return nil, storage.ObjectInfo{}, storage.ErrObjectNotFound
		}
		return nil, storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao inspecionar objeto: %w", err)
	}

	ct := detectContentTypeFromReader(f)
	if _, seekErr := f.Seek(0, io.SeekStart); seekErr != nil {
		if closeErr := f.Close(); closeErr != nil {
			return nil, storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao reposicionar/fechar leitura: %w", errors.Join(seekErr, closeErr))
		}
		return nil, storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao reposicionar leitura: %w", seekErr)
	}

	return f, storage.ObjectInfo{
		Key:         objectKey,
		SizeBytes:   info.Size(),
		ContentType: ct,
	}, nil
}

// Put grava atomicamente um objeto no diretório local de armazenamento.
func (c *Client) Put(_ context.Context, objectKey, contentType string, data io.Reader) (objInfo storage.ObjectInfo, err error) {
	if keyErr := validateObjectKey(objectKey); keyErr != nil {
		return storage.ObjectInfo{}, keyErr
	}
	if data == nil {
		return storage.ObjectInfo{}, ErrInvalidRequest
	}
	destPath, err := c.safeDestPath(objectKey)
	if err != nil {
		return storage.ObjectInfo{}, err
	}
	dir := filepath.Dir(destPath)
	if mkErr := os.MkdirAll(dir, 0o750); mkErr != nil {
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao criar diretório: %w", mkErr)
	}

	tmp, err := os.CreateTemp(dir, ".tmp-put-*")
	if err != nil {
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao criar arquivo temporário: %w", err)
	}
	tmpName := tmp.Name()
	cleanup := true
	defer func() {
		if !cleanup {
			return
		}
		if closeErr := tmp.Close(); closeErr != nil && err == nil {
			err = fmt.Errorf("storage/local: falha ao fechar arquivo temporário: %w", closeErr)
		}
		if rmErr := os.Remove(tmpName); rmErr != nil && !errors.Is(rmErr, os.ErrNotExist) && err == nil {
			err = fmt.Errorf("storage/local: falha ao remover arquivo temporário: %w", rmErr)
		}
	}()

	written, err := io.Copy(tmp, data)
	if err != nil {
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao gravar objeto: %w", err)
	}
	if chmodErr := tmp.Chmod(0o600); chmodErr != nil {
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao definir permissões do objeto: %w", chmodErr)
	}
	if closeErr := tmp.Close(); closeErr != nil {
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao fechar arquivo temporário: %w", closeErr)
	}
	if renameErr := os.Rename(tmpName, destPath); renameErr != nil {
		return storage.ObjectInfo{}, fmt.Errorf("storage/local: falha ao promover arquivo temporário: %w", renameErr)
	}
	cleanup = false

	return storage.ObjectInfo{
		Key:         objectKey,
		SizeBytes:   written,
		ContentType: strings.TrimSpace(contentType),
	}, nil
}

// Delete remove um objeto armazenado no diretório local.
func (c *Client) Delete(_ context.Context, objectKey string) error {
	if err := validateObjectKey(objectKey); err != nil {
		return err
	}
	destPath, err := c.safeDestPath(objectKey)
	if err != nil {
		return err
	}
	if err := os.Remove(destPath); err != nil && !errors.Is(err, os.ErrNotExist) {
		return fmt.Errorf("storage/local: falha ao remover objeto: %w", err)
	}
	return nil
}

func (c *Client) handleDownload(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet && r.Method != http.MethodHead {
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		return
	}

	q := r.URL.Query()
	key := q.Get("key")
	if err := validateObjectKey(key); err != nil {
		http.Error(w, "invalid object key", http.StatusBadRequest)
		return
	}

	expStr := q.Get("exp")
	contentType := q.Get("content_type")
	providedSig := q.Get("sig")

	expUnix, err := strconv.ParseInt(expStr, 10, 64)
	if err != nil {
		http.Error(w, "invalid expiration", http.StatusForbidden)
		return
	}

	expectedSig := c.sign(http.MethodGet, key, expStr, "", contentType)
	if !hmac.Equal([]byte(providedSig), []byte(expectedSig)) {
		http.Error(w, "invalid signature", http.StatusForbidden)
		return
	}

	if c.now().UTC().Unix() > expUnix {
		http.Error(w, "signed url expired", http.StatusForbidden)
		return
	}

	destPath, err := c.safeDestPath(key)
	if err != nil {
		http.Error(w, "invalid object path", http.StatusBadRequest)
		return
	}

	info, err := os.Stat(destPath)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			http.Error(w, "object not found", http.StatusNotFound)
			return
		}
		http.Error(w, "failed reading object metadata", http.StatusInternalServerError)
		return
	}
	if info.IsDir() {
		http.Error(w, "object not found", http.StatusNotFound)
		return
	}

	data, err := os.ReadFile(destPath) // #nosec G304 -- caminho validado por validateObjectKey e safeDestPath
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			http.Error(w, "object not found", http.StatusNotFound)
			return
		}
		http.Error(w, "failed reading object", http.StatusInternalServerError)
		return
	}

	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("Content-Type", safeDownloadContentType(contentType, data))
	w.Header().Set("Cache-Control", "private, no-store")
	w.WriteHeader(http.StatusOK)
	if r.Method != http.MethodHead {
		if _, writeErr := w.Write(data); writeErr != nil {
			return
		}
	}
}

func (c *Client) handleUpload(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPut {
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		return
	}

	q := r.URL.Query()
	key := q.Get("key")
	if err := validateObjectKey(key); err != nil {
		http.Error(w, "invalid object key", http.StatusBadRequest)
		return
	}

	expStr := q.Get("exp")
	maxBytesStr := q.Get("max_bytes")
	contentType := q.Get("content_type")
	providedSig := q.Get("sig")

	expUnix, err := strconv.ParseInt(expStr, 10, 64)
	if err != nil {
		http.Error(w, "invalid expiration", http.StatusForbidden)
		return
	}
	maxBytes, err := strconv.ParseInt(maxBytesStr, 10, 64)
	if err != nil || maxBytes <= 0 {
		http.Error(w, "invalid max_bytes", http.StatusForbidden)
		return
	}

	expectedSig := c.sign(http.MethodPut, key, expStr, maxBytesStr, contentType)
	if !hmac.Equal([]byte(providedSig), []byte(expectedSig)) {
		http.Error(w, "invalid signature", http.StatusForbidden)
		return
	}

	if c.now().UTC().Unix() > expUnix {
		http.Error(w, "signed url expired", http.StatusForbidden)
		return
	}

	if contentType != "" {
		gotCT := normalizeMediaType(r.Header.Get("Content-Type"))
		if gotCT == "" || gotCT != normalizeMediaType(contentType) {
			http.Error(w, "content type mismatch", http.StatusForbidden)
			return
		}
	}
	if gotRange := strings.TrimSpace(r.Header.Get("x-goog-content-length-range")); gotRange != "" {
		if gotRange != "0,"+maxBytesStr {
			http.Error(w, "content length range mismatch", http.StatusForbidden)
			return
		}
	}

	// Lê no máximo maxBytes+1 em memória antes de tocar no diretório baseDir,
	// garantindo zero arquivos residuais quando o payload ultrapassa o limite.
	limitedReader := io.LimitReader(r.Body, maxBytes+1)
	data, err := io.ReadAll(limitedReader)
	if err != nil {
		http.Error(w, "failed reading upload body", http.StatusBadRequest)
		return
	}
	if int64(len(data)) > maxBytes {
		http.Error(w, "payload exceeds max_bytes", http.StatusRequestEntityTooLarge)
		return
	}

	destPath, err := c.safeDestPath(key)
	if err != nil {
		http.Error(w, "invalid object path", http.StatusBadRequest)
		return
	}

	if err := os.MkdirAll(filepath.Dir(destPath), 0o750); err != nil {
		http.Error(w, "failed preparing storage directory", http.StatusInternalServerError)
		return
	}

	if err := os.WriteFile(destPath, data, 0o600); err != nil {
		http.Error(w, "failed writing object", http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusOK)
}

func (c *Client) sign(method, key, exp, maxBytes, contentType string) string {
	mac := hmac.New(sha256.New, c.signingSecret)
	_, _ = mac.Write([]byte(strings.Join([]string{method, key, exp, maxBytes, contentType}, "\n")))
	return hex.EncodeToString(mac.Sum(nil))
}

func (c *Client) safeDestPath(key string) (string, error) {
	joined := filepath.Clean(filepath.Join(c.baseDir, filepath.FromSlash(key)))
	rel, err := filepath.Rel(c.baseDir, joined)
	if err != nil {
		return "", ErrInvalidKey
	}
	if rel == "." || rel == ".." || strings.HasPrefix(rel, ".."+string(os.PathSeparator)) || filepath.IsAbs(rel) {
		return "", ErrInvalidKey
	}
	return joined, nil
}

func validateObjectKey(key string) error {
	if strings.TrimSpace(key) == "" {
		return ErrInvalidKey
	}
	if strings.ContainsAny(key, "\\\x00") || strings.HasPrefix(key, "/") {
		return ErrInvalidKey
	}
	for _, seg := range strings.Split(key, "/") {
		if seg == "" || seg == "." || seg == ".." {
			return ErrInvalidKey
		}
	}
	cleaned := path.Clean(key)
	if cleaned != key || strings.HasPrefix(cleaned, "..") {
		return ErrInvalidKey
	}
	return nil
}

func detectContentTypeFromReader(r io.Reader) string {
	var buf [512]byte
	n, err := io.ReadFull(r, buf[:])
	if err != nil && !errors.Is(err, io.EOF) && !errors.Is(err, io.ErrUnexpectedEOF) {
		return "application/octet-stream"
	}
	if n == 0 {
		return "application/octet-stream"
	}
	return http.DetectContentType(buf[:n])
}

func normalizeMediaType(raw string) string {
	ct := strings.ToLower(strings.TrimSpace(raw))
	if idx := strings.Index(ct, ";"); idx >= 0 {
		ct = strings.TrimSpace(ct[:idx])
	}
	return ct
}

func safeDownloadContentType(requested string, data []byte) string {
	switch normalizeMediaType(requested) {
	case "image/png", "image/jpeg", "application/pdf", "application/octet-stream":
		return normalizeMediaType(requested)
	}
	detected := http.DetectContentType(data)
	switch detected {
	case "image/png", "image/jpeg", "application/pdf":
		return detected
	default:
		return "application/octet-stream"
	}
}
