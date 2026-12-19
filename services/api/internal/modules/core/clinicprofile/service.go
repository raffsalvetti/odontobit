package clinicprofile

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/mail"
	"net/url"
	"reflect"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/storage"
)

var (
	hexColorRegex = regexp.MustCompile(`^#[0-9A-Fa-f]{6}$`)
	e164Regex     = regexp.MustCompile(`^\+[1-9]\d{6,14}$`)
)

// ServiceDeps agrupa as dependências do serviço de perfil institucional e branding da clínica.
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	StorageClient        storage.Client
	Logger               *slog.Logger
	Now                  func() time.Time
	UploadURLTTL         time.Duration
	DownloadURLTTL       time.Duration
}

// Service implementa ClinicProfileService sobre PostgreSQL sob RLS e storage privado.
type Service struct {
	appPool        *pgxpool.Pool
	locRegistry    *localization.Registry
	storageClient  storage.Client
	logger         *slog.Logger
	now            func() time.Time
	uploadURLTTL   time.Duration
	downloadURLTTL time.Duration
}

var _ ClinicProfileService = (*Service)(nil)

// NewService constrói o serviço de perfil institucional e branding da clínica.
func NewService(deps ServiceDeps) *Service {
	logger := deps.Logger
	if logger == nil {
		logger = slog.Default()
	}
	nowFn := deps.Now
	if nowFn == nil {
		nowFn = time.Now
	}
	uploadTTL := deps.UploadURLTTL
	if uploadTTL <= 0 {
		uploadTTL = DefaultUploadURLTTL
	}
	downloadTTL := deps.DownloadURLTTL
	if downloadTTL <= 0 {
		downloadTTL = DefaultDownloadURLTTL
	}
	locReg := deps.LocalizationRegistry
	if locReg == nil {
		locReg = localization.NewRegistry()
	}
	return &Service{
		appPool:        deps.AppPool,
		locRegistry:    locReg,
		storageClient:  deps.StorageClient,
		logger:         logger,
		now:            nowFn,
		uploadURLTTL:   uploadTTL,
		downloadURLTTL: downloadTTL,
	}
}

type clinicProfileAuditSnapshot struct {
	UnitID                   uuid.UUID            `json:"unit_id"`
	Version                  int                  `json:"version"`
	EntityType               string               `json:"entity_type"`
	LegalName                string               `json:"legal_name"`
	TradeName                string               `json:"trade_name"`
	TaxIDType                *string              `json:"tax_id_type,omitempty"`
	TaxID                    *string              `json:"tax_id,omitempty"`
	HealthFacilityReg        *string              `json:"health_facility_reg,omitempty"`
	SanitaryLicenseNum       *string              `json:"sanitary_license_num,omitempty"`
	SanitaryLicenseExpiresAt *string              `json:"sanitary_license_expires_at,omitempty"`
	TechnicalDirectorUserID  *uuid.UUID           `json:"technical_director_user_id,omitempty"`
	Address                  localization.Address `json:"address"`
	CountryMetadata          map[string]any       `json:"country_metadata"`
	Contacts                 ClinicContacts       `json:"contacts"`
	PrimaryColor             *string              `json:"primary_color,omitempty"`
	FooterText               *string              `json:"footer_text,omitempty"`
	LogoGCSPath              *string              `json:"logo_gcs_path,omitempty"`
	LogoSizeBytes            int64                `json:"logo_size_bytes"`
	LogoMonoGCSPath          *string              `json:"logo_mono_gcs_path,omitempty"`
	LogoMonoSizeBytes        int64                `json:"logo_mono_size_bytes"`
}

// GetClinicProfile consulta o perfil institucional da unidade ativa, diretores elegíveis e Signed URLs de branding.
func (s *Service) GetClinicProfile(ctx context.Context, access platformauth.AccessContext) (ClinicProfileView, error) {
	if s == nil || s.appPool == nil {
		return ClinicProfileView{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UnitID == uuid.Nil {
		return ClinicProfileView{}, &ValidationError{
			Field:   "unit_id",
			Message: "unidade ativa inválida para consulta do perfil institucional",
		}
	}

	now := s.now().UTC()
	var view ClinicProfileView

	err := db.WithTenantTx(ctx, s.appPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: access.TenantID, Valid: true}
		pgUnitID := pgtype.UUID{Bytes: access.UnitID, Valid: true}

		row, qErr := q.GetClinicProfileByUnit(txCtx, sqlc.GetClinicProfileByUnitParams{
			TenantID: pgTenantID,
			UnitID:   pgUnitID,
		})
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrNotFound
			}
			return fmt.Errorf("clinicprofile: falha ao consultar perfil da clínica: %w", qErr)
		}

		built, bErr := s.buildProfileViewInTx(txCtx, q, pgTenantID, row, now)
		if bErr != nil {
			return bErr
		}
		view = built
		return nil
	})
	if err != nil {
		return ClinicProfileView{}, err
	}

	return view, nil
}

// UpdateClinicProfile valida sob CountryPack e persiste o perfil institucional da clínica com If-Match e auditoria.
func (s *Service) UpdateClinicProfile(
	ctx context.Context,
	access platformauth.AccessContext,
	ifMatch string,
	req UpdateClinicProfileRequest,
) (ClinicProfileView, error) {
	if s == nil || s.appPool == nil {
		return ClinicProfileView{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UnitID == uuid.Nil {
		return ClinicProfileView{}, &ValidationError{
			Field:   "unit_id",
			Message: "unidade ativa inválida para atualização do perfil institucional",
		}
	}

	expectedVersion, ok := parseIfMatchVersion(ifMatch)
	if !ok {
		return ClinicProfileView{}, ErrConcurrentModification
	}

	validated, expiresDate, err := validateProfileBaseInputs(req)
	if err != nil {
		return ClinicProfileView{}, err
	}

	now := s.now().UTC()
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}
	var view ClinicProfileView

	err = db.WithTenantTx(ctx, s.appPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: access.TenantID, Valid: true}
		pgUnitID := pgtype.UUID{Bytes: access.UnitID, Valid: true}

		beforeRow, qErr := q.GetClinicProfileByUnitForUpdate(txCtx, sqlc.GetClinicProfileByUnitForUpdateParams{
			TenantID: pgTenantID,
			UnitID:   pgUnitID,
		})
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrNotFound
			}
			return fmt.Errorf("clinicprofile: falha ao bloquear perfil da clínica: %w", qErr)
		}

		if int(beforeRow.ProfileVersion) != expectedVersion {
			return ErrConcurrentModification
		}

		enabledModules, mErr := loadEnabledModules(txCtx, q, pgTenantID, now)
		if mErr != nil {
			return mErr
		}
		pack := s.locRegistry.Resolve(beforeRow.EffectiveCountryCode, enabledModules)

		beforeAddr, beforeMeta, beforeContacts, uErr := unmarshalClinicJSONFields(
			beforeRow.AddressJson,
			beforeRow.CountryMetadataJson,
			beforeRow.ContactsJson,
		)
		if uErr != nil {
			return uErr
		}

		finalTaxIDType, finalTaxID, tErr := resolveClinicTaxIDWithPreservation(
			pack,
			beforeRow.EntityType,
			beforeRow.TaxIDType,
			beforeRow.TaxID,
			validated.EntityType,
			validated.TaxIDType,
			validated.TaxID,
		)
		if tErr != nil {
			return tErr
		}

		finalAddr, aErr := resolveAddressWithPreservation(pack, beforeAddr, validated.Address)
		if aErr != nil {
			return aErr
		}

		finalMeta, metaErr := resolveMetadataWithPreservation(pack, beforeMeta, validated.CountryMetadata)
		if metaErr != nil {
			return metaErr
		}

		if dirErr := validateTechnicalDirectorInTx(txCtx, q, pgTenantID, pack, validated.TechnicalDirectorUserID); dirErr != nil {
			return dirErr
		}

		addrJSON, marshalErr := json.Marshal(finalAddr)
		if marshalErr != nil {
			return fmt.Errorf("clinicprofile: falha ao serializar address_json: %w", marshalErr)
		}
		metaJSON, marshalErr := json.Marshal(finalMeta)
		if marshalErr != nil {
			return fmt.Errorf("clinicprofile: falha ao serializar country_metadata_json: %w", marshalErr)
		}
		contactsJSON, marshalErr := json.Marshal(validated.Contacts)
		if marshalErr != nil {
			return fmt.Errorf("clinicprofile: falha ao serializar contacts_json: %w", marshalErr)
		}

		var pgDirectorID pgtype.UUID
		if validated.TechnicalDirectorUserID != nil && *validated.TechnicalDirectorUserID != uuid.Nil {
			pgDirectorID = pgtype.UUID{Bytes: *validated.TechnicalDirectorUserID, Valid: true}
		}

		newVersion, updErr := q.UpdateClinicProfile(txCtx, sqlc.UpdateClinicProfileParams{
			TenantID:                 pgTenantID,
			UnitID:                   pgUnitID,
			LegalName:                validated.LegalName,
			TradeName:                validated.TradeName,
			AddressJson:              addrJSON,
			CountryMetadataJson:      metaJSON,
			ContactsJson:             contactsJSON,
			UpdatedAt:                nowTS,
			TaxID:                    finalTaxID,
			TaxIDType:                finalTaxIDType,
			HealthFacilityReg:        validated.HealthFacilityReg,
			SanitaryLicenseNum:       validated.SanitaryLicenseNum,
			SanitaryLicenseExpiresAt: expiresDate,
			TechnicalDirectorUserID:  pgDirectorID,
			PrimaryColor:             validated.PrimaryColor,
			FooterText:               validated.FooterText,
		})
		if updErr != nil {
			return fmt.Errorf("clinicprofile: falha ao atualizar clinic_profiles: %w", updErr)
		}

		if !strings.EqualFold(beforeRow.EntityType, validated.EntityType) {
			if tenantErr := q.UpdateTenantEntityType(txCtx, sqlc.UpdateTenantEntityTypeParams{
				ID:         pgTenantID,
				EntityType: validated.EntityType,
				UpdatedAt:  nowTS,
			}); tenantErr != nil {
				return fmt.Errorf("clinicprofile: falha ao atualizar entity_type do tenant: %w", tenantErr)
			}
		}

		beforeSnap := snapshotFromRow(beforeRow, beforeAddr, beforeMeta, beforeContacts)
		afterSnap := clinicProfileAuditSnapshot{
			UnitID:                   access.UnitID,
			Version:                  int(newVersion),
			EntityType:               validated.EntityType,
			LegalName:                validated.LegalName,
			TradeName:                validated.TradeName,
			TaxIDType:                finalTaxIDType,
			TaxID:                    finalTaxID,
			HealthFacilityReg:        validated.HealthFacilityReg,
			SanitaryLicenseNum:       validated.SanitaryLicenseNum,
			SanitaryLicenseExpiresAt: validated.SanitaryLicenseExpiresAt,
			TechnicalDirectorUserID:  validated.TechnicalDirectorUserID,
			Address:                  finalAddr,
			CountryMetadata:          finalMeta,
			Contacts:                 validated.Contacts,
			PrimaryColor:             validated.PrimaryColor,
			FooterText:               validated.FooterText,
			LogoGCSPath:              beforeRow.LogoGcsPath,
			LogoSizeBytes:            beforeRow.LogoSizeBytes,
			LogoMonoGCSPath:          beforeRow.LogoMonoGcsPath,
			LogoMonoSizeBytes:        beforeRow.LogoMonoSizeBytes,
		}
		if auditErr := insertClinicProfileAuditLog(txCtx, q, access, now, beforeSnap, afterSnap); auditErr != nil {
			return auditErr
		}

		afterRow, reloadErr := q.GetClinicProfileByUnit(txCtx, sqlc.GetClinicProfileByUnitParams{
			TenantID: pgTenantID,
			UnitID:   pgUnitID,
		})
		if reloadErr != nil {
			return fmt.Errorf("clinicprofile: falha ao recarregar perfil atualizado: %w", reloadErr)
		}

		built, bErr := s.buildProfileViewInTx(txCtx, q, pgTenantID, afterRow, now)
		if bErr != nil {
			return bErr
		}
		view = built
		return nil
	})
	if err != nil {
		return ClinicProfileView{}, err
	}

	return view, nil
}

// RequestLogoUploadURL emite Signed URL V4 de staging e required_headers após validar tipo, tamanho e cota.
func (s *Service) RequestLogoUploadURL(
	ctx context.Context,
	access platformauth.AccessContext,
	req RequestLogoUploadURLRequest,
) (LogoUploadURLView, error) {
	if s == nil || s.appPool == nil {
		return LogoUploadURLView{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UnitID == uuid.Nil {
		return LogoUploadURLView{}, &ValidationError{
			Field:   "unit_id",
			Message: "unidade ativa inválida para upload de logomarca",
		}
	}
	if s.storageClient == nil {
		return LogoUploadURLView{}, ErrStorageUnavailable
	}

	variant, err := normalizeLogoVariant(req.Variant)
	if err != nil {
		return LogoUploadURLView{}, err
	}

	contentType := normalizeBrandingMIME(req.ContentType)
	if contentType != "image/png" && contentType != "image/jpeg" {
		return LogoUploadURLView{}, &ValidationError{
			Field:   "content_type",
			Message: "Tipo MIME inválido para logomarca. Apenas image/png e image/jpeg são aceitos.",
		}
	}

	if req.SizeBytes <= 0 || req.SizeBytes > MaxLogoSizeBytes {
		return LogoUploadURLView{}, &ValidationError{
			Field:   "size_bytes",
			Message: "O tamanho da logomarca deve ser entre 1 byte e 2 MiB.",
		}
	}

	err = db.WithTenantTx(ctx, s.appPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		row, qErr := q.GetClinicProfileByUnit(txCtx, sqlc.GetClinicProfileByUnitParams{
			TenantID: pgtype.UUID{Bytes: access.TenantID, Valid: true},
			UnitID:   pgtype.UUID{Bytes: access.UnitID, Valid: true},
		})
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrNotFound
			}
			return fmt.Errorf("clinicprofile: falha ao consultar perfil para cota de upload: %w", qErr)
		}

		limits, lErr := decodePlanLimits(row.PlanLimitsJson)
		if lErr != nil {
			return lErr
		}

		prevSize := previousLogoSizeForVariant(variant, row.LogoSizeBytes, row.LogoMonoSizeBytes)
		deltaBytes := req.SizeBytes - prevSize
		return entitlements.EvaluateStorageQuota(
			limits.MaxStorageBytes,
			row.StorageUsedBytes,
			deltaBytes,
			entitlements.StorageCategoryClinicLogo,
		)
	})
	if err != nil {
		return LogoUploadURLView{}, err
	}

	uploadID, err := uuid.NewV7()
	if err != nil {
		return LogoUploadURLView{}, fmt.Errorf("clinicprofile: falha ao gerar upload_id: %w", err)
	}
	stagingKey := fmt.Sprintf("staging/%s/%s", access.TenantID, uploadID)

	signed, err := s.storageClient.PresignUpload(ctx, storage.UploadPresignRequest{
		ObjectKey:   stagingKey,
		ContentType: contentType,
		MaxBytes:    MaxLogoSizeBytes,
		TTL:         s.uploadURLTTL,
	})
	if err != nil {
		return LogoUploadURLView{}, fmt.Errorf("clinicprofile: falha ao emitir Signed URL de upload: %w", err)
	}

	return LogoUploadURLView{
		UploadID:        uploadID,
		UploadURL:       signed.URL,
		Method:          signed.Method,
		ExpiresAt:       signed.ExpiresAt,
		RequiredHeaders: signed.RequiredHeaders,
	}, nil
}

// ConfirmLogoUpload verifica ativo em staging, revalida cota com FOR UPDATE, promove para branding e audita.
func (s *Service) ConfirmLogoUpload(
	ctx context.Context,
	access platformauth.AccessContext,
	ifMatch string,
	req ConfirmLogoUploadRequest,
) (ConfirmLogoUploadView, error) {
	if s == nil || s.appPool == nil {
		return ConfirmLogoUploadView{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UnitID == uuid.Nil {
		return ConfirmLogoUploadView{}, &ValidationError{
			Field:   "unit_id",
			Message: "unidade ativa inválida para confirmação de logomarca",
		}
	}
	if s.storageClient == nil {
		return ConfirmLogoUploadView{}, ErrStorageUnavailable
	}

	if req.UploadID == uuid.Nil {
		return ConfirmLogoUploadView{}, &ValidationError{
			Field:   "upload_id",
			Message: "upload_id inválido.",
		}
	}
	variant, err := normalizeLogoVariant(req.Variant)
	if err != nil {
		return ConfirmLogoUploadView{}, err
	}

	expectedVersion, ok := parseIfMatchVersion(ifMatch)
	if !ok {
		return ConfirmLogoUploadView{}, ErrConcurrentModification
	}

	stagingKey := fmt.Sprintf("staging/%s/%s", access.TenantID, req.UploadID)
	statInfo, err := s.storageClient.Stat(ctx, stagingKey)
	if err != nil {
		if errors.Is(err, storage.ErrObjectNotFound) {
			return ConfirmLogoUploadView{}, ErrNotFound
		}
		return ConfirmLogoUploadView{}, fmt.Errorf("clinicprofile: falha ao consultar staging: %w", err)
	}
	if statInfo.SizeBytes <= 0 || statInfo.SizeBytes > MaxLogoSizeBytes {
		s.bestEffortDelete(ctx, stagingKey)
		return ConfirmLogoUploadView{}, &ValidationError{
			Field:   "file",
			Message: "O arquivo enviado excede o limite de 2 MiB ou está vazio.",
		}
	}

	rc, _, err := s.storageClient.Get(ctx, stagingKey)
	if err != nil {
		if errors.Is(err, storage.ErrObjectNotFound) {
			return ConfirmLogoUploadView{}, ErrNotFound
		}
		return ConfirmLogoUploadView{}, fmt.Errorf("clinicprofile: falha ao ler objeto em staging: %w", err)
	}
	data, readErr := io.ReadAll(io.LimitReader(rc, MaxLogoSizeBytes+1))
	if closeErr := rc.Close(); closeErr != nil && readErr == nil {
		readErr = closeErr
	}
	if readErr != nil {
		return ConfirmLogoUploadView{}, fmt.Errorf("clinicprofile: falha ao ler bytes em staging: %w", readErr)
	}
	if int64(len(data)) > MaxLogoSizeBytes {
		s.bestEffortDelete(ctx, stagingKey)
		return ConfirmLogoUploadView{}, &ValidationError{
			Field:   "file",
			Message: "O arquivo enviado excede o limite de 2 MiB.",
		}
	}

	verified, err := VerifyBrandingImage("", data)
	if err != nil {
		s.bestEffortDelete(ctx, stagingKey)
		return ConfirmLogoUploadView{}, err
	}

	destKey := fmt.Sprintf("tenants/%s/branding/%s-%s%s", access.TenantID, strings.ToLower(variant), req.UploadID, verified.Extension)
	now := s.now().UTC()
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}

	var (
		newVersion    int32
		prevAssetPath *string
		finalLogoPath *string
		finalMonoPath *string
		promoted      bool
	)

	err = db.WithTenantTx(ctx, s.appPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: access.TenantID, Valid: true}
		pgUnitID := pgtype.UUID{Bytes: access.UnitID, Valid: true}

		beforeRow, qErr := q.GetClinicProfileByUnitForUpdate(txCtx, sqlc.GetClinicProfileByUnitForUpdateParams{
			TenantID: pgTenantID,
			UnitID:   pgUnitID,
		})
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrNotFound
			}
			return fmt.Errorf("clinicprofile: falha ao bloquear perfil para confirmação de logo: %w", qErr)
		}

		if int(beforeRow.ProfileVersion) != expectedVersion {
			return ErrConcurrentModification
		}

		limits, lErr := decodePlanLimits(beforeRow.PlanLimitsJson)
		if lErr != nil {
			return lErr
		}

		prevSize := previousLogoSizeForVariant(variant, beforeRow.LogoSizeBytes, beforeRow.LogoMonoSizeBytes)
		deltaBytes := verified.SizeBytes - prevSize
		if quotaErr := entitlements.EvaluateStorageQuota(
			limits.MaxStorageBytes,
			beforeRow.StorageUsedBytes,
			deltaBytes,
			entitlements.StorageCategoryClinicLogo,
		); quotaErr != nil {
			return quotaErr
		}

		if _, pErr := s.storageClient.Put(txCtx, destKey, verified.ContentType, bytes.NewReader(data)); pErr != nil {
			return fmt.Errorf("clinicprofile: falha ao promover ativo de branding: %w", pErr)
		}
		promoted = true

		if variant == LogoVariantPrimary {
			prevAssetPath = beforeRow.LogoGcsPath
			finalLogoPath = &destKey
			finalMonoPath = beforeRow.LogoMonoGcsPath
			newVersion, qErr = q.UpdateClinicPrimaryLogo(txCtx, sqlc.UpdateClinicPrimaryLogoParams{
				TenantID:      pgTenantID,
				UnitID:        pgUnitID,
				LogoGcsPath:   &destKey,
				LogoSizeBytes: verified.SizeBytes,
				UpdatedAt:     nowTS,
			})
		} else {
			prevAssetPath = beforeRow.LogoMonoGcsPath
			finalLogoPath = beforeRow.LogoGcsPath
			finalMonoPath = &destKey
			newVersion, qErr = q.UpdateClinicMonoLogo(txCtx, sqlc.UpdateClinicMonoLogoParams{
				TenantID:          pgTenantID,
				UnitID:            pgUnitID,
				LogoMonoGcsPath:   &destKey,
				LogoMonoSizeBytes: verified.SizeBytes,
				UpdatedAt:         nowTS,
			})
		}
		if qErr != nil {
			return fmt.Errorf("clinicprofile: falha ao atualizar caminho de logo em clinic_profiles: %w", qErr)
		}

		if _, sErr := q.ApplyTenantStorageDelta(txCtx, sqlc.ApplyTenantStorageDeltaParams{
			ID:         pgTenantID,
			UpdatedAt:  nowTS,
			DeltaBytes: deltaBytes,
		}); sErr != nil {
			return fmt.Errorf("clinicprofile: falha ao atualizar storage_used_bytes do tenant: %w", sErr)
		}

		beforeAddr, beforeMeta, beforeContacts, uErr := unmarshalClinicJSONFields(
			beforeRow.AddressJson,
			beforeRow.CountryMetadataJson,
			beforeRow.ContactsJson,
		)
		if uErr != nil {
			return uErr
		}
		beforeSnap := snapshotFromRow(beforeRow, beforeAddr, beforeMeta, beforeContacts)
		afterSnap := beforeSnap
		afterSnap.Version = int(newVersion)
		if variant == LogoVariantPrimary {
			afterSnap.LogoGCSPath = &destKey
			afterSnap.LogoSizeBytes = verified.SizeBytes
		} else {
			afterSnap.LogoMonoGCSPath = &destKey
			afterSnap.LogoMonoSizeBytes = verified.SizeBytes
		}
		return insertClinicProfileAuditLog(txCtx, q, access, now, beforeSnap, afterSnap)
	})
	if err != nil {
		if promoted {
			s.bestEffortDelete(ctx, destKey)
		}
		return ConfirmLogoUploadView{}, err
	}

	s.bestEffortDelete(ctx, stagingKey)
	if prevAssetPath != nil && *prevAssetPath != "" && *prevAssetPath != destKey {
		s.bestEffortDelete(ctx, *prevAssetPath)
	}

	logoURL, err := s.presignLogoDownload(ctx, finalLogoPath)
	if err != nil {
		return ConfirmLogoUploadView{}, err
	}
	logoMonoURL, err := s.presignLogoDownload(ctx, finalMonoPath)
	if err != nil {
		return ConfirmLogoUploadView{}, err
	}

	return ConfirmLogoUploadView{
		Version:     int(newVersion),
		Variant:     variant,
		LogoURL:     logoURL,
		LogoMonoURL: logoMonoURL,
		SizeBytes:   verified.SizeBytes,
	}, nil
}

func (s *Service) buildProfileViewInTx(
	ctx context.Context,
	q *sqlc.Queries,
	pgTenantID pgtype.UUID,
	row sqlc.GetClinicProfileByUnitRow,
	now time.Time,
) (ClinicProfileView, error) {
	enabledModules, err := loadEnabledModules(ctx, q, pgTenantID, now)
	if err != nil {
		return ClinicProfileView{}, err
	}
	pack := s.locRegistry.Resolve(row.EffectiveCountryCode, enabledModules)

	addr, meta, contacts, err := unmarshalClinicJSONFields(row.AddressJson, row.CountryMetadataJson, row.ContactsJson)
	if err != nil {
		return ClinicProfileView{}, err
	}

	directorsRows, err := q.ListEligibleTechnicalDirectors(ctx, pgTenantID)
	if err != nil {
		return ClinicProfileView{}, fmt.Errorf("clinicprofile: falha ao listar diretores técnicos elegíveis: %w", err)
	}
	eligible := make([]EligibleTechnicalDirector, 0, len(directorsRows))
	for _, dr := range directorsRows {
		if _, licErr := pack.ValidateProfessionalLicense(localization.ProfessionalLicense{
			Authority: dr.LicenseAuthority,
			Region:    dr.LicenseRegion,
			Number:    dr.LicenseNumber,
		}); licErr != nil {
			continue
		}
		formatted := strings.TrimSpace(dr.LicenseFormatted)
		if formatted == "" {
			if norm, nErr := pack.ValidateProfessionalLicense(localization.ProfessionalLicense{
				Authority: dr.LicenseAuthority,
				Region:    dr.LicenseRegion,
				Number:    dr.LicenseNumber,
			}); nErr == nil {
				formatted = norm.Formatted
			}
		}
		eligible = append(eligible, EligibleTechnicalDirector{
			UserID:           dr.UserID.Bytes,
			FullName:         dr.FullName,
			LicenseFormatted: formatted,
		})
	}

	var directorUserID *uuid.UUID
	clinicalDocsReady := false
	if row.TechnicalDirectorUserID.Valid {
		uid := uuid.UUID(row.TechnicalDirectorUserID.Bytes)
		directorUserID = &uid
		if dirErr := validateTechnicalDirectorInTx(ctx, q, pgTenantID, pack, directorUserID); dirErr == nil {
			clinicalDocsReady = true
		}
	}

	var taxIDFormatted *string
	if row.TaxID != nil && strings.TrimSpace(*row.TaxID) != "" {
		docType := ""
		if row.TaxIDType != nil {
			docType = *row.TaxIDType
		}
		formatted := pack.FormatDocument(docType, *row.TaxID)
		taxIDFormatted = &formatted
	}

	var expiresAtStr *string
	if row.SanitaryLicenseExpiresAt.Valid {
		formattedDate := row.SanitaryLicenseExpiresAt.Time.Format("2006-01-02")
		expiresAtStr = &formattedDate
	}

	logoURL, err := s.presignLogoDownload(ctx, row.LogoGcsPath)
	if err != nil {
		return ClinicProfileView{}, err
	}
	logoMonoURL, err := s.presignLogoDownload(ctx, row.LogoMonoGcsPath)
	if err != nil {
		return ClinicProfileView{}, err
	}

	return ClinicProfileView{
		UnitID:                     row.UnitID.Bytes,
		Version:                    int(row.ProfileVersion),
		EntityType:                 row.EntityType,
		LegalName:                  row.LegalName,
		TradeName:                  row.TradeName,
		TaxIDType:                  row.TaxIDType,
		TaxIDNormalized:            row.TaxID,
		TaxIDFormatted:             taxIDFormatted,
		HealthFacilityReg:          row.HealthFacilityReg,
		SanitaryLicenseNum:         row.SanitaryLicenseNum,
		SanitaryLicenseExpiresAt:   expiresAtStr,
		TechnicalDirectorUserID:    directorUserID,
		EligibleTechnicalDirectors: eligible,
		ClinicalDocsReady:          clinicalDocsReady,
		Address:                    addr,
		CountryMetadata:            meta,
		Contacts:                   contacts,
		PrimaryColor:               row.PrimaryColor,
		FooterText:                 row.FooterText,
		LogoURL:                    logoURL,
		LogoMonoURL:                logoMonoURL,
	}, nil
}

func (s *Service) presignLogoDownload(ctx context.Context, objectPath *string) (*string, error) {
	if objectPath == nil || strings.TrimSpace(*objectPath) == "" {
		return nil, nil
	}
	if s.storageClient == nil {
		s.logger.Warn("storageClient nil ao tentar gerar Signed URL de download de branding",
			slog.String("object_path", *objectPath),
		)
		return nil, nil
	}
	signed, err := s.storageClient.PresignDownload(ctx, storage.DownloadPresignRequest{
		ObjectKey:   *objectPath,
		ContentType: inferBrandingContentTypeFromKey(*objectPath),
		TTL:         s.downloadURLTTL,
	})
	if err != nil {
		return nil, fmt.Errorf("clinicprofile: falha ao gerar Signed URL de download: %w", err)
	}
	return &signed.URL, nil
}

func (s *Service) bestEffortDelete(ctx context.Context, objectKey string) {
	if s.storageClient == nil || strings.TrimSpace(objectKey) == "" {
		return
	}
	if err := s.storageClient.Delete(ctx, objectKey); err != nil {
		s.logger.Warn("falha ao remover objeto temporário/substituído do storage",
			slog.String("object_key", objectKey),
			slog.String("error", err.Error()),
		)
	}
}

func inferBrandingContentTypeFromKey(key string) string {
	lower := strings.ToLower(strings.TrimSpace(key))
	switch {
	case strings.HasSuffix(lower, ".jpg"), strings.HasSuffix(lower, ".jpeg"):
		return "image/jpeg"
	case strings.HasSuffix(lower, ".png"):
		return "image/png"
	default:
		return "application/octet-stream"
	}
}

func validateProfileBaseInputs(req UpdateClinicProfileRequest) (UpdateClinicProfileRequest, pgtype.Date, error) {
	entityType := strings.ToUpper(strings.TrimSpace(req.EntityType))
	if entityType != localization.EntityTypeIndividual && entityType != localization.EntityTypeOrganization {
		return UpdateClinicProfileRequest{}, pgtype.Date{}, &ValidationError{
			Field:   "entity_type",
			Message: "entity_type deve ser INDIVIDUAL ou ORGANIZATION.",
		}
	}

	legalName := strings.TrimSpace(req.LegalName)
	if legalName == "" {
		return UpdateClinicProfileRequest{}, pgtype.Date{}, &ValidationError{
			Field:   "legal_name",
			Message: "A razão social ou nome legal é obrigatória.",
		}
	}

	tradeName := strings.TrimSpace(req.TradeName)
	if tradeName == "" {
		return UpdateClinicProfileRequest{}, pgtype.Date{}, &ValidationError{
			Field:   "trade_name",
			Message: "O nome fantasia é obrigatório.",
		}
	}

	primaryColor := trimNullableString(req.PrimaryColor)
	if primaryColor != nil {
		if !hexColorRegex.MatchString(*primaryColor) {
			return UpdateClinicProfileRequest{}, pgtype.Date{}, &ValidationError{
				Field:   "primary_color",
				Message: "A cor primária deve seguir o formato hexadecimal #RRGGBB.",
			}
		}
		upper := strings.ToUpper(*primaryColor)
		primaryColor = &upper
	}

	var expiresDate pgtype.Date
	expiresStr := trimNullableString(req.SanitaryLicenseExpiresAt)
	if expiresStr != nil {
		parsed, err := time.Parse("2006-01-02", *expiresStr)
		if err != nil {
			return UpdateClinicProfileRequest{}, pgtype.Date{}, &ValidationError{
				Field:   "sanitary_license_expires_at",
				Message: "A data de vencimento do alvará sanitário deve estar no formato YYYY-MM-DD.",
			}
		}
		expiresDate = pgtype.Date{Time: parsed, Valid: true}
	}

	contacts, err := validateContacts(req.Contacts)
	if err != nil {
		return UpdateClinicProfileRequest{}, pgtype.Date{}, err
	}

	return UpdateClinicProfileRequest{
		EntityType:               entityType,
		LegalName:                legalName,
		TradeName:                tradeName,
		TaxIDType:                trimNullableString(req.TaxIDType),
		TaxID:                    trimNullableString(req.TaxID),
		HealthFacilityReg:        trimNullableString(req.HealthFacilityReg),
		SanitaryLicenseNum:       trimNullableString(req.SanitaryLicenseNum),
		SanitaryLicenseExpiresAt: expiresStr,
		TechnicalDirectorUserID:  req.TechnicalDirectorUserID,
		Address:                  req.Address,
		CountryMetadata:          req.CountryMetadata,
		Contacts:                 contacts,
		PrimaryColor:             primaryColor,
		FooterText:               trimNullableString(req.FooterText),
	}, expiresDate, nil
}

func validateContacts(in ClinicContacts) (ClinicContacts, error) {
	phone := strings.TrimSpace(in.Phone)
	if phone != "" && !e164Regex.MatchString(phone) {
		return ClinicContacts{}, &ValidationError{
			Field:   "contacts.phone",
			Message: "O telefone deve estar no formato E.164 (ex.: +5511999998888).",
		}
	}

	whatsapp := strings.TrimSpace(in.WhatsApp)
	if whatsapp != "" && !e164Regex.MatchString(whatsapp) {
		return ClinicContacts{}, &ValidationError{
			Field:   "contacts.whatsapp",
			Message: "O WhatsApp deve estar no formato E.164 (ex.: +5511999998888).",
		}
	}

	email := strings.TrimSpace(in.Email)
	if email != "" {
		addr, err := mail.ParseAddress(email)
		if err != nil || addr.Address != email {
			return ClinicContacts{}, &ValidationError{
				Field:   "contacts.email",
				Message: "E-mail institucional inválido.",
			}
		}
	}

	website := strings.TrimSpace(in.Website)
	if website != "" {
		parsed, err := url.ParseRequestURI(website)
		if err != nil || (parsed.Scheme != "http" && parsed.Scheme != "https") || parsed.Host == "" {
			return ClinicContacts{}, &ValidationError{
				Field:   "contacts.website",
				Message: "Website institucional inválido (use http:// ou https://).",
			}
		}
	}

	var social map[string]string
	if len(in.SocialLinks) > 0 {
		social = make(map[string]string, len(in.SocialLinks))
		for k, v := range in.SocialLinks {
			ck := strings.TrimSpace(k)
			cv := strings.TrimSpace(v)
			if ck != "" && cv != "" {
				social[ck] = cv
			}
		}
	}

	return ClinicContacts{
		Phone:       phone,
		WhatsApp:    whatsapp,
		Email:       email,
		Website:     website,
		SocialLinks: social,
	}, nil
}

func resolveClinicTaxIDWithPreservation(
	pack localization.CountryPack,
	prevEntityType string,
	prevTaxIDType *string,
	prevTaxID *string,
	currEntityType string,
	currTaxIDType *string,
	currTaxID *string,
) (outType, outNorm *string, err error) {
	prevTypeStr := derefTrimmed(prevTaxIDType)
	prevValStr := derefTrimmed(prevTaxID)
	currTypeStr := derefTrimmed(currTaxIDType)
	currValStr := derefTrimmed(currTaxID)

	if currTypeStr == "" && currValStr == "" {
		return nil, nil, nil
	}

	if strings.EqualFold(prevEntityType, currEntityType) {
		res, changeErr := localization.ValidateDocumentOnChange(
			localization.DocumentSnapshot{Type: prevTypeStr, Value: prevValStr},
			localization.DocumentSnapshot{Type: currTypeStr, Value: currValStr},
			func(docType, raw string) (localization.NormalizedDocument, error) {
				return pack.ValidateClinicTaxID(currEntityType, docType, raw)
			},
		)
		if changeErr != nil {
			return nil, nil, changeErr
		}
		if !res.Revalidated {
			return prevTaxIDType, prevTaxID, nil
		}
		docType := res.Document.Type
		norm := res.Document.Normalized
		return &docType, &norm, nil
	}

	doc, valErr := pack.ValidateClinicTaxID(currEntityType, currTypeStr, currValStr)
	if valErr != nil {
		return nil, nil, valErr
	}
	return &doc.Type, &doc.Normalized, nil
}

func resolveAddressWithPreservation(
	pack localization.CountryPack,
	prev localization.Address,
	curr localization.Address,
) (localization.Address, error) {
	if canonicalAddressEqual(prev, curr) {
		return prev, nil
	}
	return pack.ValidateAddress(curr)
}

func resolveMetadataWithPreservation(
	pack localization.CountryPack,
	prev map[string]any,
	curr map[string]any,
) (map[string]any, error) {
	if canonicalMetadataEqual(prev, curr) {
		if prev == nil {
			return map[string]any{}, nil
		}
		return prev, nil
	}
	return pack.ValidateClinicMetadata(curr)
}

func validateTechnicalDirectorInTx(
	ctx context.Context,
	q *sqlc.Queries,
	pgTenantID pgtype.UUID,
	pack localization.CountryPack,
	directorID *uuid.UUID,
) error {
	if directorID == nil || *directorID == uuid.Nil {
		return nil
	}
	cand, err := q.GetTechnicalDirectorCandidate(ctx, sqlc.GetTechnicalDirectorCandidateParams{
		TenantID: pgTenantID,
		ID:       pgtype.UUID{Bytes: *directorID, Valid: true},
	})
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return &ValidationError{
				Field:   "technical_director_user_id",
				Message: "Responsável Técnico não encontrado neste tenant.",
			}
		}
		return fmt.Errorf("clinicprofile: falha ao consultar Responsável Técnico: %w", err)
	}

	if cand.Status != platformauth.UserStatusActive || !cand.IsDentist {
		return &ValidationError{
			Field:   "technical_director_user_id",
			Message: "O Responsável Técnico deve ser um cirurgião-dentista ativo.",
		}
	}

	authority := derefTrimmed(cand.LicenseAuthority)
	region := derefTrimmed(cand.LicenseRegion)
	number := derefTrimmed(cand.LicenseNumber)
	if authority == "" || number == "" {
		return &ValidationError{
			Field:   "technical_director_user_id",
			Message: "O Responsável Técnico deve possuir licença de conselho válida.",
		}
	}

	if _, licErr := pack.ValidateProfessionalLicense(localization.ProfessionalLicense{
		Authority: authority,
		Region:    region,
		Number:    number,
	}); licErr != nil {
		return &ValidationError{
			Field:   "technical_director_user_id",
			Message: "A licença de conselho do Responsável Técnico é inválida para o pacote regional ativo.",
		}
	}
	return nil
}

func canonicalAddressEqual(a, b localization.Address) bool {
	return strings.TrimSpace(a.Street) == strings.TrimSpace(b.Street) &&
		strings.TrimSpace(a.Number) == strings.TrimSpace(b.Number) &&
		strings.TrimSpace(a.Complement) == strings.TrimSpace(b.Complement) &&
		strings.TrimSpace(a.District) == strings.TrimSpace(b.District) &&
		strings.TrimSpace(a.City) == strings.TrimSpace(b.City) &&
		strings.EqualFold(strings.TrimSpace(a.State), strings.TrimSpace(b.State)) &&
		canonicalPostalCode(a.PostalCode) == canonicalPostalCode(b.PostalCode) &&
		strings.EqualFold(strings.TrimSpace(a.Country), strings.TrimSpace(b.Country))
}

func canonicalPostalCode(raw string) string {
	var b strings.Builder
	for _, r := range strings.TrimSpace(raw) {
		if r == '-' || r == ' ' {
			continue
		}
		b.WriteRune(r)
	}
	return strings.ToUpper(b.String())
}

func canonicalMetadataEqual(a, b map[string]any) bool {
	if len(a) == 0 && len(b) == 0 {
		return true
	}
	return reflect.DeepEqual(a, b)
}

func unmarshalClinicJSONFields(addrRaw, metaRaw, contactsRaw []byte) (
	addr localization.Address,
	meta map[string]any,
	contacts ClinicContacts,
	err error,
) {
	if len(addrRaw) > 0 {
		if uErr := json.Unmarshal(addrRaw, &addr); uErr != nil {
			return addr, nil, contacts, fmt.Errorf("clinicprofile: falha ao decodificar address_json: %w", uErr)
		}
	}
	if len(metaRaw) > 0 {
		if uErr := json.Unmarshal(metaRaw, &meta); uErr != nil {
			return addr, nil, contacts, fmt.Errorf("clinicprofile: falha ao decodificar country_metadata_json: %w", uErr)
		}
	}
	if meta == nil {
		meta = map[string]any{}
	}
	if len(contactsRaw) > 0 {
		if uErr := json.Unmarshal(contactsRaw, &contacts); uErr != nil {
			return addr, nil, contacts, fmt.Errorf("clinicprofile: falha ao decodificar contacts_json: %w", uErr)
		}
	}
	return addr, meta, contacts, nil
}

func decodePlanLimits(raw []byte) (entitlements.PlanLimits, error) {
	var limits entitlements.PlanLimits
	if len(raw) > 0 {
		if err := json.Unmarshal(raw, &limits); err != nil {
			return entitlements.PlanLimits{}, fmt.Errorf("clinicprofile: falha ao decodificar plan_limits_json: %w", err)
		}
	}
	return limits, nil
}

func previousLogoSizeForVariant(variant string, primarySize, monoSize int64) int64 {
	if variant == LogoVariantPrimary {
		return primarySize
	}
	return monoSize
}

func normalizeLogoVariant(raw string) (string, error) {
	v := strings.ToUpper(strings.TrimSpace(raw))
	if v != LogoVariantPrimary && v != LogoVariantMonochrome {
		return "", &ValidationError{
			Field:   "variant",
			Message: "A variante da logomarca deve ser PRIMARY ou MONOCHROME.",
		}
	}
	return v, nil
}

func parseIfMatchVersion(raw string) (int, bool) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return 0, false
	}
	trimmed = strings.TrimPrefix(trimmed, "W/")
	trimmed = strings.Trim(trimmed, `"`)
	if len(trimmed) < 2 || (trimmed[0] != 'v' && trimmed[0] != 'V') {
		return 0, false
	}
	ver, err := strconv.Atoi(trimmed[1:])
	if err != nil || ver <= 0 {
		return 0, false
	}
	return ver, true
}

func loadEnabledModules(ctx context.Context, q *sqlc.Queries, tenantID pgtype.UUID, now time.Time) (map[string]bool, error) {
	rows, err := q.ListTenantEntitlements(ctx, tenantID)
	if err != nil {
		return nil, fmt.Errorf("clinicprofile: falha ao consultar tenant_entitlements: %w", err)
	}
	modules := make(map[string]bool, len(rows))
	for _, r := range rows {
		if !r.ContractedEnabled || !r.OperationalEnabled {
			continue
		}
		if r.ValidUntil.Valid && !r.ValidUntil.Time.After(now) {
			continue
		}
		code := strings.ToUpper(strings.TrimSpace(r.ModuleCode))
		if code != "" {
			modules[code] = true
		}
	}
	return modules, nil
}

func snapshotFromRow(
	row sqlc.GetClinicProfileByUnitForUpdateRow,
	addr localization.Address,
	meta map[string]any,
	contacts ClinicContacts,
) clinicProfileAuditSnapshot {
	var directorID *uuid.UUID
	if row.TechnicalDirectorUserID.Valid {
		uid := uuid.UUID(row.TechnicalDirectorUserID.Bytes)
		directorID = &uid
	}
	var expiresAt *string
	if row.SanitaryLicenseExpiresAt.Valid {
		s := row.SanitaryLicenseExpiresAt.Time.Format("2006-01-02")
		expiresAt = &s
	}
	return clinicProfileAuditSnapshot{
		UnitID:                   row.UnitID.Bytes,
		Version:                  int(row.ProfileVersion),
		EntityType:               row.EntityType,
		LegalName:                row.LegalName,
		TradeName:                row.TradeName,
		TaxIDType:                row.TaxIDType,
		TaxID:                    row.TaxID,
		HealthFacilityReg:        row.HealthFacilityReg,
		SanitaryLicenseNum:       row.SanitaryLicenseNum,
		SanitaryLicenseExpiresAt: expiresAt,
		TechnicalDirectorUserID:  directorID,
		Address:                  addr,
		CountryMetadata:          meta,
		Contacts:                 contacts,
		PrimaryColor:             row.PrimaryColor,
		FooterText:               row.FooterText,
		LogoGCSPath:              row.LogoGcsPath,
		LogoSizeBytes:            row.LogoSizeBytes,
		LogoMonoGCSPath:          row.LogoMonoGcsPath,
		LogoMonoSizeBytes:        row.LogoMonoSizeBytes,
	}
}

func insertClinicProfileAuditLog(
	ctx context.Context,
	q *sqlc.Queries,
	access platformauth.AccessContext,
	now time.Time,
	beforeSnap clinicProfileAuditSnapshot,
	afterSnap clinicProfileAuditSnapshot,
) error {
	logID, err := uuid.NewV7()
	if err != nil {
		return fmt.Errorf("clinicprofile: falha ao gerar id de audit_logs: %w", err)
	}
	beforeBytes, err := json.Marshal(beforeSnap)
	if err != nil {
		return fmt.Errorf("clinicprofile: falha ao serializar before_state_json: %w", err)
	}
	afterBytes, err := json.Marshal(afterSnap)
	if err != nil {
		return fmt.Errorf("clinicprofile: falha ao serializar after_state_json: %w", err)
	}

	var actorUserID pgtype.UUID
	if access.UserID != uuid.Nil {
		actorUserID = pgtype.UUID{Bytes: access.UserID, Valid: true}
	}

	return q.InsertTenantAuditLog(ctx, sqlc.InsertTenantAuditLogParams{
		TenantID:        pgtype.UUID{Bytes: access.TenantID, Valid: true},
		ID:              pgtype.UUID{Bytes: logID, Valid: true},
		UnitID:          pgtype.UUID{Bytes: access.UnitID, Valid: true},
		TimestampUtc:    pgtype.Timestamptz{Time: now, Valid: true},
		ActorUserID:     actorUserID,
		ActorName:       access.UserFullName,
		ActorRole:       access.RoleCode,
		ModuleCode:      entitlements.ModuleCore,
		ActionType:      "UPDATE",
		EntityType:      "ClinicProfile",
		EntityID:        pgtype.UUID{Bytes: access.UnitID, Valid: true},
		BeforeStateJson: beforeBytes,
		AfterStateJson:  afterBytes,
		IpAddress:       trimNullableString(&access.RequestMeta.IPAddress),
		UserAgent:       trimNullableString(&access.RequestMeta.UserAgent),
		Justification:   nil,
	})
}

func trimNullableString(val *string) *string {
	if val == nil {
		return nil
	}
	trimmed := strings.TrimSpace(*val)
	if trimmed == "" {
		return nil
	}
	return &trimmed
}

func derefTrimmed(val *string) string {
	if val == nil {
		return ""
	}
	return strings.TrimSpace(*val)
}
