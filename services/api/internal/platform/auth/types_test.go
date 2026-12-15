package auth

import (
	"strings"
	"testing"
	"time"
)

func TestEffectiveSessionThrottleWindow(t *testing.T) {
	cases := []struct {
		name       string
		timeoutMin int
		baseWindow time.Duration
		want       time.Duration
	}{
		{
			name:       "timeout_curto_5min_reduz_para_75s",
			timeoutMin: 5,
			baseWindow: 180 * time.Second,
			want:       75 * time.Second,
		},
		{
			name:       "timeout_10min_reduz_para_150s",
			timeoutMin: 10,
			baseWindow: 180 * time.Second,
			want:       150 * time.Second,
		},
		{
			name:       "timeout_30min_mantem_base_180s",
			timeoutMin: 30,
			baseWindow: 180 * time.Second,
			want:       180 * time.Second,
		},
		{
			name:       "timeout_zero_mantem_default_180s",
			timeoutMin: 0,
			baseWindow: 0,
			want:       DefaultSessionThrottleWindow,
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := EffectiveSessionThrottleWindow(tc.timeoutMin, tc.baseWindow); got != tc.want {
				t.Fatalf("EffectiveSessionThrottleWindow(%d, %v) = %v, esperava %v", tc.timeoutMin, tc.baseWindow, got, tc.want)
			}
		})
	}
}

func TestLegalDocumentsConfigCurrentDocumentsIncludesContentURL(t *testing.T) {
	cfg := LegalDocumentsConfig{
		TermsVersion: "v1.0",
		TermsSHA256:  strings.Repeat("a", 64),
		DPAVersion:   "v2.1",
		DPASHA256:    strings.Repeat("B", 64),
	}

	docs := cfg.CurrentDocuments()
	if len(docs) != 2 {
		t.Fatalf("esperava 2 documentos legais, obteve %d", len(docs))
	}
	if docs[0].ContentURL != "/public/v1/legal/documents/TERMS_OF_USE/v1.0" {
		t.Fatalf("ContentURL TERMS_OF_USE = %q", docs[0].ContentURL)
	}
	if docs[1].ContentURL != "/public/v1/legal/documents/DPA/v2.1" {
		t.Fatalf("ContentURL DPA = %q", docs[1].ContentURL)
	}
	if docs[1].DocumentSHA256 != strings.Repeat("b", 64) {
		t.Fatalf("esperava sha256 normalizado em minúsculas, obteve %q", docs[1].DocumentSHA256)
	}
}
