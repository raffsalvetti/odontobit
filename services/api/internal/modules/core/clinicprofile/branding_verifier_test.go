package clinicprofile_test

import (
	"bytes"
	"encoding/binary"
	"errors"
	"hash/crc32"
	"image"
	"image/color"
	"image/jpeg"
	"image/png"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicprofile"
)

func buildValidPNG(t *testing.T, width, height int) []byte {
	t.Helper()
	img := image.NewRGBA(image.Rect(0, 0, width, height))
	for y := range height {
		for x := range width {
			img.Set(x, y, color.RGBA{R: 30, G: 64, B: 175, A: 255})
		}
	}
	var buf bytes.Buffer
	if err := png.Encode(&buf, img); err != nil {
		t.Fatalf("falha ao gerar PNG de teste: %v", err)
	}
	return buf.Bytes()
}

func buildValidJPEG(t *testing.T, width, height int) []byte {
	t.Helper()
	img := image.NewRGBA(image.Rect(0, 0, width, height))
	for y := range height {
		for x := range width {
			img.Set(x, y, color.RGBA{R: 15, G: 118, B: 110, A: 255})
		}
	}
	var buf bytes.Buffer
	if err := jpeg.Encode(&buf, img, &jpeg.Options{Quality: 85}); err != nil {
		t.Fatalf("falha ao gerar JPEG de teste: %v", err)
	}
	return buf.Bytes()
}

// buildPNGImageBombHeader gera um PNG mínimo com header IHDR válido declarando dimensões
// acima do limite de segurança (ex.: 5000x5000) sem alocar pixels na memória do teste.
func buildPNGImageBombHeader(width, height uint32) []byte {
	var buf bytes.Buffer
	// Assinatura PNG: 89 50 4E 47 0D 0A 1A 0A
	buf.Write([]byte{0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a})

	var ihdr bytes.Buffer
	ihdr.WriteString("IHDR")
	_ = binary.Write(&ihdr, binary.BigEndian, width)
	_ = binary.Write(&ihdr, binary.BigEndian, height)
	ihdr.Write([]byte{8, 2, 0, 0, 0}) // bitDepth=8, colorType=RGB, compression=0, filter=0, interlace=0

	_ = binary.Write(&buf, binary.BigEndian, uint32(13))
	buf.Write(ihdr.Bytes())
	_ = binary.Write(&buf, binary.BigEndian, crc32.ChecksumIEEE(ihdr.Bytes()))

	// Chunk IEND mínimo
	_ = binary.Write(&buf, binary.BigEndian, uint32(0))
	iend := []byte("IEND")
	buf.Write(iend)
	_ = binary.Write(&buf, binary.BigEndian, crc32.ChecksumIEEE(iend))

	return buf.Bytes()
}

func TestBrandingImageVerifier(t *testing.T) {
	t.Run("CA-09_verificador_branding_magic_bytes_decode_e_image_bomb", func(t *testing.T) {
		validPNG := buildValidPNG(t, 16, 16)
		validJPEG := buildValidJPEG(t, 16, 16)
		plainText := []byte("conteudo texto plano renomeado para logo.png")
		svgPayload := []byte(`<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><script>alert(1)</script></svg>`)
		imageBombPNG := buildPNGImageBombHeader(5000, 5000)

		cases := []struct {
			name        string
			mime        string
			data        []byte
			wantAccept  bool
			wantContent string
			wantExt     string
		}{
			{
				name:        "png_valido_com_assinatura_89_50_4e_47",
				mime:        "image/png",
				data:        validPNG,
				wantAccept:  true,
				wantContent: "image/png",
				wantExt:     ".png",
			},
			{
				name:        "jpeg_valido_com_assinatura_ff_d8_ff",
				mime:        "image/jpeg",
				data:        validJPEG,
				wantAccept:  true,
				wantContent: "image/jpeg",
				wantExt:     ".jpg",
			},
			{
				name:       "texto_plano_renomeado_para_png",
				mime:       "image/png",
				data:       plainText,
				wantAccept: false,
			},
			{
				name:       "svg_vetorial_qualquer",
				mime:       "image/svg+xml",
				data:       svgPayload,
				wantAccept: false,
			},
			{
				name:       "svg_renomeado_para_png",
				mime:       "image/png",
				data:       svgPayload,
				wantAccept: false,
			},
			{
				name:       "png_com_dimensoes_acima_do_limite_image_bomb",
				mime:       "image/png",
				data:       imageBombPNG,
				wantAccept: false,
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				got, err := clinicprofile.VerifyBrandingImage(tc.mime, tc.data)
				if tc.wantAccept {
					if err != nil {
						t.Fatalf("esperava imagem aceita (%s), obteve erro: %v", tc.wantContent, err)
					}
					if got.ContentType != tc.wantContent {
						t.Fatalf("ContentType: esperava %q, obteve %q", tc.wantContent, got.ContentType)
					}
					if got.Extension != tc.wantExt {
						t.Fatalf("Extension: esperava %q, obteve %q", tc.wantExt, got.Extension)
					}
					if got.Width != 16 || got.Height != 16 {
						t.Fatalf("dimensões: esperava 16x16, obteve %dx%d", got.Width, got.Height)
					}
					if got.SizeBytes != int64(len(tc.data)) {
						t.Fatalf("SizeBytes: esperava %d, obteve %d", len(tc.data), got.SizeBytes)
					}
					return
				}

				if err == nil {
					t.Fatalf("esperava rejeição para amostra %q (mime=%q), mas foi aceita: %+v", tc.name, tc.mime, got)
				}
				if !errors.Is(err, clinicprofile.ErrValidation) {
					t.Fatalf("esperava clinicprofile.ErrValidation para amostra %q, obteve: %v", tc.name, err)
				}
			})
		}
	})
}
