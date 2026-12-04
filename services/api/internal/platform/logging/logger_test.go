package logging_test

import (
	"bytes"
	"log/slog"
	"strings"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
)

func TestLoggerSecretRedaction(t *testing.T) {
	t.Run("CA-07_logs_slog_nunca_vazam_segredos_ou_tokens", func(t *testing.T) {
		var buf bytes.Buffer
		logger := logging.NewLogger(&buf, slog.LevelDebug)

		logger.Error(
			"falha ao conectar ou autenticar",
			slog.String("error", "DATABASE_URL=postgres://user:supersecret@localhost:5432/db"),
			slog.String("authorization", "Bearer jwt.secreto.123"),
			slog.String("header_raw", "Authorization: Bearer jwt.secreto.123"),
			slog.String("database_url", "postgres://user:supersecret@localhost:5432/db"),
		)

		output := buf.String()
		if output == "" {
			t.Fatalf("esperava saída de log não vazia")
		}
		if strings.Contains(output, "supersecret") {
			t.Fatalf("logger vazou senha de DATABASE_URL: %s", output)
		}
		if strings.Contains(output, "jwt.secreto.123") {
			t.Fatalf("logger vazou token Bearer JWT: %s", output)
		}
	})
}
