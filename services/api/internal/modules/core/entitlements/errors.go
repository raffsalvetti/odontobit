package entitlements

import (
	"errors"
	"fmt"
	"strings"
)

var (
	// ErrNotImplemented indica contrato ainda não implementado (stub da fase Red).
	ErrNotImplemented = errors.New("entitlements: operação não implementada")
	// ErrModuleDependencyConflict indica violação do grafo de dependências ou tentativa de desativar módulo base (409 MODULE_DEPENDENCY_CONFLICT).
	ErrModuleDependencyConflict = errors.New("entitlements: conflito de dependência entre módulos")
	// ErrPlanLimitExceeded indica violação de limite comercial do plano (403 PLAN_LIMIT_EXCEEDED).
	ErrPlanLimitExceeded = errors.New("entitlements: limite comercial do plano excedido")
	// ErrIdempotencyKeyConflict indica reuso de Idempotency-Key com payload divergente ou operação em curso (409 IDEMPOTENCY_KEY_CONFLICT).
	ErrIdempotencyKeyConflict = errors.New("entitlements: conflito de chave de idempotência")
	// ErrTenantNotFound indica tenant inexistente em mutação administrativa (404 NOT_FOUND).
	ErrTenantNotFound = errors.New("entitlements: tenant não encontrado")
	// ErrValidation indica violação de validação de domínio/entrada (422 VALIDATION_ERROR).
	ErrValidation = errors.New("entitlements: erro de validação")
)

// DependencyConflictError detalha conflitos do grafo de dependências RF-MOD-002 ou proteção de módulos base.
type DependencyConflictError struct {
	ModuleCode          string
	MissingDependencies []string
	ActiveDependents    []string
	Message             string
}

// Error implementa a interface error.
func (e *DependencyConflictError) Error() string {
	if msg := strings.TrimSpace(e.Message); msg != "" {
		return msg
	}
	if len(e.MissingDependencies) > 0 {
		return fmt.Sprintf("módulo %s exige dependências inativas: %s", e.ModuleCode, strings.Join(e.MissingDependencies, ", "))
	}
	if len(e.ActiveDependents) > 0 {
		return fmt.Sprintf("módulo %s possui dependentes ativos: %s", e.ModuleCode, strings.Join(e.ActiveDependents, ", "))
	}
	return fmt.Sprintf("conflito de dependência no módulo %s", e.ModuleCode)
}

// Unwrap permite comparação via errors.Is com ErrModuleDependencyConflict.
func (e *DependencyConflictError) Unwrap() error {
	return ErrModuleDependencyConflict
}

// PlanLimitExceededError detalha violação de cota comercial do plano (RN-MOD-005).
type PlanLimitExceededError struct {
	LimitKey     LimitKey
	CurrentUsage int64
	MaxAllowed   int64
}

// Error implementa a interface error.
func (e *PlanLimitExceededError) Error() string {
	return fmt.Sprintf("limite comercial %s excedido (uso atual: %d, máximo permitido: %d)", e.LimitKey, e.CurrentUsage, e.MaxAllowed)
}

// Unwrap permite comparação via errors.Is com ErrPlanLimitExceeded.
func (e *PlanLimitExceededError) Unwrap() error {
	return ErrPlanLimitExceeded
}

// ValidationError detalha uma falha de validação de campo de entrada/domínio.
type ValidationError struct {
	Field   string
	Message string
}

// Error implementa a interface error.
func (e *ValidationError) Error() string {
	return e.Field + ": " + e.Message
}

// Unwrap permite comparação via errors.Is com ErrValidation.
func (e *ValidationError) Unwrap() error {
	return ErrValidation
}
