package clinicprofile

import (
	"bytes"
	"image"
	_ "image/jpeg" // Registra decodificador JPEG da stdlib Go para DecodeConfig/Decode.
	_ "image/png"  // Registra decodificador PNG da stdlib Go para DecodeConfig/Decode.
	"net/http"
	"strings"
)

// VerifiedBrandingImage representa os metadados verificados de uma logomarca PNG ou JPEG válida.
type VerifiedBrandingImage struct {
	ContentType string
	Extension   string
	Width       int
	Height      int
	SizeBytes   int64
}

// VerifyBrandingImage valida tamanho máximo (<= 2 MiB), MIME/magic bytes (image/png ou image/jpeg, sem SVG),
// dimensões máximas contra image bombs (width <= 4096 && height <= 4096 via image.DecodeConfig antes de image.Decode)
// e integridade de decodificação usando exclusivamente a stdlib Go (image/png e image/jpeg).
func VerifyBrandingImage(declaredMIME string, data []byte) (VerifiedBrandingImage, error) {
	sizeBytes := int64(len(data))
	if sizeBytes <= 0 || sizeBytes > MaxLogoSizeBytes {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "O arquivo de logomarca deve ter entre 1 byte e 2 MiB.",
		}
	}

	declared := normalizeBrandingMIME(declaredMIME)
	if declared != "" && declared != "image/png" && declared != "image/jpeg" {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "content_type",
			Message: "Formato de logomarca não suportado. Envie uma imagem PNG ou JPEG.",
		}
	}

	if looksLikeSVG(data) {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "Arquivos SVG não são permitidos para logomarca. Envie PNG ou JPEG.",
		}
	}

	detected := http.DetectContentType(data)
	if detected != "image/png" && detected != "image/jpeg" {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "Assinatura binária inválida. Envie uma imagem PNG ou JPEG íntegra.",
		}
	}
	if declared != "" && declared != detected {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "O conteúdo do arquivo não corresponde ao tipo MIME declarado.",
		}
	}

	cfg, format, err := image.DecodeConfig(bytes.NewReader(data))
	if err != nil {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "Não foi possível ler o cabeçalho da imagem.",
		}
	}
	if (detected == "image/png" && format != "png") || (detected == "image/jpeg" && format != "jpeg") {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "O formato interno da imagem é incompatível com PNG ou JPEG.",
		}
	}
	if cfg.Width <= 0 || cfg.Height <= 0 || cfg.Width > MaxLogoDimension || cfg.Height > MaxLogoDimension {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "As dimensões da imagem excedem o limite máximo de 4096x4096 pixels.",
		}
	}

	if _, _, err := image.Decode(bytes.NewReader(data)); err != nil {
		return VerifiedBrandingImage{}, &ValidationError{
			Field:   "file",
			Message: "Arquivo de imagem corrompido ou ilegível.",
		}
	}

	ext := ".png"
	if detected == "image/jpeg" {
		ext = ".jpg"
	}

	return VerifiedBrandingImage{
		ContentType: detected,
		Extension:   ext,
		Width:       cfg.Width,
		Height:      cfg.Height,
		SizeBytes:   sizeBytes,
	}, nil
}

func normalizeBrandingMIME(raw string) string {
	trimmed := strings.ToLower(strings.TrimSpace(raw))
	if idx := strings.Index(trimmed, ";"); idx >= 0 {
		trimmed = strings.TrimSpace(trimmed[:idx])
	}
	return trimmed
}

func looksLikeSVG(data []byte) bool {
	sample := data
	if len(sample) > 512 {
		sample = sample[:512]
	}
	lower := bytes.ToLower(bytes.TrimSpace(sample))
	return bytes.Contains(lower, []byte("<svg"))
}
