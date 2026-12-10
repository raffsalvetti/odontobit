package br

import (
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const (
	moduleCodeBR      = "MOD-LOC-BR"
	countryCodeBR     = "BR"
	defaultLocaleBR   = "pt-BR"
	defaultCurrencyBR = "BRL"
	defaultTimezoneBR = "America/Sao_Paulo"
)

// Pack implementa o contrato localization.CountryPack para o módulo MOD-LOC-BR (Brasil).
type Pack struct{}

// NewPack cria uma instância do pacote MOD-LOC-BR para registro explícito em cmd/api.
func NewPack() *Pack {
	return &Pack{}
}

// ModuleCode retorna o código oficial do módulo de localização do Brasil.
func (p *Pack) ModuleCode() string {
	return moduleCodeBR
}

// CountryCode retorna o código ISO 3166-1 alpha-2 do Brasil.
func (p *Pack) CountryCode() string {
	return countryCodeBR
}

// DefaultLocale retorna o locale BCP 47 padrão do Brasil.
func (p *Pack) DefaultLocale() string {
	return defaultLocaleBR
}

// SupportedLocales retorna os locales BCP 47 suportados pelo MOD-LOC-BR.
func (p *Pack) SupportedLocales() []string {
	return []string{defaultLocaleBR}
}

// DefaultCurrency retorna a moeda ISO 4217 padrão do Brasil.
func (p *Pack) DefaultCurrency() string {
	return defaultCurrencyBR
}

// DefaultTimezone retorna o fuso horário IANA padrão do Brasil.
func (p *Pack) DefaultTimezone() string {
	return defaultTimezoneBR
}

// SupportedPaperSizes retorna os formatos de papel suportados no MOD-LOC-BR (ADR-0005, ADR-0008).
func (p *Pack) SupportedPaperSizes() []localization.PaperSize {
	return []localization.PaperSize{
		localization.PaperSizeA4,
		localization.PaperSizeA5,
		localization.PaperSizeLetterhead,
	}
}

// ToothNotation retorna a notação FDI utilizada no Brasil.
func (p *Pack) ToothNotation() localization.ToothNotation {
	return localization.ToothNotationFDI
}

// SupportedPaymentMethods retorna os meios de pagamento locais suportados no Brasil.
func (p *Pack) SupportedPaymentMethods() []localization.PaymentMethodSpec {
	return []localization.PaymentMethodSpec{
		{
			Code:          "CASH",
			LabelKey:      "fin.payment.cash",
			FallbackLabel: "Dinheiro",
		},
		{
			Code:          "PIX",
			LabelKey:      "loc.br.payment.pix",
			FallbackLabel: "PIX",
		},
		{
			Code:          "BOLETO",
			LabelKey:      "loc.br.payment.boleto",
			FallbackLabel: "Boleto",
		},
		{
			Code:          "CREDIT_CARD",
			LabelKey:      "fin.payment.credit_card",
			FallbackLabel: "Cartão de Crédito",
		},
		{
			Code:          "DEBIT_CARD",
			LabelKey:      "fin.payment.debit_card",
			FallbackLabel: "Cartão de Débito",
		},
		{
			Code:          "BANK_TRANSFER",
			LabelKey:      "fin.payment.bank_transfer",
			FallbackLabel: "Transferência Bancária",
		},
	}
}

// CompliancePolicy retorna a política legal e regulatória brasileira (CFO 20 anos, maioridade 18, LGPD).
func (p *Pack) CompliancePolicy() localization.CompliancePolicy {
	return localization.CompliancePolicy{
		RetentionYears:                20,
		AgeOfMajority:                 18,
		PrivacyFramework:              "LGPD",
		RequiresLicenseOnClinicalDocs: true,
	}
}
