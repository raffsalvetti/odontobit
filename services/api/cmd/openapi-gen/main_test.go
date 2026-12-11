package main

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
)

func TestOpenAPIGenContractAndDrift(t *testing.T) {
	specPath := filepath.Join("..", "..", "..", "..", "docs", "api", "openapi.yaml")

	t.Run("CA-15_openapi_gen_check_valida_OpenAPI_3_1_sem_rotas_dev_only", func(t *testing.T) {
		if err := CheckDrift(specPath); err != nil {
			t.Fatalf("CheckDrift falhou contra %s: %v", specPath, err)
		}

		data, err := os.ReadFile(specPath)
		if err != nil {
			t.Fatalf("falha ao ler %s: %v", specPath, err)
		}
		content := string(data)
		if !strings.Contains(content, "openapi: 3.1.") {
			t.Fatalf("esperava declaração OpenAPI 3.1.x em %s", specPath)
		}
		if strings.Contains(content, "/dev/storage/") {
			t.Fatalf("rotas dev-only /dev/storage/* vazaram para %s", specPath)
		}
	})

	t.Run("CA-16_verificacao_de_drift_detecta_divergencia", func(t *testing.T) {
		tmpFile := filepath.Join(t.TempDir(), "divergent-openapi.yaml")
		if err := os.WriteFile(tmpFile, []byte("openapi: 3.1.0\ninfo:\n  title: Divergent\n  version: 0.0.0\n"), 0o600); err != nil {
			t.Fatalf("falha ao criar YAML temporário: %v", err)
		}

		if err := CheckDrift(tmpFile); !errors.Is(err, errOpenAPIDrift) {
			t.Fatalf("esperava errOpenAPIDrift para YAML divergente, obteve: %v", err)
		}
	})

	t.Run("rotas_internas_hidden_nao_vazam_para_openapi_yaml", func(t *testing.T) {
		generated, err := GenerateYAML()
		if err != nil {
			t.Fatalf("GenerateYAML falhou: %v", err)
		}
		if strings.Contains(string(generated), "/internal/v1/") {
			t.Fatalf("rotas internas /internal/v1/* vazaram no YAML gerado por cmd/openapi-gen")
		}

		srv := platformhttp.NewServer(platformhttp.ServerOptions{})
		provisioning.RegisterInternalRoutes(
			srv.API,
			platformhttp.InternalAuthMiddleware(srv.API, nil, nil),
			nil,
		)

		withInternalYAML, err := srv.API.OpenAPI().YAML()
		if err != nil {
			t.Fatalf("falha ao serializar srv.API.OpenAPI().YAML() com rotas internas registradas: %v", err)
		}
		if strings.Contains(string(withInternalYAML), "/internal/v1/") {
			t.Fatalf("rotas internas /internal/v1/* vazaram em srv.API.OpenAPI().YAML() mesmo com Hidden: true")
		}
	})
}
