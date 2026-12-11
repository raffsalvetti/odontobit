package auth

import (
	"context"
	"log/slog"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ServiceDeps agrupa as dependências de infraestrutura do módulo de autenticação, sessões e aceites legais.
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	ProvisionerPool      *pgxpool.Pool
	IDPClient            idp.AuthClient
	LocalizationRegistry *localization.Registry
	LegalDocuments       platformauth.LegalDocumentsConfig
	SessionTTL           time.Duration
	Logger               *slog.Logger
	NowFn                func() time.Time
}

// Service implementa os casos de uso de autenticação, sessões, aceites legais e auditoria interna de falhas de login.
type Service struct {
	deps ServiceDeps
}

var (
	_ platformauth.AuthService              = (*Service)(nil)
	_ platformauth.LegalService             = (*Service)(nil)
	_ platformauth.InternalAuthAuditService = (*Service)(nil)
)

// NewService constrói o serviço de domínio de autenticação e conformidade do MOD-CORE.
func NewService(deps ServiceDeps) *Service {
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	if deps.NowFn == nil {
		deps.NowFn = time.Now
	}
	if deps.SessionTTL <= 0 {
		deps.SessionTTL = 24 * time.Hour
	}
	return &Service{deps: deps}
}

// CreateSession realiza o bootstrap da sessão autenticada (promovendo INVITED -> ACTIVE no 1º acesso).
func (s *Service) CreateSession(_ context.Context, _ platformauth.Claims, _ platformauth.RequestMeta, _ *uuid.UUID) (platformauth.SessionBootstrap, error) {
	return platformauth.SessionBootstrap{}, platformauth.ErrNotImplemented
}

// GetMe monta o payload de bootstrap atualizado a partir do AccessContext validado.
func (s *Service) GetMe(_ context.Context, _ platformauth.AccessContext) (platformauth.SessionBootstrap, error) {
	return platformauth.SessionBootstrap{}, platformauth.ErrNotImplemented
}

// LogoutCurrentSession revoga exclusivamente a sessão corrente em user_sessions e audita LOGOUT.
func (s *Service) LogoutCurrentSession(_ context.Context, _ platformauth.AccessContext) error {
	return platformauth.ErrNotImplemented
}

// UpdatePassword valida força da senha, atualiza no IdP, renova password_changed_at, revoga demais sessões e audita.
func (s *Service) UpdatePassword(_ context.Context, _ platformauth.AccessContext, _ string) error {
	return platformauth.ErrNotImplemented
}

// GetLegalAcceptances lista documentos vigentes, pendências atuais e histórico append-only do tenant.
func (s *Service) GetLegalAcceptances(_ context.Context, _ platformauth.AccessContext) (platformauth.LegalAcceptancesView, error) {
	return platformauth.LegalAcceptancesView{}, platformauth.ErrNotImplemented
}

// RecordLegalAcceptances valida versões/hashes vigentes e grava aceites append-only do Administrador.
func (s *Service) RecordLegalAcceptances(_ context.Context, _ platformauth.AccessContext, _ []platformauth.AcceptLegalDocumentInput) (platformauth.RecordLegalAcceptancesResult, error) {
	return platformauth.RecordLegalAcceptancesResult{}, platformauth.ErrNotImplemented
}

// RecordAuthEvent persiste eventos LOGIN_FAILED/BRUTE_FORCE_LOCKOUT para e-mails cadastrados via pool odontobit_provisioner.
func (s *Service) RecordAuthEvent(_ context.Context, _ platformauth.InternalAuthEventInput) error {
	return platformauth.ErrNotImplemented
}
