package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"syscall"
	"time"
	_ "time/tzdata"

	coreauth "github.com/raffsalvetti/odontobit/services/api/internal/modules/core/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicloc"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicprofile"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
	smtpmailer "github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer/smtp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/storage"
	localstorage "github.com/raffsalvetti/odontobit/services/api/internal/platform/storage/local"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks/inline"
)

func main() {
	logger := logging.NewLogger(os.Stdout, slog.LevelInfo)
	if err := run(logger); err != nil {
		logger.Error("encerramento com erro fatal", slog.String("error", err.Error()))
		os.Exit(1)
	}
}

func run(logger *slog.Logger) error {
	cfg, err := config.LoadFromEnv(os.LookupEnv)
	if err != nil {
		return err
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	pool, err := db.NewAppPool(ctx, cfg.DatabaseURLApp, db.PoolConfig{MaxConns: cfg.DBAppMaxConns})
	if err != nil {
		return err
	}
	defer pool.Close()

	provisionerPool, err := db.NewProvisionerPool(ctx, cfg.DatabaseURLProvisioner, db.PoolConfig{MaxConns: cfg.DBProvisionerMaxConns})
	if err != nil {
		return err
	}
	defer provisionerPool.Close()

	var (
		storageClient     storage.Client
		devStorageHandler http.Handler
	)
	if cfg.AppEnv == config.EnvLocal && cfg.StorageDriver == "local" {
		localClient, sErr := localstorage.NewClient(cfg.LocalStorageDir, cfg.LocalStorageBaseURL, cfg.LocalStorageSigningKey)
		if sErr != nil {
			return sErr
		}
		storageClient = localClient
		devStorageHandler = localClient.Handler()
	}

	locRegistry := localization.NewRegistry()
	locRegistry.Register(br.NewPack())

	pgLimiter := ratelimit.NewPostgresLimiter(pool, nil)
	rateLimiter := ratelimit.NewLayeredLimiter(
		ratelimit.NewMemoryLimiter(nil),
		pgLimiter,
	)
	go startEphemeralPruner(ctx, pgLimiter, logger)

	idpClient, err := idp.NewFirebaseAdminClient(ctx, cfg.FirebaseProjectID)
	if err != nil {
		return err
	}

	var mailClient mailer.Mailer
	if cfg.MailerDriver == "smtp" {
		if cfg.SMTPHost == "" || cfg.SMTPPort <= 0 || cfg.SMTPFrom == "" {
			return errors.New("cmd/api: MAILER_DRIVER=smtp exige SMTP_HOST, SMTP_PORT e SMTP_FROM")
		}
		addr := net.JoinHostPort(cfg.SMTPHost, strconv.Itoa(cfg.SMTPPort))
		mailClient = smtpmailer.New(addr, cfg.SMTPFrom)
	}

	var (
		taskEnqueuer   tasks.Enqueuer
		inlineEnqueuer *inline.Enqueuer
	)
	if cfg.AppEnv == config.EnvLocal && cfg.TasksDriver == "inline" {
		inlineEnqueuer = inline.New(3, 250*time.Millisecond)
		taskEnqueuer = inlineEnqueuer
	}

	provService := provisioning.NewService(provisioning.ServiceDeps{
		ProvisionerPool:      provisionerPool,
		LocalizationRegistry: locRegistry,
		IDPClient:            idpClient,
		TaskEnqueuer:         taskEnqueuer,
		Mailer:               mailClient,
		ManagerBaseURL:       cfg.AppManagerBaseURL,
		Logger:               logger,
	})
	if inlineEnqueuer != nil {
		inlineEnqueuer.Register(provisioning.TaskNameSendEmail, provService.HandleSendEmailTask)
	}

	internalVerifier, err := buildInternalTokenVerifier(cfg)
	if err != nil {
		return err
	}

	legalDocs := platformauth.LegalDocumentsConfig{
		TermsVersion: cfg.LegalTermsVersion,
		TermsSHA256:  cfg.LegalTermsSHA256,
		DPAVersion:   cfg.LegalDPAVersion,
		DPASHA256:    cfg.LegalDPASHA256,
	}

	authService := coreauth.NewService(coreauth.ServiceDeps{
		AppPool:              pool,
		ProvisionerPool:      provisionerPool,
		IDPClient:            idpClient,
		LocalizationRegistry: locRegistry,
		LegalDocuments:       legalDocs,
		Logger:               logger,
	})
	accessStore := coreauth.NewPostgresAccessContextStore(pool, nil)
	entitlementsService := entitlements.NewService(entitlements.ServiceDeps{
		AppPool:              pool,
		ProvisionerPool:      provisionerPool,
		LocalizationRegistry: locRegistry,
		Logger:               logger,
	})
	clinicLocService := clinicloc.NewService(clinicloc.ServiceDeps{
		AppPool:              pool,
		LocalizationRegistry: locRegistry,
		Logger:               logger,
	})
	clinicProfileService := clinicprofile.NewService(clinicprofile.ServiceDeps{
		AppPool:              pool,
		LocalizationRegistry: locRegistry,
		StorageClient:        storageClient,
		Logger:               logger,
	})

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		AppEnv:                    cfg.AppEnv,
		Logger:                    logger,
		Pinger:                    pool,
		CORSAllowedOrigins:        cfg.CORSAllowedOrigins,
		DevStorageHandler:         devStorageHandler,
		LocalizationRegistry:      locRegistry,
		RateLimiter:               rateLimiter,
		IDPVerifier:               idpClient,
		AccessContextStore:        accessStore,
		AuthService:               authService,
		UserPreferencesService:    authService,
		LegalService:              authService,
		InternalAuthAudit:         authService,
		ClinicLocalizationService: clinicLocService,
		ClinicProfileService:      clinicProfileService,
		ModulesService:            entitlementsService,
		AdminEntitlementsService:  entitlementsService,
		InternalTokenVerifier:     internalVerifier,
		LegalDocuments:            legalDocs,
	})

	provisioning.RegisterInternalRoutes(
		srv.API,
		platformhttp.InternalAuthMiddleware(srv.API, internalVerifier, logger),
		provService,
	)

	httpServer := &http.Server{
		Addr:              ":" + cfg.Port,
		Handler:           srv.Router,
		ReadHeaderTimeout: 10 * time.Second,
	}

	go func() {
		<-ctx.Done()
		shutdownCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 10*time.Second)
		defer cancel()
		if sErr := httpServer.Shutdown(shutdownCtx); sErr != nil {
			logger.Error("falha no shutdown gracioso do servidor HTTP", slog.String("error", sErr.Error()))
		}
	}()

	logger.Info("servidor HTTP iniciado", slog.String("port", cfg.Port), slog.String("env", cfg.AppEnv))
	if err := httpServer.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		return err
	}
	return nil
}

func buildInternalTokenVerifier(cfg config.Config) (platformhttp.InternalTokenVerifier, error) {
	if cfg.AppEnv == config.EnvLocal && cfg.InternalAuthMode == "local-static-token" {
		if cfg.LocalInternalToken == "" {
			return nil, fmt.Errorf("%w: LOCAL_INTERNAL_TOKEN é obrigatório em INTERNAL_AUTH_MODE=local-static-token", config.ErrInvalidConfig)
		}
		return platformhttp.NewLocalStaticTokenVerifier(cfg.LocalInternalToken), nil
	}
	return platformhttp.NewOIDCTokenVerifier(cfg.InternalOIDCAudience, cfg.InternalAllowedServiceAccounts, nil), nil
}

func startEphemeralPruner(ctx context.Context, pgLimiter *ratelimit.PostgresLimiter, logger *slog.Logger) {
	if pgLimiter == nil {
		return
	}
	ticker := time.NewTicker(15 * time.Minute)
	defer ticker.Stop()

	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			pruneCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
			if _, err := pgLimiter.PruneExpired(pruneCtx); err != nil {
				logger.Warn("falha ao podar rate_limit_buckets expirados", slog.String("error", err.Error()))
			}
			cancel()
		}
	}
}
