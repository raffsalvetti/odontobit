package platformhttp

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"time"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicprofile"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ClinicProfileDTO representa o corpo JSON de GET e PUT /api/v1/clinic/profile.
type ClinicProfileDTO struct {
	UnitID                     uuid.UUID                                 `json:"unit_id" doc:"UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão."`
	Version                    int                                       `json:"version" doc:"Versão otimista de clinic_profiles para ETag e If-Match."`
	EntityType                 string                                    `json:"entity_type" enum:"INDIVIDUAL,ORGANIZATION" doc:"Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION)."`
	LegalName                  string                                    `json:"legal_name" doc:"Razão social ou nome legal completo da clínica ou titular."`
	TradeName                  string                                    `json:"trade_name" doc:"Nome fantasia exibido em documentos e interface."`
	TaxIDType                  *string                                   `json:"tax_id_type" nullable:"true" doc:"Tipo canônico do identificador fiscal (ex.: CNPJ, CPF, TAX_ID)."`
	TaxIDNormalized            *string                                   `json:"tax_id_normalized" nullable:"true" doc:"Identificador fiscal normalizado sem pontuação."`
	TaxIDFormatted             *string                                   `json:"tax_id_formatted" nullable:"true" doc:"Identificador fiscal formatado segundo o CountryPack ativo."`
	HealthFacilityReg          *string                                   `json:"health_facility_reg" nullable:"true" doc:"Registro de estabelecimento de saúde quando aplicável."`
	SanitaryLicenseNum         *string                                   `json:"sanitary_license_num" nullable:"true" doc:"Número do alvará/licença sanitária."`
	SanitaryLicenseExpiresAt   *string                                   `json:"sanitary_license_expires_at" nullable:"true" doc:"Data de vencimento do alvará sanitário no formato YYYY-MM-DD."`
	TechnicalDirectorUserID    *uuid.UUID                                `json:"technical_director_user_id" nullable:"true" doc:"UUID do usuário cirurgião-dentista designado como Responsável Técnico."`
	EligibleTechnicalDirectors []clinicprofile.EligibleTechnicalDirector `json:"eligible_technical_directors" nullable:"false" doc:"Lista enxuta de usuários habilitados e ativos elegíveis como Responsável Técnico no tenant."`
	ClinicalDocsReady          bool                                      `json:"clinical_docs_ready" doc:"Indica se a clínica atende aos requisitos mínimos para emissão de documentos clínicos (RN-CLI-003)."`
	Address                    localization.Address                      `json:"address" doc:"Endereço postal global da clínica/unidade."`
	CountryMetadata            map[string]any                            `json:"country_metadata" doc:"Metadados regionais específicos validados pelo CountryPack ativo."`
	Contacts                   clinicprofile.ClinicContacts              `json:"contacts" doc:"Contatos institucionais da clínica (telefone e WhatsApp em formato livre, e-mail, website e redes sociais)."`
	PrimaryColor               *string                                   `json:"primary_color" nullable:"true" doc:"Cor primária institucional no formato hexadecimal #RRGGBB."`
	FooterText                 *string                                   `json:"footer_text" nullable:"true" doc:"Texto institucional de rodapé aplicado a novos documentos."`
	LogoURL                    *string                                   `json:"logo_url" nullable:"true" doc:"Signed URL temporária de leitura da logomarca principal."`
	LogoMonoURL                *string                                   `json:"logo_mono_url" nullable:"true" doc:"Signed URL temporária de leitura da logomarca monocromática (P&B)."`
}

// ClinicProfileHTTPOutput encapsula a resposta 200 OK com ETag de GET e PUT /api/v1/clinic/profile.
type ClinicProfileHTTPOutput struct {
	ETag string `header:"ETag" doc:"ETag da versão atual de clinic_profiles no formato \"v<version>\" para concorrência otimista."`
	Body ClinicProfileDTO
}

// UpdateClinicProfileHTTPInput define headers e payload de PUT /api/v1/clinic/profile.
type UpdateClinicProfileHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	IfMatch   string `header:"If-Match" doc:"ETag esperado da versão atual de clinic_profiles (formato \"v<version>\"). Obrigatório para evitar lost updates (412 CONCURRENT_MODIFICATION)."`
	Body      struct {
		EntityType               string                       `json:"entity_type" required:"true" enum:"INDIVIDUAL,ORGANIZATION" doc:"Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION)."`
		LegalName                string                       `json:"legal_name" required:"true" doc:"Razão social ou nome legal completo."`
		TradeName                string                       `json:"trade_name" required:"true" doc:"Nome fantasia exibido na clínica e em novos documentos."`
		TaxIDType                *string                      `json:"tax_id_type,omitempty" nullable:"true" doc:"Tipo do identificador fiscal conforme o CountryPack."`
		TaxID                    *string                      `json:"tax_id,omitempty" nullable:"true" doc:"Valor do identificador fiscal (aceita com ou sem pontuação)."`
		HealthFacilityReg        *string                      `json:"health_facility_reg,omitempty" nullable:"true" doc:"Registro de estabelecimento de saúde."`
		SanitaryLicenseNum       *string                      `json:"sanitary_license_num,omitempty" nullable:"true" doc:"Número do alvará sanitário."`
		SanitaryLicenseExpiresAt *string                      `json:"sanitary_license_expires_at,omitempty" nullable:"true" doc:"Data de vencimento do alvará sanitário em formato YYYY-MM-DD."`
		TechnicalDirectorUserID  *uuid.UUID                   `json:"technical_director_user_id,omitempty" nullable:"true" doc:"UUID do Responsável Técnico (ou null para desassociar)."`
		Address                  localization.Address         `json:"address" doc:"Endereço postal global da clínica/unidade."`
		CountryMetadata          map[string]any               `json:"country_metadata,omitempty" doc:"Metadados regionais declarados pelo CountryPack ativo."`
		Contacts                 clinicprofile.ClinicContacts `json:"contacts" doc:"Canais institucionais de contato da clínica."`
		PrimaryColor             *string                      `json:"primary_color,omitempty" nullable:"true" doc:"Cor primária institucional no formato #RRGGBB."`
		FooterText               *string                      `json:"footer_text,omitempty" nullable:"true" doc:"Texto de rodapé institucional para novos documentos."`
	}
}

// CreateClinicLogoUploadURLHTTPInput define headers e payload de POST /api/v1/clinic/logo/upload-url.
type CreateClinicLogoUploadURLHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	Body      struct {
		Variant     string `json:"variant" required:"true" enum:"PRIMARY,MONOCHROME" doc:"Variante da logomarca (PRIMARY ou MONOCHROME)."`
		ContentType string `json:"content_type" required:"true" doc:"Tipo MIME declarado da imagem (image/png ou image/jpeg)."`
		SizeBytes   int64  `json:"size_bytes" required:"true" minimum:"1" doc:"Tamanho declarado do arquivo em bytes (máximo 2 MiB)."`
	}
}

// ClinicLogoUploadURLDTO representa a resposta da fase 1 de upload de logomarca.
type ClinicLogoUploadURLDTO struct {
	UploadID        uuid.UUID         `json:"upload_id" doc:"UUID do upload reservado em staging/{tenant_id}/{upload_id}."`
	UploadURL       string            `json:"upload_url" doc:"Signed URL temporária para envio direto via PUT sem credenciais da API."`
	Method          string            `json:"method" doc:"Método HTTP exigido no upload direto (PUT)."`
	ExpiresAt       time.Time         `json:"expires_at" doc:"Instante UTC de expiração da Signed URL."`
	RequiredHeaders map[string]string `json:"required_headers" doc:"Cabeçalhos HTTP obrigatórios a enviar no PUT (ex.: Content-Type e x-goog-content-length-range)."`
}

// ClinicLogoUploadURLHTTPOutput encapsula a resposta 200 OK de POST /api/v1/clinic/logo/upload-url.
type ClinicLogoUploadURLHTTPOutput struct {
	Body ClinicLogoUploadURLDTO
}

// ConfirmClinicLogoUploadHTTPInput define headers e payload de POST /api/v1/clinic/logo/confirm.
type ConfirmClinicLogoUploadHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	IfMatch   string `header:"If-Match" doc:"ETag esperado da versão atual de clinic_profiles (formato \"v<version>\"). Obrigatório para evitar lost updates (412 CONCURRENT_MODIFICATION)."`
	Body      struct {
		UploadID uuid.UUID `json:"upload_id" required:"true" format:"uuid" doc:"UUID do upload enviado em staging/{tenant_id}/{upload_id}."`
		Variant  string    `json:"variant" required:"true" enum:"PRIMARY,MONOCHROME" doc:"Variante da logomarca sendo confirmada (PRIMARY ou MONOCHROME)."`
	}
}

// ConfirmClinicLogoUploadDTO representa a resposta da fase 2 de upload de logomarca.
type ConfirmClinicLogoUploadDTO struct {
	Version     int     `json:"version" doc:"Nova versão otimista de clinic_profiles."`
	Variant     string  `json:"variant" enum:"PRIMARY,MONOCHROME" doc:"Variante da logomarca confirmada."`
	LogoURL     *string `json:"logo_url" nullable:"true" doc:"Signed URL temporária de leitura da logomarca principal."`
	LogoMonoURL *string `json:"logo_mono_url" nullable:"true" doc:"Signed URL temporária de leitura da logomarca monocromática."`
	SizeBytes   int64   `json:"size_bytes" doc:"Tamanho real em bytes do ativo promovido."`
}

// ConfirmClinicLogoUploadHTTPOutput encapsula a resposta 200 OK com ETag de POST /api/v1/clinic/logo/confirm.
type ConfirmClinicLogoUploadHTTPOutput struct {
	ETag string `header:"ETag" doc:"Novo ETag da versão de clinic_profiles no formato \"v<version>\"."`
	Body ConfirmClinicLogoUploadDTO
}

// MapClinicProfileError converte erros de domínio do pacote clinicprofile em RFC 9457.
func MapClinicProfileError(ctx context.Context, err error) *ProblemDetail {
	reqID := RequestIDFromContext(ctx)

	if errors.Is(err, clinicprofile.ErrNotImplemented) {
		return NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Operação ainda não implementada.",
			reqID,
		)
	}

	if errors.Is(err, clinicprofile.ErrStorageUnavailable) {
		return NewProblem(
			http.StatusServiceUnavailable,
			"SERVICE_UNAVAILABLE",
			"service-unavailable",
			"Serviço de armazenamento temporariamente indisponível.",
			reqID,
		)
	}

	var locErr *localization.ValidationError
	if errors.As(err, &locErr) {
		return MapLocalizationError(ctx, locErr)
	}

	var limitErr *entitlements.PlanLimitExceededError
	if errors.As(err, &limitErr) {
		return MapEntitlementsError(ctx, limitErr)
	}

	if errors.Is(err, clinicprofile.ErrConcurrentModification) {
		return NewProblem(
			http.StatusPreconditionFailed,
			"CONCURRENT_MODIFICATION",
			"concurrent-modification",
			"O perfil institucional da clínica foi modificado por outra operação. Recarregue a versão atual e tente novamente.",
			reqID,
		)
	}

	if errors.Is(err, clinicprofile.ErrNotFound) {
		return NewProblem(
			http.StatusNotFound,
			"NOT_FOUND",
			"not-found",
			"O recurso solicitado não foi encontrado.",
			reqID,
		)
	}

	var valErr *clinicprofile.ValidationError
	if errors.As(err, &valErr) {
		problem := NewProblem(
			http.StatusUnprocessableEntity,
			"VALIDATION_ERROR",
			"validation-error",
			valErr.Message,
			reqID,
			&huma.ErrorDetail{
				Location: valErr.Field,
				Message:  valErr.Message,
			},
		)
		problem.Field = valErr.Field
		return problem
	}

	if errors.Is(err, clinicprofile.ErrValidation) {
		return NewProblem(
			http.StatusUnprocessableEntity,
			"VALIDATION_ERROR",
			"validation-error",
			"Os dados informados para a clínica são inválidos.",
			reqID,
		)
	}

	return NewProblem(
		http.StatusInternalServerError,
		"INTERNAL_ERROR",
		"internal-error",
		"Erro interno ao processar os dados institucionais da clínica.",
		reqID,
	)
}

func registerClinicProfileRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
	throttleWindow := opts.SessionThrottleWindow
	if throttleWindow <= 0 {
		throttleWindow = platformauth.DefaultSessionThrottleWindow
	}

	authMW := authMiddlewareWithEnv(api, opts.IDPVerifier, opts.AppEnv, logger)
	accessMW := AccessContextMiddleware(api, AccessContextMiddlewareConfig{
		Store:          opts.AccessContextStore,
		ThrottleWindow: throttleWindow,
		LegalConfig:    opts.LegalDocuments,
		AppEnv:         opts.AppEnv,
		Logger:         logger,
	})
	modCore := RequireModule(api, entitlements.ModuleCore, logger)

	huma.Register(api, huma.Operation{
		OperationID: "get-clinic-profile",
		Method:      http.MethodGet,
		Path:        "/api/v1/clinic/profile",
		Summary:     "Consulta o perfil institucional, branding e diretores técnicos elegíveis da clínica",
		Description: "Retorna os dados institucionais da unidade ativa sob RLS, diretores técnicos elegíveis, indicador clinical_docs_ready, Signed URLs temporárias das logomarcas e header ETag.",
		Tags:        []string{"Clinic"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:view", logger),
		},
	}, func(ctx context.Context, _ *SessionHeaderHTTPInput) (*ClinicProfileHTTPOutput, error) {
		if opts.ClinicProfileService == nil {
			return nil, MapClinicProfileError(ctx, clinicprofile.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		view, err := opts.ClinicProfileService.GetClinicProfile(ctx, access)
		if err != nil {
			return nil, MapClinicProfileError(ctx, err)
		}
		return toClinicProfileHTTPOutput(view), nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "update-clinic-profile",
		Method:      http.MethodPut,
		Path:        "/api/v1/clinic/profile",
		Summary:     "Atualiza o perfil institucional da clínica com validação por CountryPack e If-Match",
		Description: "Exige If-Match otimista, delega validação de documento fiscal, endereço e country_metadata ao CountryPack efetivo (preservando blocos legados inalterados — RN-LOC-004), valida Responsável Técnico (RN-CLI-003), persiste atomicamente e grava trilha append-only em audit_logs.",
		Tags:        []string{"Clinic"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:edit", logger),
		},
	}, func(ctx context.Context, input *UpdateClinicProfileHTTPInput) (*ClinicProfileHTTPOutput, error) {
		if opts.ClinicProfileService == nil {
			return nil, MapClinicProfileError(ctx, clinicprofile.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		var (
			ifMatch string
			req     clinicprofile.UpdateClinicProfileRequest
		)
		if input != nil {
			ifMatch = input.IfMatch
			req = clinicprofile.UpdateClinicProfileRequest{
				EntityType:               input.Body.EntityType,
				LegalName:                input.Body.LegalName,
				TradeName:                input.Body.TradeName,
				TaxIDType:                input.Body.TaxIDType,
				TaxID:                    input.Body.TaxID,
				HealthFacilityReg:        input.Body.HealthFacilityReg,
				SanitaryLicenseNum:       input.Body.SanitaryLicenseNum,
				SanitaryLicenseExpiresAt: input.Body.SanitaryLicenseExpiresAt,
				TechnicalDirectorUserID:  input.Body.TechnicalDirectorUserID,
				Address:                  input.Body.Address,
				CountryMetadata:          input.Body.CountryMetadata,
				Contacts:                 input.Body.Contacts,
				PrimaryColor:             input.Body.PrimaryColor,
				FooterText:               input.Body.FooterText,
			}
		}
		view, err := opts.ClinicProfileService.UpdateClinicProfile(ctx, access, ifMatch, req)
		if err != nil {
			return nil, MapClinicProfileError(ctx, err)
		}
		return toClinicProfileHTTPOutput(view), nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "create-clinic-logo-upload-url",
		Method:      http.MethodPost,
		Path:        "/api/v1/clinic/logo/upload-url",
		Summary:     "Emite Signed URL temporária (fase 1) para upload seguro de logomarca da clínica",
		Description: "Valida variante (PRIMARY ou MONOCHROME), MIME permitido (image/png ou image/jpeg, sem SVG), limite de 2 MiB e cota max_storage_bytes pelo delta líquido antes de emitir Signed URL de staging com required_headers.",
		Tags:        []string{"Clinic"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:edit", logger),
		},
	}, func(ctx context.Context, input *CreateClinicLogoUploadURLHTTPInput) (*ClinicLogoUploadURLHTTPOutput, error) {
		if opts.ClinicProfileService == nil {
			return nil, MapClinicProfileError(ctx, clinicprofile.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		var req clinicprofile.RequestLogoUploadURLRequest
		if input != nil {
			req = clinicprofile.RequestLogoUploadURLRequest{
				Variant:     input.Body.Variant,
				ContentType: input.Body.ContentType,
				SizeBytes:   input.Body.SizeBytes,
			}
		}
		view, err := opts.ClinicProfileService.RequestLogoUploadURL(ctx, access, req)
		if err != nil {
			return nil, MapClinicProfileError(ctx, err)
		}
		requiredHeaders := view.RequiredHeaders
		if requiredHeaders == nil {
			requiredHeaders = map[string]string{}
		}
		return &ClinicLogoUploadURLHTTPOutput{
			Body: ClinicLogoUploadURLDTO{
				UploadID:        view.UploadID,
				UploadURL:       view.UploadURL,
				Method:          view.Method,
				ExpiresAt:       view.ExpiresAt,
				RequiredHeaders: requiredHeaders,
			},
		}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "confirm-clinic-logo-upload",
		Method:      http.MethodPost,
		Path:        "/api/v1/clinic/logo/confirm",
		Summary:     "Confirma e promove upload de logomarca de staging para branding (fase 2)",
		Description: "Valida objeto em staging (tamanho <= 2 MiB, magic bytes/decodificação PNG/JPEG, dimensões <= 4096x4096), revalida cota max_storage_bytes e If-Match atomicamente sob FOR UPDATE, promove para tenants/{tenant_id}/branding/, atualiza logo_size_bytes/storage_used_bytes e grava auditoria.",
		Tags:        []string{"Clinic"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:edit", logger),
		},
	}, func(ctx context.Context, input *ConfirmClinicLogoUploadHTTPInput) (*ConfirmClinicLogoUploadHTTPOutput, error) {
		if opts.ClinicProfileService == nil {
			return nil, MapClinicProfileError(ctx, clinicprofile.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		var (
			ifMatch string
			req     clinicprofile.ConfirmLogoUploadRequest
		)
		if input != nil {
			ifMatch = input.IfMatch
			req = clinicprofile.ConfirmLogoUploadRequest{
				UploadID: input.Body.UploadID,
				Variant:  input.Body.Variant,
			}
		}
		view, err := opts.ClinicProfileService.ConfirmLogoUpload(ctx, access, ifMatch, req)
		if err != nil {
			return nil, MapClinicProfileError(ctx, err)
		}
		return &ConfirmClinicLogoUploadHTTPOutput{
			ETag: fmt.Sprintf(`"v%d"`, view.Version),
			Body: ConfirmClinicLogoUploadDTO{
				Version:     view.Version,
				Variant:     view.Variant,
				LogoURL:     view.LogoURL,
				LogoMonoURL: view.LogoMonoURL,
				SizeBytes:   view.SizeBytes,
			},
		}, nil
	})
}

func toClinicProfileHTTPOutput(view clinicprofile.ClinicProfileView) *ClinicProfileHTTPOutput {
	directors := view.EligibleTechnicalDirectors
	if directors == nil {
		directors = []clinicprofile.EligibleTechnicalDirector{}
	}
	meta := view.CountryMetadata
	if meta == nil {
		meta = map[string]any{}
	}
	return &ClinicProfileHTTPOutput{
		ETag: fmt.Sprintf(`"v%d"`, view.Version),
		Body: ClinicProfileDTO{
			UnitID:                     view.UnitID,
			Version:                    view.Version,
			EntityType:                 view.EntityType,
			LegalName:                  view.LegalName,
			TradeName:                  view.TradeName,
			TaxIDType:                  view.TaxIDType,
			TaxIDNormalized:            view.TaxIDNormalized,
			TaxIDFormatted:             view.TaxIDFormatted,
			HealthFacilityReg:          view.HealthFacilityReg,
			SanitaryLicenseNum:         view.SanitaryLicenseNum,
			SanitaryLicenseExpiresAt:   view.SanitaryLicenseExpiresAt,
			TechnicalDirectorUserID:    view.TechnicalDirectorUserID,
			EligibleTechnicalDirectors: directors,
			ClinicalDocsReady:          view.ClinicalDocsReady,
			Address:                    view.Address,
			CountryMetadata:            meta,
			Contacts:                   view.Contacts,
			PrimaryColor:               view.PrimaryColor,
			FooterText:                 view.FooterText,
			LogoURL:                    view.LogoURL,
			LogoMonoURL:                view.LogoMonoURL,
		},
	}
}
