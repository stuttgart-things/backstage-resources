package main

import (
{%- if values.serviceType == "pitcher" %}
	"context"
{%- endif %}
	"log/slog"
{%- if values.serviceType == "pitcher" %}
	"net/http"
{%- endif %}
	"os"
	"os/signal"
	"runtime"
	"syscall"
{%- if values.serviceType == "pitcher" %}
	"time"
{%- endif %}

	"${{ values.goModule }}/internal/banner"
{%- if values.serviceType == "catcher" %}
	"${{ values.goModule }}/internal/catcher"
{%- endif %}
	"${{ values.goModule }}/internal/config"
{%- if values.serviceType == "pitcher" %}
	"${{ values.goModule }}/internal/handlers"
	"${{ values.goModule }}/internal/middleware"
	"${{ values.goModule }}/internal/pitcher"
{%- endif %}

	homerun "github.com/stuttgart-things/homerun-library/v4"
)

{%- if values.serviceType == "pitcher" %}

const (
	redisHealthTimeout = 5 * time.Second
	shutdownTimeout    = 15 * time.Second
)
{%- endif %}

var (
	version = "dev"
	commit  = "unknown"
	date    = "unknown"
)

func main() {
	banner.Show()
	config.SetupLogging()

	slog.Info("starting ${{ values.fullName }}",
		"version", version,
		"commit", commit,
		"date", date,
		"go", runtime.Version(),
	)
{%- if values.serviceType == "pitcher" %}

	port := homerun.GetEnv("PORT", "8080")
	mode := homerun.GetEnv("PITCHER_MODE", "redis")

	var p pitcher.Pitcher
	switch mode {
	case "file":
		filePath := homerun.GetEnv("PITCHER_FILE", "pitched.log")
		p = &pitcher.FilePitcher{Path: filePath}
		slog.Info("pitcher mode: file", "path", filePath)
	default:
		redisConfig := config.LoadRedisConfig()
		rp := &pitcher.RedisPitcher{Config: redisConfig}
		ctx, cancel := context.WithTimeout(context.Background(), redisHealthTimeout)
		if err := rp.HealthCheck(ctx); err != nil {
			slog.Error("redis health check failed", "error", err)
			cancel()
			os.Exit(1)
		}
		cancel()
		p = rp
		slog.Info("pitcher mode: redis", "addr", redisConfig.Addr, "port", redisConfig.Port, "stream", redisConfig.Stream)
	}

	authMiddleware := middleware.TokenAuthMiddleware
	buildInfo := handlers.BuildInfo{Version: version, Commit: commit, Date: date}

	mux := http.NewServeMux()
	mux.HandleFunc("/health", handlers.NewHealthHandler(buildInfo))
	mux.HandleFunc("/pitch", authMiddleware(handlers.NewPitchHandler(p)))

	srv := &http.Server{
		Addr:    ":" + port,
		Handler: middleware.RequestLogging(mux),
	}

	go func() {
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			slog.Error("server error", "error", err)
			os.Exit(1)
		}
	}()

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	slog.Info("shutting down server")
	ctx, cancel := context.WithTimeout(context.Background(), shutdownTimeout)
	err := srv.Shutdown(ctx)
	cancel()
	if err != nil {
		slog.Error("server forced to shutdown", "error", err)
		os.Exit(1)
	}
	slog.Info("server exited gracefully")
{%- endif %}
{%- if values.serviceType == "catcher" %}

	redisConfig := config.LoadRedisConfig()
	consumerGroup := homerun.GetEnv("CONSUMER_GROUP", "${{ values.consumerGroup }}")
	consumerName := homerun.GetEnv("CONSUMER_NAME", "")

	c, err := catcher.NewRedisCatcher(redisConfig, consumerGroup, consumerName, catcher.Options{}, catcher.LogHandler())
	if err != nil {
		slog.Error("failed to create catcher", "error", err)
		os.Exit(1)
	}

	slog.Info("catcher configured",
		"redis_addr", redisConfig.Addr,
		"redis_port", redisConfig.Port,
		"stream", redisConfig.Stream,
		"consumer_group", consumerGroup,
	)

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	go func() {
		for err := range c.Errors() {
			slog.Error("consumer error", "error", err)
		}
	}()

	go func() {
		<-quit
		slog.Info("shutting down catcher")
		c.Shutdown()
	}()

	slog.Info("catcher running, waiting for messages...")
	c.Run()
	slog.Info("catcher exited gracefully")
{%- endif %}
}
