package auth

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

// PostgresAccessContextStore implementa platformauth.AccessContextStore consultando diretamente
// o PostgreSQL sob WithTenantTx com efeito imediato e write-throttling de last_seen_at (ADR-0003).
type PostgresAccessContextStore struct {
	appPool *pgxpool.Pool
	nowFn   func() time.Time
}

var _ platformauth.AccessContextStore = (*PostgresAccessContextStore)(nil)

// NewPostgresAccessContextStore cria o repositório PostgreSQL de contexto de acesso.
func NewPostgresAccessContextStore(appPool *pgxpool.Pool, nowFn func() time.Time) *PostgresAccessContextStore {
	if nowFn == nil {
		nowFn = time.Now
	}
	return &PostgresAccessContextStore{
		appPool: appPool,
		nowFn:   nowFn,
	}
}

// LoadAccessContext carrega usuário, tenant, unidade, sessão ativa, entitlements e permissões RBAC sob RLS.
func (s *PostgresAccessContextStore) LoadAccessContext(_ context.Context, _ platformauth.LoadAccessContextInput) (platformauth.AccessContext, error) {
	return platformauth.AccessContext{}, platformauth.ErrNotImplemented
}
