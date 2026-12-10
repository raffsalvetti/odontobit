package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
	localstorage "github.com/raffsalvetti/odontobit/services/api/internal/platform/storage/local"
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

	pool, err := db.NewAppPool(ctx, cfg.DatabaseURLApp)
	if err != nil {
		return err
	}
	defer pool.Close()

	var devStorageHandler http.Handler
	if cfg.AppEnv == config.EnvLocal && cfg.StorageDriver == "local" {
		storageClient, sErr := localstorage.NewClient(cfg.LocalStorageDir, cfg.LocalStorageBaseURL, cfg.LocalStorageSigningKey)
		if sErr != nil {
			return sErr
		}
		devStorageHandler = storageClient.Handler()
	}

	locRegistry := localization.NewRegistry()
	locRegistry.Register(br.NewPack())

	rateLimiter := ratelimit.NewMemoryLimiter(nil)

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		AppEnv:               cfg.AppEnv,
		Logger:               logger,
		Pinger:               pool,
		CORSAllowedOrigins:   cfg.CORSAllowedOrigins,
		DevStorageHandler:    devStorageHandler,
		LocalizationRegistry: locRegistry,
		RateLimiter:          rateLimiter,
	})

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
