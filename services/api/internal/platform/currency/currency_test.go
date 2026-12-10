package currency_test

import (
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/currency"
)

func TestCurrencyMinorUnits(t *testing.T) {
	t.Run("CA-09_lookup_ISO_4217_resolve_casas_decimais", func(t *testing.T) {
		tests := []struct {
			code          string
			expectedOK    bool
			expectedUnits int
		}{
			{code: "BRL", expectedOK: true, expectedUnits: 2},
			{code: "USD", expectedOK: true, expectedUnits: 2},
			{code: "CAD", expectedOK: true, expectedUnits: 2},
			{code: "BOB", expectedOK: true, expectedUnits: 2},
			{code: "CLP", expectedOK: true, expectedUnits: 0},
			{code: "PYG", expectedOK: true, expectedUnits: 0},
			{code: "JPY", expectedOK: true, expectedUnits: 0},
			{code: "ZZZ", expectedOK: false, expectedUnits: 0},
		}

		for _, tc := range tests {
			t.Run(tc.code, func(t *testing.T) {
				gotUnits, gotOK := currency.MinorUnits(tc.code)
				if gotOK != tc.expectedOK {
					t.Fatalf("currency.MinorUnits(%q): esperava ok=%v, obteve ok=%v (units=%d)", tc.code, tc.expectedOK, gotOK, gotUnits)
				}
				if gotUnits != tc.expectedUnits {
					t.Fatalf("currency.MinorUnits(%q): esperava units=%d, obteve %d", tc.code, tc.expectedUnits, gotUnits)
				}
			})
		}
	})
}
