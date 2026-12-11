package platformhttp_test

import (
	"context"
	"errors"
	"testing"

	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
)

func TestOIDCTokenVerifierRejectsMissingAudience(t *testing.T) {
	verifier := platformhttp.NewOIDCTokenVerifier(
		"https://api.odontobit.com",
		[]string{"ops@odontobit.com"},
		func(_ context.Context, _, _ string) (platformhttp.OIDCClaims, error) {
			return platformhttp.OIDCClaims{
				Email:         "ops@odontobit.com",
				EmailVerified: true,
				Subject:       "sub-ops",
				Audience:      "",
			}, nil
		},
	)

	_, err := verifier.Verify(context.Background(), "token-without-aud")
	if !errors.Is(err, platformhttp.ErrInternalAuthInvalid) {
		t.Fatalf("esperava ErrInternalAuthInvalid quando claim aud está ausente, obteve: %v", err)
	}
}
