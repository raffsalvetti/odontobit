package config_test

import (
	"errors"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
)

func TestConfigRequiresInternalOIDCAudienceOutsideLocal(t *testing.T) {
	for _, appEnv := range []string{"staging", "production"} {
		t.Run(appEnv, func(t *testing.T) {
			env := map[string]string{
				"APP_ENV":                  appEnv,
				"PORT":                     "8080",
				"DATABASE_URL_APP":         "postgres://odontobit_app:secret@10.0.0.1:5432/odontobit?sslmode=require",
				"DATABASE_URL_PROVISIONER": "postgres://odontobit_provisioner:secret@10.0.0.1:5432/odontobit?sslmode=require",
				"STORAGE_DRIVER":           "gcs",
				"TASKS_DRIVER":             "cloudtasks",
				"MAILER_DRIVER":            "resend",
				"INTERNAL_AUTH_MODE":       "oidc",
			}

			_, err := config.LoadFromEnv(mapLookup(env))
			if !errors.Is(err, config.ErrInvalidConfig) {
				t.Fatalf("esperava ErrInvalidConfig sem INTERNAL_OIDC_AUDIENCE em APP_ENV=%s, obteve: %v", appEnv, err)
			}
		})
	}
}
