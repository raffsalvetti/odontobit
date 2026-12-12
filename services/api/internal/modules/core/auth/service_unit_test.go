package auth_test

import (
	"context"
	"testing"

	"github.com/google/uuid"

	coreauth "github.com/raffsalvetti/odontobit/services/api/internal/modules/core/auth"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

func TestNewServiceInitializesNilLocalizationRegistry(t *testing.T) {
	svc := coreauth.NewService(coreauth.ServiceDeps{
		LocalizationRegistry: nil,
	})

	bootstrap, err := svc.GetMe(context.Background(), platformauth.AccessContext{
		SessionID:    uuid.Must(uuid.NewV7()),
		TenantID:     uuid.Must(uuid.NewV7()),
		TenantStatus: platformauth.TenantStatusActive,
		CountryCode:  "BR",
		Locale:       "pt-BR",
		CurrencyCode: "BRL",
		Timezone:     "America/Sao_Paulo",
		EnabledModules: map[string]bool{
			"MOD-CORE": true,
		},
	})
	if err != nil {
		t.Fatalf("GetMe retornou erro inesperado: %v", err)
	}
	if bootstrap.Localization.CountryCode == "" || !bootstrap.Localization.IsGenericFallback {
		t.Fatalf("esperava fallback GENERIC válido quando LocalizationRegistry=nil, obteve %+v", bootstrap.Localization)
	}
}
