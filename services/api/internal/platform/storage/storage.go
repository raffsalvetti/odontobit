package storage

import (
	"context"
	"time"
)

// UploadPresignRequest descreve os parâmetros para geração de URL assinada de upload (ADR-0005).
type UploadPresignRequest struct {
	ObjectKey   string
	ContentType string
	MaxBytes    int64
	TTL         time.Duration
}

// SignedURL representa uma URL assinada temporária de upload ou download.
type SignedURL struct {
	URL       string
	Method    string
	ExpiresAt time.Time
}

// Client abstrai o armazenamento privado de objetos (GCS em produção, local HMAC em dev).
type Client interface {
	PresignUpload(ctx context.Context, req UploadPresignRequest) (SignedURL, error)
}
