package clinicprofile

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
func VerifyBrandingImage(_ string, _ []byte) (VerifiedBrandingImage, error) {
	return VerifiedBrandingImage{}, ErrNotImplemented
}
