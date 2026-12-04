package logging

import (
	"io"
	"log/slog"
	"regexp"
	"strings"
)

const redactedPlaceholder = "[REDACTED]"

var (
	uriCredentialsRe = regexp.MustCompile(`([a-zA-Z][a-zA-Z0-9+.-]*://[^/\s:@]+:)([^@\s]+)(@)`)
	bearerTokenRe    = regexp.MustCompile(`(?i)(bearer\s+)([a-zA-Z0-9._~+/=-]+)`)
)

// NewLogger cria um logger slog JSON estruturado com redação automática de segredos e tokens.
func NewLogger(w io.Writer, level slog.Leveler) *slog.Logger {
	if level == nil {
		level = slog.LevelInfo
	}
	handler := slog.NewJSONHandler(w, &slog.HandlerOptions{
		Level:       level,
		ReplaceAttr: redactAttr,
	})
	return slog.New(handler)
}

// SanitizeString remove credenciais em URIs e tokens Bearer de qualquer texto livre.
func SanitizeString(input string) string {
	sanitized := uriCredentialsRe.ReplaceAllString(input, "${1}"+redactedPlaceholder+"${3}")
	sanitized = bearerTokenRe.ReplaceAllString(sanitized, "${1}"+redactedPlaceholder)
	return sanitized
}

func redactAttr(_ []string, attr slog.Attr) slog.Attr {
	key := strings.ToLower(strings.TrimSpace(attr.Key))
	if isSensitiveKey(key) {
		return slog.String(attr.Key, redactedPlaceholder)
	}

	switch attr.Value.Kind() {
	case slog.KindString:
		return slog.String(attr.Key, SanitizeString(attr.Value.String()))
	case slog.KindAny:
		if err, ok := attr.Value.Any().(error); ok && err != nil {
			return slog.String(attr.Key, SanitizeString(err.Error()))
		}
	case slog.KindBool, slog.KindDuration, slog.KindFloat64, slog.KindGroup,
		slog.KindInt64, slog.KindLogValuer, slog.KindTime, slog.KindUint64:
	}

	return attr
}

func isSensitiveKey(key string) bool {
	for _, sensitive := range []string{
		"authorization",
		"password",
		"passwd",
		"secret",
		"token",
		"database_url",
		"dsn",
		"api_key",
		"apikey",
		"cookie",
	} {
		if strings.Contains(key, sensitive) {
			return true
		}
	}
	return false
}
