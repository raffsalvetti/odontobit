package config_test

import (
	"errors"
	"slices"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
)

func baseProductionEnv() map[string]string {
	return map[string]string{
		"APP_ENV":                  "production",
		"PORT":                     "8080",
		"DATABASE_URL_APP":         "postgres://odontobit_app:secret@10.0.0.1:5432/odontobit?sslmode=require",
		"DATABASE_URL_PROVISIONER": "postgres://odontobit_provisioner:secret@10.0.0.1:5432/odontobit?sslmode=require",
		"STORAGE_DRIVER":           "gcs",
		"TASKS_DRIVER":             "cloudtasks",
		"MAILER_DRIVER":            "resend",
		"INTERNAL_AUTH_MODE":       "oidc",
		"CORS_ALLOWED_ORIGINS":     "https://app.odontobit.com",
		"FIREBASE_PROJECT_ID":      "odontobit-prod",
		"LOG_LEVEL":                "info",
		"SMTP_HOST":                "",
		"SMTP_PORT":                "0",
		"LOCAL_STORAGE_DIR":        "",
		"LOCAL_STORAGE_BASE_URL":   "",
	}
}

func mapLookup(env map[string]string) func(string) (string, bool) {
	return func(key string) (string, bool) {
		v, ok := env[key]
		return v, ok
	}
}

func TestConfigFailFast(t *testing.T) {
	t.Run("CA-06_trava_fail_fast_impede_adaptadores_locais_fora_de_local", func(t *testing.T) {
		cases := []struct {
			name     string
			env      string
			variable string
			value    string
		}{
			{
				name:     "production_STORAGE_DRIVER_local",
				env:      "production",
				variable: "STORAGE_DRIVER",
				value:    "local",
			},
			{
				name:     "production_TASKS_DRIVER_inline",
				env:      "production",
				variable: "TASKS_DRIVER",
				value:    "inline",
			},
			{
				name:     "staging_INTERNAL_AUTH_MODE_local_static_token",
				env:      "staging",
				variable: "INTERNAL_AUTH_MODE",
				value:    "local-static-token",
			},
			{
				name:     "production_FIREBASE_AUTH_EMULATOR_HOST",
				env:      "production",
				variable: "FIREBASE_AUTH_EMULATOR_HOST",
				value:    "localhost:9099",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				env := baseProductionEnv()
				env["APP_ENV"] = tc.env
				env[tc.variable] = tc.value

				_, err := config.LoadFromEnv(mapLookup(env))
				if err == nil {
					t.Fatalf("esperava erro fail-fast para APP_ENV=%s com %s=%s", tc.env, tc.variable, tc.value)
				}
				if !errors.Is(err, config.ErrUnsafeLocalCfg) {
					t.Fatalf("esperava ErrUnsafeLocalCfg, obteve: %v", err)
				}
			})
		}

		// Garante que APP_ENV=local permite os adaptadores locais sem erro.
		localEnv := map[string]string{
			"APP_ENV":                      "local",
			"PORT":                         "8080",
			"DATABASE_URL_APP":             "postgres://odontobit_app:app_dev_only@localhost:5432/odontobit?sslmode=disable",
			"DATABASE_URL_PROVISIONER":     "postgres://odontobit_provisioner:provisioner_dev_only@localhost:5432/odontobit?sslmode=disable",
			"STORAGE_DRIVER":               "local",
			"LOCAL_STORAGE_DIR":            "./.local-data/storage",
			"LOCAL_STORAGE_BASE_URL":       "http://localhost:8080",
			"LOCAL_STORAGE_SIGNING_SECRET": "dev-secret",
			"TASKS_DRIVER":                 "inline",
			"MAILER_DRIVER":                "smtp",
			"SMTP_HOST":                    "localhost",
			"SMTP_PORT":                    "1025",
			"SMTP_FROM":                    "noreply@odontobit.local",
			"INTERNAL_AUTH_MODE":           "local-static-token",
			"LOCAL_INTERNAL_TOKEN":         "dev-token",
			"FIREBASE_AUTH_EMULATOR_HOST":  "localhost:9099",
			"CORS_ALLOWED_ORIGINS":         "http://localhost:3000",
		}
		if _, err := config.LoadFromEnv(mapLookup(localEnv)); err != nil {
			t.Fatalf("esperava configuração local válida sem erro, obteve: %v", err)
		}
	})
}

func TestConfigProvisionerAndInternalOIDC(t *testing.T) {
	t.Run("DATABASE_URL_PROVISIONER_ausente_retorna_ErrInvalidConfig", func(t *testing.T) {
		env := baseProductionEnv()
		delete(env, "DATABASE_URL_PROVISIONER")

		_, err := config.LoadFromEnv(mapLookup(env))
		if err == nil {
			t.Fatal("esperava erro quando DATABASE_URL_PROVISIONER está ausente")
		}
		if !errors.Is(err, config.ErrInvalidConfig) {
			t.Fatalf("esperava ErrInvalidConfig, obteve: %v", err)
		}
	})

	t.Run("carrega_INTERNAL_OIDC_AUDIENCE_e_INTERNAL_ALLOWED_SERVICE_ACCOUNTS", func(t *testing.T) {
		env := baseProductionEnv()
		env["INTERNAL_OIDC_AUDIENCE"] = "https://api.odontobit.com"
		env["INTERNAL_ALLOWED_SERVICE_ACCOUNTS"] = " ops-cli@odontobit.iam.gserviceaccount.com , tasks@odontobit.iam.gserviceaccount.com , "

		cfg, err := config.LoadFromEnv(mapLookup(env))
		if err != nil {
			t.Fatalf("configuração válida falhou: %v", err)
		}
		if cfg.InternalOIDCAudience != "https://api.odontobit.com" {
			t.Fatalf("InternalOIDCAudience=%q, esperava %q", cfg.InternalOIDCAudience, "https://api.odontobit.com")
		}
		wantSAs := []string{
			"ops-cli@odontobit.iam.gserviceaccount.com",
			"tasks@odontobit.iam.gserviceaccount.com",
		}
		if !slices.Equal(cfg.InternalAllowedServiceAccounts, wantSAs) {
			t.Fatalf("InternalAllowedServiceAccounts=%v, esperava %v", cfg.InternalAllowedServiceAccounts, wantSAs)
		}
	})

	t.Run("valida_documentos_legais_vigentes_e_rejeita_sha256_invalido", func(t *testing.T) {
		env := baseProductionEnv()
		env["INTERNAL_OIDC_AUDIENCE"] = "https://api.odontobit.com"

		cfg, err := config.LoadFromEnv(mapLookup(env))
		if err != nil {
			t.Fatalf("esperava defaults determinísticos válidos para LEGAL_*, obteve erro: %v", err)
		}
		if cfg.LegalTermsVersion != config.DefaultLegalTermsVersion || cfg.LegalTermsSHA256 != config.DefaultLegalTermsSHA256 {
			t.Fatalf("defaults de TERMS inesperados: version=%q sha256=%q", cfg.LegalTermsVersion, cfg.LegalTermsSHA256)
		}
		if cfg.LegalDPAVersion != config.DefaultLegalDPAVersion || cfg.LegalDPASHA256 != config.DefaultLegalDPASHA256 {
			t.Fatalf("defaults de DPA inesperados: version=%q sha256=%q", cfg.LegalDPAVersion, cfg.LegalDPASHA256)
		}

		invalidTerms := baseProductionEnv()
		invalidTerms["INTERNAL_OIDC_AUDIENCE"] = "https://api.odontobit.com"
		invalidTerms["LEGAL_TERMS_SHA256"] = "not-a-valid-sha256"
		if _, err := config.LoadFromEnv(mapLookup(invalidTerms)); !errors.Is(err, config.ErrInvalidConfig) {
			t.Fatalf("esperava ErrInvalidConfig para LEGAL_TERMS_SHA256 inválido, obteve: %v", err)
		}

		invalidDPA := baseProductionEnv()
		invalidDPA["INTERNAL_OIDC_AUDIENCE"] = "https://api.odontobit.com"
		invalidDPA["LEGAL_DPA_SHA256"] = "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz"
		if _, err := config.LoadFromEnv(mapLookup(invalidDPA)); !errors.Is(err, config.ErrInvalidConfig) {
			t.Fatalf("esperava ErrInvalidConfig para LEGAL_DPA_SHA256 não-hexadecimal, obteve: %v", err)
		}
	})
}
