package local_test

import (
	"bytes"
	"context"
	"errors"
	"io"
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

func TestLocalStorageExpandedDownloadAndCRUD(t *testing.T) {
	t.Run("CA-23_storage_local_expandido_download_e_crud_hmac", func(t *testing.T) {
		fixedNow := time.Date(2026, 12, 18, 12, 0, 0, 0, time.UTC)
		samplePNG := []byte{
			0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
			0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
		}

		// Garante também que PresignUpload preenche RequiredHeaders (Content-Type e x-goog-content-length-range)
		// e que /dev/storage/* não vaza no OpenAPI.
		dirCheck := t.TempDir()
		clientCheck, err := localstorage.NewClient(dirCheck, "http://example.local", "super-signing-secret")
		if err != nil {
			t.Fatalf("NewClient falhou: %v", err)
		}
		clientCheck.WithClock(func() time.Time { return fixedNow })

		var logBufCheck bytes.Buffer
		srvCheck := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger:            logging.NewLogger(&logBufCheck, nil),
			DevStorageHandler: clientCheck.Handler(),
		})
		openAPIYAML, err := srvCheck.API.OpenAPI().YAML()
		if err != nil {
			t.Fatalf("falha ao gerar OpenAPI YAML: %v", err)
		}
		if strings.Contains(string(openAPIYAML), "/dev/storage") {
			t.Fatalf("rota dev-only /dev/storage vazou para o contrato OpenAPI")
		}

		signedUp, err := clientCheck.PresignUpload(context.Background(), storage.UploadPresignRequest{
			ObjectKey:   "staging/t1/up-check",
			ContentType: "image/png",
			MaxBytes:    2097152,
			TTL:         10 * time.Minute,
		})
		if err != nil {
			t.Fatalf("PresignUpload falhou: %v", err)
		}
		if gotCT := signedUp.RequiredHeaders["Content-Type"]; gotCT != "image/png" {
			t.Fatalf("esperava RequiredHeaders[Content-Type]=image/png, obteve %q (headers=%v)", gotCT, signedUp.RequiredHeaders)
		}
		if gotRange := signedUp.RequiredHeaders["x-goog-content-length-range"]; gotRange != "0,2097152" {
			t.Fatalf("esperava RequiredHeaders[x-goog-content-length-range]=0,2097152, obteve %q", gotRange)
		}

		cases := []struct {
			condicao       string
			expectedStatus int
		}{
			{condicao: "url_assinada_valida", expectedStatus: http.StatusOK},
			{condicao: "assinatura_hmac_adulterada", expectedStatus: http.StatusForbidden},
			{condicao: "url_assinada_expirada", expectedStatus: http.StatusForbidden},
			{condicao: "chave_com_path_traversal", expectedStatus: http.StatusBadRequest},
			{condicao: "objeto_inexistente_assinado", expectedStatus: http.StatusNotFound},
		}

		for _, tc := range cases {
			t.Run(tc.condicao, func(t *testing.T) {
				ctx := context.Background()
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

				const objectKey = "tenants/t1/branding/logo-primary.png"
				putInfo, err := client.Put(ctx, objectKey, "image/png", bytes.NewReader(samplePNG))
				if err != nil {
					t.Fatalf("Put falhou: %v", err)
				}
				if putInfo.SizeBytes != int64(len(samplePNG)) {
					t.Fatalf("Put SizeBytes: esperava %d, obteve %d", len(samplePNG), putInfo.SizeBytes)
				}

				statInfo, err := client.Stat(ctx, objectKey)
				if err != nil {
					t.Fatalf("Stat falhou: %v", err)
				}
				if statInfo.SizeBytes != int64(len(samplePNG)) {
					t.Fatalf("Stat SizeBytes: esperava %d, obteve %d", len(samplePNG), statInfo.SizeBytes)
				}

				rc, getInfo, err := client.Get(ctx, objectKey)
				if err != nil {
					t.Fatalf("Get falhou: %v", err)
				}
				gotBytes, readErr := io.ReadAll(rc)
				_ = rc.Close()
				if readErr != nil {
					t.Fatalf("ReadAll(Get) falhou: %v", readErr)
				}
				if getInfo.SizeBytes != int64(len(samplePNG)) || !bytes.Equal(gotBytes, samplePNG) {
					t.Fatalf("Get retornou conteúdo divergente (size=%d)", getInfo.SizeBytes)
				}

				var downloadURL string
				switch tc.condicao {
				case "url_assinada_valida":
					signed, sErr := client.PresignDownload(ctx, storage.DownloadPresignRequest{
						ObjectKey:   objectKey,
						ContentType: "image/png",
						TTL:         10 * time.Minute,
					})
					if sErr != nil {
						t.Fatalf("PresignDownload falhou: %v", sErr)
					}
					if !strings.Contains(signed.URL, "/dev/storage/download") {
						t.Fatalf("esperava URL contendo /dev/storage/download, obteve %s", signed.URL)
					}
					downloadURL = signed.URL
				case "assinatura_hmac_adulterada":
					signed, sErr := client.PresignDownload(ctx, storage.DownloadPresignRequest{
						ObjectKey:   objectKey,
						ContentType: "image/png",
						TTL:         10 * time.Minute,
					})
					if sErr != nil {
						t.Fatalf("PresignDownload falhou: %v", sErr)
					}
					u, _ := url.Parse(signed.URL)
					q := u.Query()
					q.Set("sig", strings.Repeat("0", 64))
					u.RawQuery = q.Encode()
					downloadURL = u.String()
				case "url_assinada_expirada":
					signed, sErr := client.PresignDownload(ctx, storage.DownloadPresignRequest{
						ObjectKey:   objectKey,
						ContentType: "image/png",
						TTL:         5 * time.Minute,
					})
					if sErr != nil {
						t.Fatalf("PresignDownload falhou: %v", sErr)
					}
					now = fixedNow.Add(10 * time.Minute)
					downloadURL = signed.URL
				case "chave_com_path_traversal":
					q := url.Values{}
					q.Set("key", "../etc/passwd")
					q.Set("exp", "9999999999")
					q.Set("content_type", "image/png")
					q.Set("sig", "deadbeef")
					downloadURL = "http://example.local/dev/storage/download?" + q.Encode()
				case "objeto_inexistente_assinado":
					signed, sErr := client.PresignDownload(ctx, storage.DownloadPresignRequest{
						ObjectKey:   "tenants/t1/branding/nao-existe.png",
						ContentType: "image/png",
						TTL:         10 * time.Minute,
					})
					if sErr != nil {
						t.Fatalf("PresignDownload para objeto inexistente falhou: %v", sErr)
					}
					downloadURL = signed.URL
				}

				req := httptest.NewRequestWithContext(ctx, http.MethodGet, downloadURL, http.NoBody)
				rec := httptest.NewRecorder()
				srv.Router.ServeHTTP(rec, req)

				if rec.Code != tc.expectedStatus {
					t.Fatalf("condição %s: esperava status %d, obteve %d (body: %s)", tc.condicao, tc.expectedStatus, rec.Code, rec.Body.String())
				}

				if tc.expectedStatus == http.StatusOK {
					if !bytes.Equal(rec.Body.Bytes(), samplePNG) {
						t.Fatalf("bytes retornados no download não correspondem exatamente ao objeto gravado")
					}
					if gotCT := rec.Header().Get("Content-Type"); gotCT != "image/png" {
						t.Fatalf("esperava Content-Type=image/png, obteve %q", gotCT)
					}
					if gotNoSniff := rec.Header().Get("X-Content-Type-Options"); gotNoSniff != "nosniff" {
						t.Fatalf("esperava X-Content-Type-Options=nosniff, obteve %q", gotNoSniff)
					}
				}

				if err := client.Delete(ctx, objectKey); err != nil {
					t.Fatalf("Delete falhou: %v", err)
				}
				if _, err := client.Stat(ctx, objectKey); !errors.Is(err, storage.ErrObjectNotFound) {
					t.Fatalf("após Delete, esperava storage.ErrObjectNotFound no Stat, obteve %v", err)
				}
			})
		}
	})
}
