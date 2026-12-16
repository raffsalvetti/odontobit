package entitlements_test

import (
	"errors"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
)

func int64Ptr(v int64) *int64 { return &v }

func TestPlanLimitsAndQuota(t *testing.T) {
	// =========================================================================
	// CA-09 — LimitChecker valida cotas do plano, contagem ACTIVE+INVITED e limite ilimitado (null)
	// =========================================================================
	t.Run("CA-09_limit_checker_valida_cotas_e_ilimitado_null", func(t *testing.T) {
		cases := []struct {
			name        string
			key         entitlements.LimitKey
			maxAllowed  *int64
			currentUse  int64
			increment   int64
			wantBlocked bool
			wantMax     int64
		}{
			{
				name:        "max_active_dentists_no_teto_bloqueado",
				key:         entitlements.LimitKeyMaxActiveDentists,
				maxAllowed:  int64Ptr(3),
				currentUse:  3,
				increment:   1,
				wantBlocked: true,
				wantMax:     3,
			},
			{
				name:        "max_active_users_no_teto_bloqueado",
				key:         entitlements.LimitKeyMaxActiveUsers,
				maxAllowed:  int64Ptr(5),
				currentUse:  5,
				increment:   1,
				wantBlocked: true,
				wantMax:     5,
			},
			{
				name:        "max_units_no_teto_bloqueado",
				key:         entitlements.LimitKeyMaxUnits,
				maxAllowed:  int64Ptr(1),
				currentUse:  1,
				increment:   1,
				wantBlocked: true,
				wantMax:     1,
			},
			{
				name:        "max_storage_bytes_excedido_bloqueado",
				key:         entitlements.LimitKeyMaxStorageBytes,
				maxAllowed:  int64Ptr(1073741824),
				currentUse:  1073741000,
				increment:   2048,
				wantBlocked: true,
				wantMax:     1073741824,
			},
			{
				name:        "max_active_dentists_null_ilimitado_permitido",
				key:         entitlements.LimitKeyMaxActiveDentists,
				maxAllowed:  nil,
				currentUse:  25,
				increment:   1,
				wantBlocked: false,
				wantMax:     0,
			},
			{
				name:        "max_active_users_abaixo_do_teto_permitido",
				key:         entitlements.LimitKeyMaxActiveUsers,
				maxAllowed:  int64Ptr(5),
				currentUse:  4,
				increment:   1,
				wantBlocked: false,
				wantMax:     5,
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				err := entitlements.EvaluateLimit(tc.key, tc.maxAllowed, tc.currentUse, tc.increment)
				if !tc.wantBlocked {
					if err != nil {
						t.Fatalf("esperava permissão (nil) para %s (uso=%d, inc=%d, teto=%v), obteve erro: %v", tc.key, tc.currentUse, tc.increment, tc.maxAllowed, err)
					}
					return
				}

				if err == nil {
					t.Fatalf("esperava PLAN_LIMIT_EXCEEDED para %s (uso=%d, inc=%d, teto=%d), obteve nil", tc.key, tc.currentUse, tc.increment, tc.wantMax)
				}
				if !errors.Is(err, entitlements.ErrPlanLimitExceeded) {
					t.Fatalf("esperava errors.Is(err, ErrPlanLimitExceeded), obteve: %v", err)
				}
				var limitErr *entitlements.PlanLimitExceededError
				if !errors.As(err, &limitErr) {
					t.Fatalf("esperava *PlanLimitExceededError, obteve %T: %v", err, err)
				}
				if limitErr.LimitKey != tc.key {
					t.Fatalf("limit_key=%q, esperava %q", limitErr.LimitKey, tc.key)
				}
				if limitErr.CurrentUsage != tc.currentUse {
					t.Fatalf("current_usage=%d, esperava %d", limitErr.CurrentUsage, tc.currentUse)
				}
				if limitErr.MaxAllowed != tc.wantMax {
					t.Fatalf("max_allowed=%d, esperava %d", limitErr.MaxAllowed, tc.wantMax)
				}
			})
		}
	})

	// =========================================================================
	// CA-11 — Cota de storage bloqueia anexos comuns mas nunca bloqueia PDFs médico-legais obrigatórios
	// =========================================================================
	t.Run("CA-11_cota_storage_bloqueia_anexos_mas_isenta_pdfs_medico_legais", func(t *testing.T) {
		const (
			maxStorage  int64 = 10485760 // 10 MiB
			usedStorage int64 = 10485760 // 100% utilizado
			fileSize    int64 = 524288   // 512 KiB
		)

		cases := []struct {
			name        string
			category    entitlements.StorageCategory
			wantBlocked bool
		}{
			{name: "PATIENT_ATTACHMENT_bloqueado", category: entitlements.StorageCategoryPatientAttachment, wantBlocked: true},
			{name: "CLINIC_LOGO_bloqueado", category: entitlements.StorageCategoryClinicLogo, wantBlocked: true},
			{name: "CLINICAL_LEGAL_PDF_permitido", category: entitlements.StorageCategoryClinicalLegalPDF, wantBlocked: false},
			{name: "CLINICAL_PRESCRIPTION_PDF_permitido", category: entitlements.StorageCategoryClinicalPrescriptionPDF, wantBlocked: false},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				err := entitlements.EvaluateStorageQuota(int64Ptr(maxStorage), usedStorage, fileSize, tc.category)
				if !tc.wantBlocked {
					if err != nil {
						t.Fatalf("emissão de %s nunca deve ser bloqueada por cota de storage, mas retornou erro: %v", tc.category, err)
					}
					return
				}

				if !errors.Is(err, entitlements.ErrPlanLimitExceeded) {
					t.Fatalf("esperava ErrPlanLimitExceeded para categoria %s com storage 100%% cheio, obteve: %v", tc.category, err)
				}
				var limitErr *entitlements.PlanLimitExceededError
				if !errors.As(err, &limitErr) {
					t.Fatalf("esperava *PlanLimitExceededError, obteve %T: %v", err, err)
				}
				if limitErr.LimitKey != entitlements.LimitKeyMaxStorageBytes ||
					limitErr.CurrentUsage != usedStorage ||
					limitErr.MaxAllowed != maxStorage {
					t.Fatalf("detalhes de PlanLimitExceededError inesperados: %+v", limitErr)
				}
			})
		}
	})
}
