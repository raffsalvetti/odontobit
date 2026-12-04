package local_test

import (
	"bytes"
	"context"
	"io/fs"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/storage"
	localstorage "github.com/raffsalvetti/odontobit/services/api/internal/platform/storage/local"
)

func countFilesInDir(t *testing.T, dir string) int {
	t.Helper()
	count := 0
	err := filepath.WalkDir(dir, func(_ string, d fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		if !d.IsDir() {
			count++
		}
		return nil
	})
	if err != nil && !os.IsNotExist(err) {
		t.Fatalf("falha ao inspecionar diretório %s: %v", dir, err)
	}
	return count
}

func TestLocalStorageSignedUploads(t *testing.T) {
	t.Run("CA-12_storage_local_aceita_PUT_valido_via_URL_assinada_HMAC", func(t *testing.T) {
		dir := t.TempDir()
		fixedNow := time.Date(2026, 12, 4, 18, 0, 0, 0, time.UTC)

		client, err := localstorage.NewClient(dir, "http://example.local", "super-signing-secret")
		if err != nil {
			t.Fatalf("NewClient falhou: %v", err)
		}
		client.WithClock(func() time.Time { return fixedNow })

		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger:            logging.NewLogger(&logBuf, nil),
			DevStorageHandler: client.Handler(),
		})

		signed, err := client.PresignUpload(context.Background(), storage.UploadPresignRequest{
			ObjectKey:   "staging/t1/up1",
			ContentType: "application/octet-stream",
			MaxBytes:    1024,
			TTL:         5 * time.Minute,
		})
		if err != nil {
			t.Fatalf("PresignUpload falhou: %v", err)
		}
		if !strings.Contains(signed.URL, "/dev/storage/") {
			t.Fatalf("esperava URL contendo /dev/storage/, obteve %s", signed.URL)
		}

		payload := bytes.Repeat([]byte("A"), 512)
		req := httptest.NewRequestWithContext(context.Background(), http.MethodPut, signed.URL, bytes.NewReader(payload))
		req.Header.Set("Content-Type", "application/octet-stream")
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusOK {
			t.Fatalf("esperava status 200, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		storedPath := filepath.Join(dir, "staging", "t1", "up1")
		data, err := os.ReadFile(storedPath)
		if err != nil {
			t.Fatalf("arquivo esperado não encontrado em %s: %v", storedPath, err)
		}
		if len(data) != 512 {
			t.Fatalf("esperava 512 bytes gravados, obteve %d", len(data))
		}
	})

	t.Run("CA-13_storage_local_bloqueia_violacoes_sem_arquivo_residual", func(t *testing.T) {
		fixedNow := time.Date(2026, 12, 4, 18, 0, 0, 0, time.UTC)

		cases := []struct {
			name           string
			key            string
			violation      string
			expectedStatus int
		}{
			{
				name:           "assinatura_adulterada",
				key:            "staging/t1/up1",
				violation:      "assinatura_adulterada",
				expectedStatus: http.StatusForbidden,
			},
			{
				name:           "ttl_expirado",
				key:            "staging/t1/up1",
				violation:      "ttl_expirado",
				expectedStatus: http.StatusForbidden,
			},
			{
				name:           "payload_2048_acima_1024",
				key:            "staging/t1/up1",
				violation:      "payload_2048_acima_1024",
				expectedStatus: http.StatusRequestEntityTooLarge,
			},
			{
				name:           "path_traversal",
				key:            "../etc/escape",
				violation:      "path_traversal",
				expectedStatus: http.StatusBadRequest,
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				dir := t.TempDir()
				now := fixedNow

				client, err := localstorage.NewClient(dir, "http://example.local", "super-signing-secret")
				if err != nil {
					t.Fatalf("NewClient falhou: %v", err)
				}
				client.WithClock(func() time.Time { return now })

				var logBuf bytes.Buffer
				srv := platformhttp.NewServer(platformhttp.ServerOptions{
					Logger:            logging.NewLogger(&logBuf, nil),
					DevStorageHandler: client.Handler(),
				})

				var targetURL string
				payload := bytes.Repeat([]byte("X"), 512)

				if tc.violation == "path_traversal" {
					q := url.Values{}
					q.Set("key", tc.key)
					q.Set("exp", "9999999999")
					q.Set("max_bytes", "1024")
					q.Set("content_type", "application/octet-stream")
					q.Set("sig", "deadbeef")
					targetURL = "http://example.local/dev/storage/upload?" + q.Encode()
				} else {
					signed, pErr := client.PresignUpload(context.Background(), storage.UploadPresignRequest{
						ObjectKey:   tc.key,
						ContentType: "application/octet-stream",
						MaxBytes:    1024,
						TTL:         5 * time.Minute,
					})
					if pErr != nil {
						t.Fatalf("PresignUpload falhou: %v", pErr)
					}
					targetURL = signed.URL

					switch tc.violation {
					case "assinatura_adulterada":
						u, _ := url.Parse(targetURL)
						q := u.Query()
						q.Set("sig", "0000000000000000000000000000000000000000000000000000000000000000")
						u.RawQuery = q.Encode()
						targetURL = u.String()
					case "ttl_expirado":
						now = fixedNow.Add(10 * time.Minute)
					case "payload_2048_acima_1024":
						payload = bytes.Repeat([]byte("Z"), 2048)
					}
				}

				req := httptest.NewRequestWithContext(context.Background(), http.MethodPut, targetURL, bytes.NewReader(payload))
				req.Header.Set("Content-Type", "application/octet-stream")
				rec := httptest.NewRecorder()
				srv.Router.ServeHTTP(rec, req)

				if rec.Code != tc.expectedStatus {
					t.Fatalf("violação %s: esperava status %d, obteve %d (body: %s)", tc.violation, tc.expectedStatus, rec.Code, rec.Body.String())
				}
				if gotFiles := countFilesInDir(t, dir); gotFiles != 0 {
					t.Fatalf("violação %s: esperava 0 arquivos residuais no disco, encontrou %d", tc.violation, gotFiles)
				}
			})
		}
	})
}
