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
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"
	"google.golang.org/api/idtoken"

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
	_ context.Context,
	_ []string,
	_ func(string) (string, bool),
	_ *http.Client,
	_, stderr io.Writer,
) int {
	writeErrf(stderr, "erro: subcomando tenants entitlements ainda não implementado\n")
	return 1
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
