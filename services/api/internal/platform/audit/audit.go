package audit

import (
	"context"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
)

// Entry representa um evento append-only de auditoria base do MOD-CORE (ADR-0004).
type Entry struct {
	TenantID        uuid.UUID
	UnitID          *uuid.UUID
	ActorUserID     *uuid.UUID
	ActorName       string
	ActorRole       string
	ModuleCode      string
	ActionType      string
	EntityType      string
	EntityID        string
	BeforeStateJSON []byte
	AfterStateJSON  []byte
	IPAddress       string
	UserAgent       string
	Justification   string
}

// Writer grava eventos críticos na trilha de auditoria dentro da transação corrente.
type Writer interface {
	Record(ctx context.Context, tx pgx.Tx, entry Entry) error
}
