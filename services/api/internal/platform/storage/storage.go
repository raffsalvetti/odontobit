package storage

import (
	"context"
	"errors"
	"io"
	"time"
)

var (
	// ErrObjectNotFound indica que a chave solicitada não existe no storage privado.
	ErrObjectNotFound = errors.New("storage: objeto não encontrado")
	// ErrNotImplemented indica operação de storage ainda não implementada.
	ErrNotImplemented = errors.New("storage: operação não implementada")
)

// UploadPresignRequest descreve os parâmetros para geração de URL assinada de upload (ADR-0005).
type UploadPresignRequest struct {
	ObjectKey   string
	ContentType string
	MaxBytes    int64
	TTL         time.Duration
}

// DownloadPresignRequest descreve os parâmetros para geração de URL assinada temporária de leitura (ADR-0005).
type DownloadPresignRequest struct {
	ObjectKey   string
	ContentType string
	TTL         time.Duration
}

// ObjectInfo resume metadados básicos de um objeto armazenado.
type ObjectInfo struct {
	Key         string
	SizeBytes   int64
	ContentType string
}

// SignedURL representa uma URL assinada temporária de upload ou download.
type SignedURL struct {
	URL             string
	Method          string
	ExpiresAt       time.Time
	RequiredHeaders map[string]string
}

// Client abstrai o armazenamento privado de objetos (GCS em produção, local HMAC em dev).
type Client interface {
	PresignUpload(ctx context.Context, req UploadPresignRequest) (SignedURL, error)
	PresignDownload(ctx context.Context, req DownloadPresignRequest) (SignedURL, error)
	Stat(ctx context.Context, objectKey string) (ObjectInfo, error)
	Get(ctx context.Context, objectKey string) (io.ReadCloser, ObjectInfo, error)
	Put(ctx context.Context, objectKey, contentType string, data io.Reader) (ObjectInfo, error)
	Delete(ctx context.Context, objectKey string) error
}
