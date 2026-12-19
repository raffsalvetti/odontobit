package clinicprofile_test

import (
	"bytes"
	"errors"
	"image"
	"image/color"
	"image/png"
	"strings"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicprofile"
)

func buildValidPNGRect(t *testing.T, width, height int) []byte {
	t.Helper()
	img := image.NewNRGBA(image.Rect(0, 0, width, height))
	img.SetNRGBA(0, 0, color.NRGBA{R: 30, G: 64, B: 175, A: 255})
	var buf bytes.Buffer
	if err := png.Encode(&buf, img); err != nil {
		t.Fatalf("falha ao codificar PNG %dx%d: %v", width, height, err)
	}
	return buf.Bytes()
}

func TestVerifyBrandingImageDimensionBoundsRegression(t *testing.T) {
	t.Run("P0_rejeita_PNG_decodificavel_4097x1_e_1x4097_pela_regra_4096", func(t *testing.T) {
		cases := []struct {
			name   string
			width  int
			height int
		}{
			{name: "largura_4097x1", width: clinicprofile.MaxLogoDimension + 1, height: 1},
			{name: "altura_1x4097", width: 1, height: clinicprofile.MaxLogoDimension + 1},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				validDecodablePNG := buildValidPNGRect(t, tc.width, tc.height)
				if _, decErr := png.Decode(bytes.NewReader(validDecodablePNG)); decErr != nil {
					t.Fatalf("pré-condição falhou: PNG %dx%d deveria ser decodificável por png.Decode: %v", tc.width, tc.height, decErr)
				}

				_, err := clinicprofile.VerifyBrandingImage("image/png", validDecodablePNG)
				if err == nil {
					t.Fatalf("esperava rejeição para PNG %dx%d acima de %d", tc.width, tc.height, clinicprofile.MaxLogoDimension)
				}
				if !errors.Is(err, clinicprofile.ErrValidation) {
					t.Fatalf("esperava ErrValidation, obteve: %v", err)
				}
				if !strings.Contains(err.Error(), "4096") {
					t.Fatalf("esperava mensagem explícita de dimensões máximas (4096), obteve: %q", err.Error())
				}
			})
		}
	})

	t.Run("P0_aceita_PNG_no_limite_exato_4096x1", func(t *testing.T) {
		borderlinePNG := buildValidPNGRect(t, clinicprofile.MaxLogoDimension, 1)
		got, err := clinicprofile.VerifyBrandingImage("image/png", borderlinePNG)
		if err != nil {
			t.Fatalf("esperava aceitação no limite exato 4096x1, obteve: %v", err)
		}
		if got.Width != clinicprofile.MaxLogoDimension || got.Height != 1 {
			t.Fatalf("dimensões inesperadas: %dx%d", got.Width, got.Height)
		}
	})

	t.Run("P0_ihdr_5000x5000_sem_idat_falha_especificamente_em_DecodeConfig_por_dimensoes", func(t *testing.T) {
		ihdrOnlyBomb := buildPNGImageBombHeader(5000, 5000)
		_, err := clinicprofile.VerifyBrandingImage("image/png", ihdrOnlyBomb)
		if err == nil {
			t.Fatal("esperava rejeição para PNG IHDR 5000x5000")
		}
		if !errors.Is(err, clinicprofile.ErrValidation) {
			t.Fatalf("esperava ErrValidation, obteve: %v", err)
		}
		if !strings.Contains(err.Error(), "4096") {
			t.Fatalf("esperava falha explícita da trava de dimensões (4096) em DecodeConfig antes de image.Decode, obteve: %q", err.Error())
		}
	})
}
