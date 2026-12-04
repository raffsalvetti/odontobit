package main

import (
	"bytes"
	"errors"
	"flag"
	"fmt"
	"os"
	"path/filepath"

	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
)

var errOpenAPIDrift = errors.New("openapi-gen: drift detectado entre código Huma v2 e docs/api/openapi.yaml")

// GenerateYAML gera o contrato OpenAPI 3.1 canônico em YAML a partir dos tipos Huma v2.
func GenerateYAML() ([]byte, error) {
	srv := platformhttp.NewServer(platformhttp.ServerOptions{})
	raw, err := srv.API.OpenAPI().YAML()
	if err != nil {
		return nil, fmt.Errorf("openapi-gen: falha ao serializar OpenAPI 3.1: %w", err)
	}
	if !bytes.HasSuffix(raw, []byte("\n")) {
		raw = append(raw, '\n')
	}
	return raw, nil
}

// GenerateYAML30 gera fallback OpenAPI 3.0.3 para integradores externos (ADR-0004).
func GenerateYAML30() ([]byte, error) {
	srv := platformhttp.NewServer(platformhttp.ServerOptions{})
	raw, err := srv.API.OpenAPI().DowngradeYAML()
	if err != nil {
		return nil, fmt.Errorf("openapi-gen: falha ao serializar OpenAPI 3.0.3: %w", err)
	}
	if !bytes.HasSuffix(raw, []byte("\n")) {
		raw = append(raw, '\n')
	}
	return raw, nil
}

// CheckDrift compara o contrato OpenAPI 3.1 gerado pelo Huma v2 contra o arquivo YAML versionado.
func CheckDrift(specPath string) error {
	expected, err := GenerateYAML()
	if err != nil {
		return err
	}

	cleanPath := filepath.Clean(specPath)
	current, err := os.ReadFile(cleanPath) //nolint:gosec // G304: caminho explícito fornecido à CLI openapi-gen em build/CI.
	if err != nil {
		return fmt.Errorf("%w: falha ao ler %s: %w", errOpenAPIDrift, specPath, err)
	}

	if !bytes.Equal(bytes.TrimSpace(expected), bytes.TrimSpace(current)) {
		return fmt.Errorf("%w (%s está desatualizado; execute 'go run ./cmd/openapi-gen')", errOpenAPIDrift, specPath)
	}

	return nil
}

func main() {
	check := flag.Bool("check", false, "verifica drift sem sobrescrever o arquivo")
	downgrade30 := flag.Bool("downgrade-30", false, "exporta OpenAPI 3.0.3 (fallback para integradores externos)")
	out := flag.String("out", filepath.Join("..", "..", "docs", "api", "openapi.yaml"), "caminho do arquivo OpenAPI")
	flag.Parse()

	if *check {
		if err := CheckDrift(*out); err != nil {
			fmt.Fprintf(os.Stderr, "%v\n", err)
			os.Exit(1)
		}
		return
	}

	var (
		data []byte
		err  error
	)
	if *downgrade30 {
		data, err = GenerateYAML30()
	} else {
		data, err = GenerateYAML()
	}
	if err != nil {
		fmt.Fprintf(os.Stderr, "%v\n", err)
		os.Exit(1)
	}

	if err := os.MkdirAll(filepath.Dir(*out), 0o750); err != nil {
		fmt.Fprintf(os.Stderr, "falha ao criar diretório para %s: %v\n", *out, err)
		os.Exit(1)
	}
	if err := os.WriteFile(*out, data, 0o600); err != nil {
		fmt.Fprintf(os.Stderr, "falha ao gravar %s: %v\n", *out, err)
		os.Exit(1)
	}
}
