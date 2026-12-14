package config

import (
	"errors"
	"fmt"
	"strconv"
	"strings"
)

const (
	EnvLocal      = "local"
	EnvStaging    = "staging"
	EnvProduction = "production"

	DefaultLegalTermsVersion   = "v1.0"
	DefaultLegalTermsSHA256    = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
	DefaultLegalDPAVersion     = "v1.0"
	DefaultLegalDPASHA256      = "8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92"
	DefaultDBAppMaxConns       = int32(15)
	DefaultDBProvMaxConns      = int32(4)
	DefaultLocalManagerBaseURL = "http://localhost:3000"
)

var (
	ErrUnsafeLocalCfg = errors.New("config: adaptador de desenvolvimento local proibido fora de APP_ENV=local")
	ErrInvalidConfig  = errors.New("config: configuração inválida")
)

// Config centraliza todas as configurações de startup do services/api.
type Config struct {
	AppEnv                         string
	Port                           string
	LogLevel                       string
	DatabaseURLApp                 string
	DatabaseURLMigrator            string
	DatabaseURLProvisioner         string
	DBAppMaxConns                  int32
	DBProvisionerMaxConns          int32
	AppManagerBaseURL              string
	FirebaseProjectID              string
	FirebaseAuthEmulatorHost       string
	StorageDriver                  string
	LocalStorageDir                string
	LocalStorageBaseURL            string
	LocalStorageSigningKey         string
	TasksDriver                    string
	MailerDriver                   string
	SMTPHost                       string
	SMTPPort                       int
	SMTPFrom                       string
	InternalAuthMode               string
	LocalInternalToken             string
	InternalOIDCAudience           string
	InternalAllowedServiceAccounts []string
	CORSAllowedOrigins             []string
	LegalTermsVersion              string
	LegalTermsSHA256               string
	LegalDPAVersion                string
	LegalDPASHA256                 string
}

// LoadFromEnv carrega a configuração a partir de uma função de leitura de variáveis de ambiente
// (ex.: os.LookupEnv) e aplica as travas fail-fast de startup.
func LoadFromEnv(lookup func(string) (string, bool)) (Config, error) {
	get := func(key, fallback string) string {
		if val, ok := lookup(key); ok {
			return strings.TrimSpace(val)
		}
		return fallback
	}

	smtpPort := 0
	if rawPort := get("SMTP_PORT", ""); rawPort != "" {
		parsed, err := strconv.Atoi(rawPort)
		if err != nil || parsed < 0 || parsed > 65535 {
			return Config{}, fmt.Errorf("%w: SMTP_PORT inválido (%q)", ErrInvalidConfig, rawPort)
		}
		smtpPort = parsed
	}

	var origins []string
	if rawOrigins := get("CORS_ALLOWED_ORIGINS", ""); rawOrigins != "" {
		for _, part := range strings.Split(rawOrigins, ",") {
			if trimmed := strings.TrimSpace(part); trimmed != "" {
				origins = append(origins, trimmed)
			}
		}
	}

	var allowedSAs []string
	if rawSAs := get("INTERNAL_ALLOWED_SERVICE_ACCOUNTS", ""); rawSAs != "" {
		for _, part := range strings.Split(rawSAs, ",") {
			if trimmed := strings.TrimSpace(part); trimmed != "" {
				allowedSAs = append(allowedSAs, trimmed)
			}
		}
	}

	dbAppMaxConns, err := parseOptionalPositiveInt32(lookup, "DB_APP_MAX_CONNS", DefaultDBAppMaxConns)
	if err != nil {
		return Config{}, err
	}
	dbProvMaxConns, err := parseOptionalPositiveInt32(lookup, "DB_PROVISIONER_MAX_CONNS", DefaultDBProvMaxConns)
	if err != nil {
		return Config{}, err
	}

	appEnv := strings.ToLower(get("APP_ENV", EnvLocal))
	managerBaseURL := strings.TrimRight(get("APP_MANAGER_BASE_URL", ""), "/")
	if managerBaseURL == "" && appEnv == EnvLocal {
		managerBaseURL = DefaultLocalManagerBaseURL
	}

	cfg := Config{
		AppEnv:                         appEnv,
		Port:                           get("PORT", "8080"),
		LogLevel:                       strings.ToLower(get("LOG_LEVEL", "info")),
		DatabaseURLApp:                 get("DATABASE_URL_APP", ""),
		DatabaseURLMigrator:            get("DATABASE_URL_MIGRATOR", ""),
		DatabaseURLProvisioner:         get("DATABASE_URL_PROVISIONER", ""),
		DBAppMaxConns:                  dbAppMaxConns,
		DBProvisionerMaxConns:          dbProvMaxConns,
		AppManagerBaseURL:              managerBaseURL,
		FirebaseProjectID:              get("FIREBASE_PROJECT_ID", ""),
		FirebaseAuthEmulatorHost:       get("FIREBASE_AUTH_EMULATOR_HOST", ""),
		StorageDriver:                  strings.ToLower(get("STORAGE_DRIVER", "")),
		LocalStorageDir:                get("LOCAL_STORAGE_DIR", "./.local-data/storage"),
		LocalStorageBaseURL:            get("LOCAL_STORAGE_BASE_URL", "http://localhost:8080"),
		LocalStorageSigningKey:         get("LOCAL_STORAGE_SIGNING_SECRET", ""),
		TasksDriver:                    strings.ToLower(get("TASKS_DRIVER", "")),
		MailerDriver:                   strings.ToLower(get("MAILER_DRIVER", "")),
		SMTPHost:                       get("SMTP_HOST", ""),
		SMTPPort:                       smtpPort,
		SMTPFrom:                       get("SMTP_FROM", ""),
		InternalAuthMode:               strings.ToLower(get("INTERNAL_AUTH_MODE", "")),
		LocalInternalToken:             get("LOCAL_INTERNAL_TOKEN", ""),
		InternalOIDCAudience:           get("INTERNAL_OIDC_AUDIENCE", ""),
		InternalAllowedServiceAccounts: allowedSAs,
		CORSAllowedOrigins:             origins,
		LegalTermsVersion:              getOrDefault(lookup, "LEGAL_TERMS_VERSION", DefaultLegalTermsVersion),
		LegalTermsSHA256:               strings.ToLower(getOrDefault(lookup, "LEGAL_TERMS_SHA256", DefaultLegalTermsSHA256)),
		LegalDPAVersion:                getOrDefault(lookup, "LEGAL_DPA_VERSION", DefaultLegalDPAVersion),
		LegalDPASHA256:                 strings.ToLower(getOrDefault(lookup, "LEGAL_DPA_SHA256", DefaultLegalDPASHA256)),
	}

	if err := cfg.Validate(); err != nil {
		return Config{}, err
	}

	return cfg, nil
}

// Validate verifica invariantes obrigatórias e impede adaptadores locais fora de APP_ENV=local.
func (c Config) Validate() error {
	switch c.AppEnv {
	case EnvLocal, EnvStaging, EnvProduction:
	default:
		return fmt.Errorf("%w: APP_ENV inválido (%q)", ErrInvalidConfig, c.AppEnv)
	}

	if c.AppEnv != EnvLocal {
		if c.StorageDriver == "local" {
			return fmt.Errorf("%w: STORAGE_DRIVER=local em APP_ENV=%s", ErrUnsafeLocalCfg, c.AppEnv)
		}
		if c.TasksDriver == "inline" {
			return fmt.Errorf("%w: TASKS_DRIVER=inline em APP_ENV=%s", ErrUnsafeLocalCfg, c.AppEnv)
		}
		if c.InternalAuthMode == "local-static-token" {
			return fmt.Errorf("%w: INTERNAL_AUTH_MODE=local-static-token em APP_ENV=%s", ErrUnsafeLocalCfg, c.AppEnv)
		}
		if c.FirebaseAuthEmulatorHost != "" {
			return fmt.Errorf("%w: FIREBASE_AUTH_EMULATOR_HOST definido em APP_ENV=%s", ErrUnsafeLocalCfg, c.AppEnv)
		}
	}

	if c.DatabaseURLApp == "" {
		return fmt.Errorf("%w: DATABASE_URL_APP é obrigatório", ErrInvalidConfig)
	}

	if c.DatabaseURLProvisioner == "" {
		return fmt.Errorf("%w: DATABASE_URL_PROVISIONER é obrigatório", ErrInvalidConfig)
	}

	if c.Port == "" {
		return fmt.Errorf("%w: PORT é obrigatório", ErrInvalidConfig)
	}

	if c.AppEnv != EnvLocal && c.InternalOIDCAudience == "" {
		return fmt.Errorf("%w: INTERNAL_OIDC_AUDIENCE é obrigatório fora de APP_ENV=local", ErrInvalidConfig)
	}

	if strings.TrimSpace(c.LegalTermsVersion) == "" {
		return fmt.Errorf("%w: LEGAL_TERMS_VERSION é obrigatório", ErrInvalidConfig)
	}
	if !isValidSHA256Hex(c.LegalTermsSHA256) {
		return fmt.Errorf("%w: LEGAL_TERMS_SHA256 deve ser um hash SHA-256 hexadecimal de 64 caracteres", ErrInvalidConfig)
	}
	if strings.TrimSpace(c.LegalDPAVersion) == "" {
		return fmt.Errorf("%w: LEGAL_DPA_VERSION é obrigatório", ErrInvalidConfig)
	}
	if !isValidSHA256Hex(c.LegalDPASHA256) {
		return fmt.Errorf("%w: LEGAL_DPA_SHA256 deve ser um hash SHA-256 hexadecimal de 64 caracteres", ErrInvalidConfig)
	}

	return nil
}

func getOrDefault(lookup func(string) (string, bool), key, fallback string) string {
	if val, ok := lookup(key); ok {
		if trimmed := strings.TrimSpace(val); trimmed != "" {
			return trimmed
		}
	}
	return fallback
}

func isValidSHA256Hex(raw string) bool {
	if len(raw) != 64 {
		return false
	}
	for i := 0; i < len(raw); i++ {
		ch := raw[i]
		isDigit := ch >= '0' && ch <= '9'
		isLowerHex := ch >= 'a' && ch <= 'f'
		isUpperHex := ch >= 'A' && ch <= 'F'
		if !isDigit && !isLowerHex && !isUpperHex {
			return false
		}
	}
	return true
}

func parseOptionalPositiveInt32(lookup func(string) (string, bool), key string, fallback int32) (int32, error) {
	raw, ok := lookup(key)
	if !ok || strings.TrimSpace(raw) == "" {
		return fallback, nil
	}
	parsed, err := strconv.ParseInt(strings.TrimSpace(raw), 10, 32)
	if err != nil || parsed <= 0 {
		return 0, fmt.Errorf("%w: %s inválido (%q)", ErrInvalidConfig, key, raw)
	}
	return int32(parsed), nil
}
