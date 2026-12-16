package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"slices"
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"
	"google.golang.org/api/idtoken"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
)

const defaultAdminAPIBaseURL = "http://localhost:8080"

// RunOptions configura as dependências injetáveis da admin-cli (evita os.Exit e estado global nos testes).
type RunOptions struct {
	LookupEnv  func(string) (string, bool)
	HTTPClient *http.Client
	Stdout     io.Writer
	Stderr     io.Writer
}

// Run executa os subcomandos operacionais da admin-cli retornando o código de saída do processo.
func Run(ctx context.Context, args []string, opts RunOptions) int {
	stdout := opts.Stdout
	if stdout == nil {
		stdout = os.Stdout
	}
	stderr := opts.Stderr
	if stderr == nil {
		stderr = os.Stderr
	}
	lookupEnv := opts.LookupEnv
	if lookupEnv == nil {
		lookupEnv = os.LookupEnv
	}
	httpClient := opts.HTTPClient
	if httpClient == nil {
		httpClient = &http.Client{Timeout: 30 * time.Second}
	}

	if len(args) < 2 {
		writeErrf(stderr, "uso: admin-cli tenants <provision|list|get|status|entitlements|reconcile> [flags]\n")
		return 2
	}

	if args[0] == "provisioning" && args[1] == "list" {
		return runProvisioningList(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	}
	if args[0] != "tenants" {
		writeErrf(stderr, "uso: admin-cli tenants <provision|list|get|status|entitlements|reconcile> [flags]\n")
		return 2
	}

	switch args[1] {
	case "provision":
		return runTenantsProvision(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	case "list":
		return runTenantsList(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	case "get":
		return runTenantsGet(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	case "status":
		return runTenantsStatus(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	case "entitlements":
		return runTenantsEntitlements(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	case "reconcile":
		return runTenantsReconcile(ctx, args[2:], lookupEnv, httpClient, stdout, stderr)
	default:
		writeErrf(stderr, "subcomando desconhecido %q; use: provision, list, get, status, entitlements ou reconcile\n", args[1])
		return 2
	}
}

func runTenantsProvision(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("tenants provision", flag.ContinueOnError)
	fs.SetOutput(stderr)

	country := fs.String("country", "", "Código ISO 3166-1 alpha-2 do país (ex.: BR)")
	locale := fs.String("locale", "", "Locale BCP 47 padrão (ex.: pt-BR)")
	currency := fs.String("currency", "", "Moeda ISO 4217 padrão (ex.: BRL)")
	timezone := fs.String("timezone", "UTC", "Timezone IANA da unidade padrão")
	plan := fs.String("plan", "ESSENCIAL", "Plano comercial (INDIVIDUAL, ESSENCIAL, CLINICA, CORPORATIVO)")
	billingProvider := fs.String("billing-provider", "", "Provedor externo de cobrança (opcional, ex.: asaas, stripe)")
	billingSubID := fs.String("billing-subscription-id", "", "ID externo da assinatura no BillingProvider (opcional)")
	addons := fs.String("addons", "", "Módulos adicionais separados por vírgula (ex.: MOD-FIN)")
	entityType := fs.String("entity-type", "ORGANIZATION", "Tipo de entidade (INDIVIDUAL | ORGANIZATION)")
	dataRegion := fs.String("data-region", "southamerica-east1", "Região de residência dos dados")
	legalName := fs.String("legal-name", "", "Razão social da clínica")
	tradeName := fs.String("trade-name", "", "Nome fantasia da clínica")
	email := fs.String("email", "", "E-mail do usuário master Administrador")
	fullName := fs.String("full-name", "", "Nome completo do usuário master")
	firebaseUID := fs.String("firebase-uid", "", "Firebase UID pré-existente (opcional)")
	isDentist := fs.Bool("is-dentist", false, "Indica se o usuário master também é dentista")
	sendInvite := fs.Bool("send-invite", false, "Cria usuário em INVITED e envia convite seguro por e-mail")
	reason := fs.String("reason", "", "Justificativa obrigatória para auditoria administrativa")
	idempotencyKey := fs.String("idempotency-key", "", "Chave de idempotência determinística (opcional; gera UUIDv7 se vazia)")
	onboardingID := fs.String("onboarding-id", "", "Identificador de onboarding (opcional)")
	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")

	if err := fs.Parse(args); err != nil {
		return 2
	}

	// Validação local estrita de --reason antes de qualquer chamada de rede (CA-19).
	trimmedReason := strings.TrimSpace(*reason)
	if trimmedReason == "" {
		writeErrf(stderr, "erro: a flag --reason é obrigatória para provisionamento de tenant\n")
		return 2
	}
	if strings.TrimSpace(*country) == "" || strings.TrimSpace(*locale) == "" || strings.TrimSpace(*currency) == "" || strings.TrimSpace(*email) == "" {
		writeErrf(stderr, "erro: as flags --country, --locale, --currency e --email são obrigatórias\n")
		return 2
	}

	idemKey := strings.TrimSpace(*idempotencyKey)
	if idemKey == "" {
		generated, err := uuid.NewV7()
		if err != nil {
			writeErrf(stderr, "erro ao gerar idempotency-key: %v\n", err)
			return 1
		}
		idemKey = generated.String()
	}

	var addonList []string
	if rawAddons := strings.TrimSpace(*addons); rawAddons != "" {
		for _, part := range strings.Split(rawAddons, ",") {
			if norm := strings.TrimSpace(part); norm != "" {
				addonList = append(addonList, norm)
			}
		}
	}

	var clinicInput *provisioning.ClinicInput
	if strings.TrimSpace(*legalName) != "" || strings.TrimSpace(*tradeName) != "" {
		clinicInput = &provisioning.ClinicInput{
			LegalName: strings.TrimSpace(*legalName),
			TradeName: strings.TrimSpace(*tradeName),
		}
	}

	payload := provisioning.ProvisionTenantRequest{
		OnboardingID:          strings.TrimSpace(*onboardingID),
		BillingProvider:       strings.TrimSpace(*billingProvider),
		BillingSubscriptionID: strings.TrimSpace(*billingSubID),
		PlanCode:              strings.TrimSpace(*plan),
		AddonModules:          addonList,
		CountryCode:           strings.TrimSpace(*country),
		DefaultLocale:         strings.TrimSpace(*locale),
		CurrencyCode:          strings.TrimSpace(*currency),
		Timezone:              strings.TrimSpace(*timezone),
		DataRegion:            strings.TrimSpace(*dataRegion),
		EntityType:            strings.TrimSpace(*entityType),
		SendInvite:            *sendInvite,
		Reason:                trimmedReason,
		Clinic:                clinicInput,
		MasterUser: provisioning.MasterUserInput{
			FirebaseUID: strings.TrimSpace(*firebaseUID),
			FullName:    strings.TrimSpace(*fullName),
			Email:       strings.TrimSpace(*email),
			IsDentist:   *isDentist,
		},
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	bodyBytes, err := json.Marshal(payload)
	if err != nil {
		writeErrf(stderr, "erro ao serializar payload de provisionamento: %v\n", err)
		return 1
	}

	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodPost, baseURL+"/internal/v1/tenants/provision", idemKey, bodyBytes)
	if err != nil {
		writeErrf(stderr, "erro ao chamar API interna: %v\n", err)
		return 1
	}
	if status != http.StatusOK && status != http.StatusCreated {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}

	return writeJSONResponse(stdout, stderr, respBody)
}

func runTenantsList(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("tenants list", flag.ContinueOnError)
	fs.SetOutput(stderr)

	limit := fs.Int("limit", 20, "Itens por página")
	page := fs.Int("page", 1, "Número da página")
	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")

	if err := fs.Parse(args); err != nil {
		return 2
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	endpoint := fmt.Sprintf("%s/internal/v1/tenants?limit=%s&page=%s", baseURL, url.QueryEscape(strconv.Itoa(*limit)), url.QueryEscape(strconv.Itoa(*page)))

	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodGet, endpoint, "", nil)
	if err != nil {
		writeErrf(stderr, "erro ao listar tenants: %v\n", err)
		return 1
	}
	if status != http.StatusOK {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}

	return writeJSONResponse(stdout, stderr, respBody)
}

func runTenantsGet(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("tenants get", flag.ContinueOnError)
	fs.SetOutput(stderr)

	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")
	if err := fs.Parse(args); err != nil {
		return 2
	}

	remaining := fs.Args()
	if len(remaining) != 1 || strings.TrimSpace(remaining[0]) == "" {
		writeErrf(stderr, "uso: admin-cli tenants get <tenant-id>\n")
		return 2
	}

	tenantID := strings.TrimSpace(remaining[0])
	if _, err := uuid.Parse(tenantID); err != nil {
		writeErrf(stderr, "erro: tenant-id %q não é um UUID válido\n", tenantID)
		return 2
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	endpoint := fmt.Sprintf("%s/internal/v1/tenants/%s", baseURL, url.PathEscape(tenantID))

	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodGet, endpoint, "", nil)
	if err != nil {
		writeErrf(stderr, "erro ao consultar tenant: %v\n", err)
		return 1
	}
	if status != http.StatusOK {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}

	return writeJSONResponse(stdout, stderr, respBody)
}

func runTenantsStatus(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("tenants status", flag.ContinueOnError)
	fs.SetOutput(stderr)

	statusVal := fs.String("status", "", "Novo status do tenant (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED)")
	reason := fs.String("reason", "", "Justificativa obrigatória para auditoria administrativa")
	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")
	if err := fs.Parse(args); err != nil {
		return 2
	}

	remaining := fs.Args()
	if len(remaining) != 1 || strings.TrimSpace(remaining[0]) == "" {
		writeErrf(stderr, "uso: admin-cli tenants status --status <STATUS> --reason <MOTIVO> <tenant-id>\n")
		return 2
	}
	if strings.TrimSpace(*reason) == "" || strings.TrimSpace(*statusVal) == "" {
		writeErrf(stderr, "erro: as flags --status e --reason são obrigatórias\n")
		return 2
	}
	tenantID := strings.TrimSpace(remaining[0])
	if _, err := uuid.Parse(tenantID); err != nil {
		writeErrf(stderr, "erro: tenant-id %q não é um UUID válido\n", tenantID)
		return 2
	}

	bodyBytes, err := json.Marshal(provisioning.UpdateTenantStatusRequest{
		Status: strings.TrimSpace(*statusVal),
		Reason: strings.TrimSpace(*reason),
	})
	if err != nil {
		writeErrf(stderr, "erro ao serializar payload de status: %v\n", err)
		return 1
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	endpoint := fmt.Sprintf("%s/internal/v1/tenants/%s/status", baseURL, url.PathEscape(tenantID))
	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodPatch, endpoint, "", bodyBytes)
	if err != nil {
		writeErrf(stderr, "erro ao atualizar status do tenant: %v\n", err)
		return 1
	}
	if status != http.StatusOK {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}
	return writeJSONResponse(stdout, stderr, respBody)
}

func runTenantsEntitlements(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("tenants entitlements", flag.ContinueOnError)
	fs.SetOutput(stderr)

	plan := fs.String("plan", "", "Novo código do plano comercial (INDIVIDUAL, ESSENCIAL, CLINICA, CORPORATIVO)")
	statusVal := fs.String("status", "", "Novo status da assinatura (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED)")
	enableModules := fs.String("enable-modules", "", "Módulos a ativar comercialmente separados por vírgula")
	disableModules := fs.String("disable-modules", "", "Módulos a desativar comercialmente separados por vírgula")
	autoEnableDeps := fs.Bool("auto-enable-dependencies", false, "Ativa automaticamente dependências obrigatórias ausentes")
	cascadeDisable := fs.Bool("cascade-disable", false, "Desativa em cascata módulos dependentes opcionais")
	maxDentists := fs.String("max-active-dentists", "", "Limite de profissionais ativos (inteiro ou 'null' para ilimitado)")
	maxUsers := fs.String("max-active-users", "", "Limite de usuários ativos/convidados (inteiro ou 'null' para ilimitado)")
	maxUnits := fs.String("max-units", "", "Limite de unidades ativas (inteiro ou 'null' para ilimitado)")
	maxStorage := fs.String("max-storage-bytes", "", "Limite de armazenamento em bytes (inteiro ou 'null' para ilimitado)")
	maxPatients := fs.String("max-patients", "", "Limite opcional de pacientes ativos (inteiro ou 'null')")
	maxFiles := fs.String("max-files", "", "Limite opcional de arquivos armazenados (inteiro ou 'null')")
	allowExpansion := fs.String("allow-quota-expansion", "", "Habilita expansão elástica de cotas ('true', 'false' ou 'null')")
	reason := fs.String("reason", "", "Justificativa obrigatória para auditoria administrativa")
	idempotencyKey := fs.String("idempotency-key", "", "Chave de idempotência determinística (opcional; gera UUIDv7 se vazia)")
	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")

	if err := fs.Parse(args); err != nil {
		return 2
	}

	// Validação local estrita de --reason antes de qualquer chamada de rede (CA-23).
	trimmedReason := strings.TrimSpace(*reason)
	if trimmedReason == "" {
		writeErrf(stderr, "erro: a flag --reason é obrigatória para atualização de entitlements\n")
		return 2
	}

	remaining := fs.Args()
	if len(remaining) != 1 || strings.TrimSpace(remaining[0]) == "" {
		writeErrf(stderr, "uso: admin-cli tenants entitlements --reason <MOTIVO> [flags] <tenant-id>\n")
		return 2
	}
	tenantID := strings.TrimSpace(remaining[0])
	if _, err := uuid.Parse(tenantID); err != nil {
		writeErrf(stderr, "erro: tenant-id %q não é um UUID válido\n", tenantID)
		return 2
	}

	idemKey := strings.TrimSpace(*idempotencyKey)
	if idemKey == "" {
		generated, err := uuid.NewV7()
		if err != nil {
			writeErrf(stderr, "erro ao gerar idempotency-key: %v\n", err)
			return 1
		}
		idemKey = generated.String()
	}

	visited := make(map[string]bool)
	fs.Visit(func(f *flag.Flag) {
		visited[f.Name] = true
	})

	reqPayload := entitlements.UpdateTenantEntitlementsRequest{
		AutoEnableDependencies: *autoEnableDeps,
		CascadeDisable:         *cascadeDisable,
		Reason:                 trimmedReason,
	}

	if visited["plan"] && strings.TrimSpace(*plan) != "" {
		p := strings.ToUpper(strings.TrimSpace(*plan))
		reqPayload.PlanCode = &p
	}
	if visited["status"] && strings.TrimSpace(*statusVal) != "" {
		s := strings.ToUpper(strings.TrimSpace(*statusVal))
		reqPayload.Status = &s
	}

	if visited["max-active-dentists"] || visited["max-active-users"] || visited["max-units"] ||
		visited["max-storage-bytes"] || visited["max-patients"] || visited["max-files"] || visited["allow-quota-expansion"] {
		limits, limitFields, parseErr := parsePlanLimitsFlags(
			visited,
			*maxDentists, *maxUsers, *maxUnits, *maxStorage, *maxPatients, *maxFiles, *allowExpansion,
		)
		if parseErr != nil {
			writeErrf(stderr, "erro: %v\n", parseErr)
			return 2
		}
		reqPayload.PlanLimits = &limits
		reqPayload.PlanLimitsFields = limitFields
	}

	for _, mod := range splitCommaList(*enableModules) {
		reqPayload.Modules = append(reqPayload.Modules, entitlements.ModuleEntitlementPatch{
			Code:              strings.ToUpper(mod),
			ContractedEnabled: true,
		})
	}
	for _, mod := range splitCommaList(*disableModules) {
		reqPayload.Modules = append(reqPayload.Modules, entitlements.ModuleEntitlementPatch{
			Code:              strings.ToUpper(mod),
			ContractedEnabled: false,
		})
	}

	bodyBytes, err := json.Marshal(reqPayload)
	if err != nil {
		writeErrf(stderr, "erro ao serializar payload de entitlements: %v\n", err)
		return 1
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	endpoint := fmt.Sprintf("%s/internal/v1/tenants/%s/entitlements", baseURL, url.PathEscape(tenantID))
	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodPut, endpoint, idemKey, bodyBytes)
	if err != nil {
		writeErrf(stderr, "erro ao atualizar entitlements do tenant: %v\n", err)
		return 1
	}
	if status != http.StatusOK {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}
	return writeJSONResponse(stdout, stderr, respBody)
}

func splitCommaList(raw string) []string {
	if strings.TrimSpace(raw) == "" {
		return nil
	}
	var out []string
	for _, part := range strings.Split(raw, ",") {
		if norm := strings.TrimSpace(part); norm != "" {
			out = append(out, norm)
		}
	}
	return out
}

func parsePlanLimitsFlags(
	visited map[string]bool,
	maxDentists, maxUsers, maxUnits, maxStorage, maxPatients, maxFiles, allowExpansion string,
) (entitlements.PlanLimits, []string, error) {
	var (
		limits entitlements.PlanLimits
		fields []string
		err    error
	)
	if visited["max-active-dentists"] {
		if limits.MaxActiveDentists, err = parseOptionalInt(maxDentists, "max-active-dentists"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "max_active_dentists")
	}
	if visited["max-active-users"] {
		if limits.MaxActiveUsers, err = parseOptionalInt(maxUsers, "max-active-users"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "max_active_users")
	}
	if visited["max-units"] {
		if limits.MaxUnits, err = parseOptionalInt(maxUnits, "max-units"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "max_units")
	}
	if visited["max-storage-bytes"] {
		if limits.MaxStorageBytes, err = parseOptionalInt64(maxStorage, "max-storage-bytes"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "max_storage_bytes")
	}
	if visited["max-patients"] {
		if limits.MaxPatients, err = parseOptionalInt(maxPatients, "max-patients"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "max_patients")
	}
	if visited["max-files"] {
		if limits.MaxFiles, err = parseOptionalInt(maxFiles, "max-files"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "max_files")
	}
	if visited["allow-quota-expansion"] {
		if limits.AllowQuotaExpansion, err = parseOptionalBool(allowExpansion, "allow-quota-expansion"); err != nil {
			return entitlements.PlanLimits{}, nil, err
		}
		fields = append(fields, "allow_quota_expansion")
	}
	slices.Sort(fields)
	return limits, fields, nil
}

func parseOptionalInt(raw, flagName string) (*int, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" || strings.EqualFold(trimmed, "null") {
		return nil, nil
	}
	val, err := strconv.Atoi(trimmed)
	if err != nil {
		return nil, fmt.Errorf("valor inválido para --%s: %q", flagName, raw)
	}
	return &val, nil
}

func parseOptionalInt64(raw, flagName string) (*int64, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" || strings.EqualFold(trimmed, "null") {
		return nil, nil
	}
	val, err := strconv.ParseInt(trimmed, 10, 64)
	if err != nil {
		return nil, fmt.Errorf("valor inválido para --%s: %q", flagName, raw)
	}
	return &val, nil
}

func parseOptionalBool(raw, flagName string) (*bool, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" || strings.EqualFold(trimmed, "null") {
		return nil, nil
	}
	val, err := strconv.ParseBool(trimmed)
	if err != nil {
		return nil, fmt.Errorf("valor inválido para --%s: %q", flagName, raw)
	}
	return &val, nil
}

func runTenantsReconcile(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("tenants reconcile", flag.ContinueOnError)
	fs.SetOutput(stderr)

	reason := fs.String("reason", "", "Justificativa obrigatória para auditoria administrativa")
	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")
	if err := fs.Parse(args); err != nil {
		return 2
	}

	remaining := fs.Args()
	if len(remaining) != 1 || strings.TrimSpace(remaining[0]) == "" {
		writeErrf(stderr, "uso: admin-cli tenants reconcile --reason <MOTIVO> <idempotency-key>\n")
		return 2
	}
	if strings.TrimSpace(*reason) == "" {
		writeErrf(stderr, "erro: a flag --reason é obrigatória para reconciliação\n")
		return 2
	}

	bodyBytes, err := json.Marshal(provisioning.ReconcileProvisioningRequestBody{
		Reason: strings.TrimSpace(*reason),
	})
	if err != nil {
		writeErrf(stderr, "erro ao serializar payload de reconciliação: %v\n", err)
		return 1
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	endpoint := fmt.Sprintf("%s/internal/v1/provisioning-requests/%s/reconcile", baseURL, url.PathEscape(strings.TrimSpace(remaining[0])))
	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodPost, endpoint, "", bodyBytes)
	if err != nil {
		writeErrf(stderr, "erro ao reconciliar provisionamento: %v\n", err)
		return 1
	}
	if status != http.StatusOK {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}
	return writeJSONResponse(stdout, stderr, respBody)
}

func runProvisioningList(
	ctx context.Context,
	args []string,
	lookupEnv func(string) (string, bool),
	httpClient *http.Client,
	stdout, stderr io.Writer,
) int {
	fs := flag.NewFlagSet("provisioning list", flag.ContinueOnError)
	fs.SetOutput(stderr)

	statusFilter := fs.String("status", "", "Filtro opcional de status (PENDING, DB_PROVISIONED, COMPLETED)")
	limit := fs.Int("limit", 20, "Itens por página")
	page := fs.Int("page", 1, "Número da página")
	apiURL := fs.String("api-url", "", "Base URL da API interna (padrão ADMIN_API_BASE_URL)")
	if err := fs.Parse(args); err != nil {
		return 2
	}

	baseURL := resolveBaseURL(*apiURL, lookupEnv)
	endpoint := fmt.Sprintf("%s/internal/v1/provisioning-requests?status=%s&limit=%s&page=%s",
		baseURL,
		url.QueryEscape(strings.TrimSpace(*statusFilter)),
		url.QueryEscape(strconv.Itoa(*limit)),
		url.QueryEscape(strconv.Itoa(*page)),
	)
	status, respBody, err := doInternalRequest(ctx, httpClient, lookupEnv, http.MethodGet, endpoint, "", nil)
	if err != nil {
		writeErrf(stderr, "erro ao listar provisioning_requests: %v\n", err)
		return 1
	}
	if status != http.StatusOK {
		writeErrf(stderr, "API retornou HTTP %d: %s\n", status, strings.TrimSpace(string(respBody)))
		return 1
	}
	return writeJSONResponse(stdout, stderr, respBody)
}

func doInternalRequest(
	ctx context.Context,
	httpClient *http.Client,
	lookupEnv func(string) (string, bool),
	method string,
	endpoint string,
	idempotencyKey string,
	body []byte,
) (statusCode int, respBytes []byte, retErr error) {
	token, err := resolveInternalAuthToken(ctx, lookupEnv, endpoint)
	if err != nil {
		return 0, nil, err
	}

	var reader io.Reader = http.NoBody
	if len(body) > 0 {
		reader = bytes.NewReader(body)
	}

	req, err := http.NewRequestWithContext(ctx, method, endpoint, reader)
	if err != nil {
		return 0, nil, fmt.Errorf("requisição HTTP inválida: %w", err)
	}
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("Accept", "application/json")
	if len(body) > 0 {
		req.Header.Set("Content-Type", "application/json")
	}
	if idempotencyKey != "" {
		req.Header.Set("Idempotency-Key", idempotencyKey)
	}

	resp, err := httpClient.Do(req)
	if err != nil {
		return 0, nil, fmt.Errorf("falha na comunicação HTTP: %w", err)
	}
	defer func() {
		if closeErr := resp.Body.Close(); closeErr != nil {
			retErr = errors.Join(retErr, closeErr)
		}
	}()

	respBytes, err = io.ReadAll(io.LimitReader(resp.Body, 4<<20))
	if err != nil {
		return 0, nil, fmt.Errorf("falha ao ler resposta HTTP: %w", err)
	}
	return resp.StatusCode, respBytes, nil
}

func resolveInternalAuthToken(ctx context.Context, lookupEnv func(string) (string, bool), endpoint string) (string, error) {
	get := func(key string) string {
		if val, ok := lookupEnv(key); ok {
			return strings.TrimSpace(val)
		}
		return ""
	}

	appEnv := strings.ToLower(get("APP_ENV"))
	authMode := strings.ToLower(get("INTERNAL_AUTH_MODE"))
	if authMode == "local-static-token" {
		if appEnv != "" && appEnv != config.EnvLocal {
			return "", errors.New("INTERNAL_AUTH_MODE=local-static-token é proibido fora de APP_ENV=local")
		}
		localToken := get("LOCAL_INTERNAL_TOKEN")
		if localToken == "" {
			return "", errors.New("LOCAL_INTERNAL_TOKEN não configurado")
		}
		return localToken, nil
	}

	audience := get("INTERNAL_OIDC_AUDIENCE")
	if audience == "" {
		if parsed, err := url.Parse(endpoint); err == nil && parsed.Scheme != "" && parsed.Host != "" {
			audience = parsed.Scheme + "://" + parsed.Host
		}
	}
	if audience == "" {
		return "", errors.New("INTERNAL_OIDC_AUDIENCE não configurado para autenticação OIDC")
	}

	ts, err := idtoken.NewTokenSource(ctx, audience)
	if err != nil {
		return "", fmt.Errorf("falha ao criar token source OIDC IAM: %w", err)
	}
	tok, err := ts.Token()
	if err != nil {
		return "", fmt.Errorf("falha ao emitir token OIDC IAM: %w", err)
	}
	if strings.TrimSpace(tok.AccessToken) == "" {
		return "", errors.New("token OIDC IAM vazio")
	}
	return tok.AccessToken, nil
}

func resolveBaseURL(flagVal string, lookupEnv func(string) (string, bool)) string {
	if trimmed := strings.TrimSpace(flagVal); trimmed != "" {
		return strings.TrimRight(trimmed, "/")
	}
	if envVal, ok := lookupEnv("ADMIN_API_BASE_URL"); ok && strings.TrimSpace(envVal) != "" {
		return strings.TrimRight(strings.TrimSpace(envVal), "/")
	}
	return defaultAdminAPIBaseURL
}

func writeJSONResponse(stdout, stderr io.Writer, raw []byte) int {
	var pretty bytes.Buffer
	if err := json.Indent(&pretty, raw, "", "  "); err != nil {
		if _, wErr := fmt.Fprintf(stdout, "%s\n", bytes.TrimSpace(raw)); wErr != nil {
			writeErrf(stderr, "erro ao gravar saída: %v\n", wErr)
			return 1
		}
		return 0
	}
	if _, err := fmt.Fprintf(stdout, "%s\n", pretty.String()); err != nil {
		writeErrf(stderr, "erro ao gravar saída JSON: %v\n", err)
		return 1
	}
	return 0
}

func writeErrf(w io.Writer, format string, args ...any) {
	if _, err := fmt.Fprintf(w, format, args...); err != nil {
		return
	}
}

func main() {
	code := Run(context.Background(), os.Args[1:], RunOptions{
		LookupEnv:  os.LookupEnv,
		HTTPClient: &http.Client{Timeout: 30 * time.Second},
		Stdout:     os.Stdout,
		Stderr:     os.Stderr,
	})
	if code != 0 {
		os.Exit(code)
	}
}
