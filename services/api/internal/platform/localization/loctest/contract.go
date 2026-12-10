package loctest

import (
	"errors"
	"slices"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// DocSample representa um caso de teste de documento pessoal ou fiscal para a suíte de contrato.
type DocSample struct {
	EntityType string
	DocType    string
	Raw        string
	Normalized string
	Formatted  string
	ReasonCode localization.ReasonCode
}

// LicenseSample representa um caso de teste de licença de conselho para a suíte de contrato.
type LicenseSample struct {
	Input      localization.ProfessionalLicense
	Formatted  string
	ReasonCode localization.ReasonCode
}

// AddressSample representa um caso de teste de endereço postal para a suíte de contrato.
type AddressSample struct {
	Input              localization.Address
	ExpectedPostalCode string
	ReasonCode         localization.ReasonCode
}

// ClinicMetadataSample representa um caso de teste de metadados de clínica para a suíte de contrato.
type ClinicMetadataSample struct {
	Input      map[string]any
	Expected   map[string]any
	ReasonCode localization.ReasonCode
}

// ContractFixtures fornece amostras válidas e inválidas específicas do país para RunCountryPackContractTests.
type ContractFixtures struct {
	ValidPersonDocs       []DocSample
	InvalidPersonDocs     []DocSample
	ValidClinicTaxIDs     []DocSample
	InvalidClinicTaxIDs   []DocSample
	ValidLicenses         []LicenseSample
	InvalidLicenses       []LicenseSample
	ValidAddresses        []AddressSample
	InvalidAddresses      []AddressSample
	ValidClinicMetadata   []ClinicMetadataSample
	InvalidClinicMetadata []ClinicMetadataSample
}

// RunCountryPackContractTests executa a suíte obrigatória de contrato CountryPack (RN-LOC-003, ADR-0008).
func RunCountryPackContractTests(t *testing.T, pack localization.CountryPack, fixtures ContractFixtures) {
	t.Helper()
	if pack == nil {
		t.Fatal("pack não pode ser nil")
	}

	t.Run("identity_and_defaults", func(t *testing.T) {
		if pack.CountryCode() == "" {
			t.Fatal("CountryCode() não pode ser vazio")
		}
		if pack.DefaultLocale() == "" {
			t.Fatal("DefaultLocale() não pode ser vazio")
		}
		locales := pack.SupportedLocales()
		if len(locales) == 0 {
			t.Fatal("SupportedLocales() não pode ser vazio")
		}
		if !slices.Contains(locales, pack.DefaultLocale()) {
			t.Fatalf("DefaultLocale() %q deve estar presente em SupportedLocales() %v", pack.DefaultLocale(), locales)
		}
		if pack.DefaultCurrency() == "" {
			t.Fatal("DefaultCurrency() não pode ser vazio")
		}
		if pack.DefaultTimezone() == "" {
			t.Fatal("DefaultTimezone() não pode ser vazio")
		}
		if len(pack.SupportedPaperSizes()) == 0 {
			t.Fatal("SupportedPaperSizes() não pode ser vazio")
		}
		if pack.ToothNotation() == "" {
			t.Fatal("ToothNotation() não pode ser vazio")
		}
		if len(pack.SupportedPaymentMethods()) == 0 {
			t.Fatal("SupportedPaymentMethods() não pode ser vazio")
		}

		policy := pack.CompliancePolicy()
		if policy.RetentionYears <= 0 {
			t.Fatalf("CompliancePolicy().RetentionYears deve ser > 0, obteve %d", policy.RetentionYears)
		}
		if policy.AgeOfMajority <= 0 {
			t.Fatalf("CompliancePolicy().AgeOfMajority deve ser > 0, obteve %d", policy.AgeOfMajority)
		}
		if policy.PrivacyFramework == "" {
			t.Fatal("CompliancePolicy().PrivacyFramework não pode ser vazio")
		}
	})

	t.Run("person_documents", func(t *testing.T) {
		if len(fixtures.ValidPersonDocs) == 0 {
			t.Fatal("fixtures.ValidPersonDocs deve conter ao menos um exemplo válido")
		}
		for _, sample := range fixtures.ValidPersonDocs {
			got, err := pack.ValidatePersonDocument(sample.DocType, sample.Raw)
			if err != nil {
				t.Fatalf("ValidatePersonDocument(%q, %q) retornou erro inesperado: %v", sample.DocType, sample.Raw, err)
			}
			if got.Normalized == "" {
				t.Fatalf("ValidatePersonDocument(%q, %q) retornou Normalized vazio", sample.DocType, sample.Raw)
			}
			if sample.Normalized != "" && got.Normalized != sample.Normalized {
				t.Fatalf("ValidatePersonDocument(%q, %q): Normalized=%q, esperava %q", sample.DocType, sample.Raw, got.Normalized, sample.Normalized)
			}
			if sample.Formatted != "" && got.Formatted != sample.Formatted {
				t.Fatalf("ValidatePersonDocument(%q, %q): Formatted=%q, esperava %q", sample.DocType, sample.Raw, got.Formatted, sample.Formatted)
			}
			reformatted := pack.FormatDocument(got.Type, got.Normalized)
			if reformatted == "" {
				t.Fatalf("FormatDocument(%q, %q) retornou string vazia", got.Type, got.Normalized)
			}
			if got.Formatted != "" && reformatted != got.Formatted {
				t.Fatalf("FormatDocument(%q, %q)=%q divergiu de ValidatePersonDocument.Formatted=%q", got.Type, got.Normalized, reformatted, got.Formatted)
			}
		}

		for _, sample := range fixtures.InvalidPersonDocs {
			_, err := pack.ValidatePersonDocument(sample.DocType, sample.Raw)
			assertValidationError(t, err, sample.ReasonCode, "ValidatePersonDocument")
		}
	})

	t.Run("clinic_tax_ids", func(t *testing.T) {
		if len(fixtures.ValidClinicTaxIDs) == 0 {
			t.Fatal("fixtures.ValidClinicTaxIDs deve conter ao menos um exemplo válido")
		}
		for _, sample := range fixtures.ValidClinicTaxIDs {
			got, err := pack.ValidateClinicTaxID(sample.EntityType, sample.DocType, sample.Raw)
			if err != nil {
				t.Fatalf("ValidateClinicTaxID(%q, %q, %q) retornou erro inesperado: %v", sample.EntityType, sample.DocType, sample.Raw, err)
			}
			if got.Normalized == "" {
				t.Fatalf("ValidateClinicTaxID(%q, %q, %q) retornou Normalized vazio", sample.EntityType, sample.DocType, sample.Raw)
			}
			if sample.Normalized != "" && got.Normalized != sample.Normalized {
				t.Fatalf("ValidateClinicTaxID(%q, %q, %q): Normalized=%q, esperava %q", sample.EntityType, sample.DocType, sample.Raw, got.Normalized, sample.Normalized)
			}
			if sample.Formatted != "" && got.Formatted != sample.Formatted {
				t.Fatalf("ValidateClinicTaxID(%q, %q, %q): Formatted=%q, esperava %q", sample.EntityType, sample.DocType, sample.Raw, got.Formatted, sample.Formatted)
			}
			if reformatted := pack.FormatDocument(got.Type, got.Normalized); got.Formatted != "" && reformatted != got.Formatted {
				t.Fatalf("FormatDocument(%q, %q)=%q divergiu de ValidateClinicTaxID.Formatted=%q", got.Type, got.Normalized, reformatted, got.Formatted)
			}
		}

		for _, sample := range fixtures.InvalidClinicTaxIDs {
			_, err := pack.ValidateClinicTaxID(sample.EntityType, sample.DocType, sample.Raw)
			assertValidationError(t, err, sample.ReasonCode, "ValidateClinicTaxID")
		}
	})

	t.Run("professional_licenses", func(t *testing.T) {
		if len(fixtures.ValidLicenses) == 0 {
			t.Fatal("fixtures.ValidLicenses deve conter ao menos um exemplo válido")
		}
		for _, sample := range fixtures.ValidLicenses {
			got, err := pack.ValidateProfessionalLicense(sample.Input)
			if err != nil {
				t.Fatalf("ValidateProfessionalLicense(%+v) retornou erro inesperado: %v", sample.Input, err)
			}
			if got.Formatted == "" {
				t.Fatalf("ValidateProfessionalLicense(%+v) retornou Formatted vazio", sample.Input)
			}
			if sample.Formatted != "" && got.Formatted != sample.Formatted {
				t.Fatalf("ValidateProfessionalLicense(%+v): Formatted=%q, esperava %q", sample.Input, got.Formatted, sample.Formatted)
			}
		}

		for _, sample := range fixtures.InvalidLicenses {
			_, err := pack.ValidateProfessionalLicense(sample.Input)
			assertValidationError(t, err, sample.ReasonCode, "ValidateProfessionalLicense")
		}
	})

	t.Run("addresses", func(t *testing.T) {
		if len(fixtures.ValidAddresses) == 0 {
			t.Fatal("fixtures.ValidAddresses deve conter ao menos um exemplo válido")
		}
		for _, sample := range fixtures.ValidAddresses {
			got, err := pack.ValidateAddress(sample.Input)
			if err != nil {
				t.Fatalf("ValidateAddress(%+v) retornou erro inesperado: %v", sample.Input, err)
			}
			if sample.ExpectedPostalCode != "" && got.PostalCode != sample.ExpectedPostalCode {
				t.Fatalf("ValidateAddress(%+v): PostalCode=%q, esperava %q", sample.Input, got.PostalCode, sample.ExpectedPostalCode)
			}
		}

		for _, sample := range fixtures.InvalidAddresses {
			_, err := pack.ValidateAddress(sample.Input)
			assertValidationError(t, err, sample.ReasonCode, "ValidateAddress")
		}
	})

	t.Run("clinic_metadata", func(t *testing.T) {
		for _, sample := range fixtures.ValidClinicMetadata {
			got, err := pack.ValidateClinicMetadata(sample.Input)
			if err != nil {
				t.Fatalf("ValidateClinicMetadata(%v) retornou erro inesperado: %v", sample.Input, err)
			}
			for k, wantVal := range sample.Expected {
				if got[k] != wantVal {
					t.Fatalf("ValidateClinicMetadata[%q]=%v, esperava %v", k, got[k], wantVal)
				}
			}
		}

		for _, sample := range fixtures.InvalidClinicMetadata {
			_, err := pack.ValidateClinicMetadata(sample.Input)
			assertValidationError(t, err, sample.ReasonCode, "ValidateClinicMetadata")
		}
	})

	t.Run("client_metadata_and_capabilities", func(t *testing.T) {
		for _, loc := range pack.SupportedLocales() {
			meta := pack.ClientMetadata(loc)
			assertClientMetadataConsistent(t, pack, meta, loc)
		}

		fallbackMeta := pack.ClientMetadata("xx-ZZ")
		assertClientMetadataConsistent(t, pack, fallbackMeta, pack.DefaultLocale())
	})
}

func assertValidationError(t *testing.T, err error, expectedReason localization.ReasonCode, op string) {
	t.Helper()
	if err == nil {
		t.Fatalf("%s deveria falhar com *localization.ValidationError, mas retornou nil", op)
	}
	var valErr *localization.ValidationError
	if !errors.As(err, &valErr) {
		t.Fatalf("%s deveria retornar *localization.ValidationError, obteve %T (%v)", op, err, err)
	}
	if valErr.Field == "" {
		t.Fatalf("%s retornou ValidationError sem Field preenchido: %+v", op, valErr)
	}
	if valErr.ReasonCode == "" {
		t.Fatalf("%s retornou ValidationError sem ReasonCode preenchido: %+v", op, valErr)
	}
	if expectedReason != "" && valErr.ReasonCode != expectedReason {
		t.Fatalf("%s: esperava ReasonCode=%q, obteve %q (field=%q)", op, expectedReason, valErr.ReasonCode, valErr.Field)
	}
}

func assertClientMetadataConsistent(t *testing.T, pack localization.CountryPack, meta localization.ClientLocalizationMetadata, expectedLocale string) {
	t.Helper()
	if meta.CountryCode != pack.CountryCode() {
		t.Fatalf("ClientMetadata.CountryCode=%q, esperava %q", meta.CountryCode, pack.CountryCode())
	}
	if meta.ModuleCode != pack.ModuleCode() {
		t.Fatalf("ClientMetadata.ModuleCode=%q, esperava %q", meta.ModuleCode, pack.ModuleCode())
	}
	if meta.Locale != expectedLocale {
		t.Fatalf("ClientMetadata.Locale=%q, esperava %q", meta.Locale, expectedLocale)
	}
	if meta.CurrencyCode != pack.DefaultCurrency() {
		t.Fatalf("ClientMetadata.CurrencyCode=%q, esperava %q", meta.CurrencyCode, pack.DefaultCurrency())
	}
	if meta.DefaultTimezone != pack.DefaultTimezone() {
		t.Fatalf("ClientMetadata.DefaultTimezone=%q, esperava %q", meta.DefaultTimezone, pack.DefaultTimezone())
	}
	if len(meta.SupportedLocales) == 0 {
		t.Fatal("ClientMetadata.SupportedLocales não pode ser vazio")
	}
	if len(meta.PaperSizes) == 0 {
		t.Fatal("ClientMetadata.PaperSizes não pode ser vazio")
	}
	if meta.ToothNotation != pack.ToothNotation() {
		t.Fatalf("ClientMetadata.ToothNotation=%q, esperava %q", meta.ToothNotation, pack.ToothNotation())
	}
	if len(meta.PersonDocumentTypes) == 0 {
		t.Fatal("ClientMetadata.PersonDocumentTypes não pode ser vazio")
	}
	if len(meta.ClinicTaxIDTypes) == 0 {
		t.Fatal("ClientMetadata.ClinicTaxIDTypes não pode ser vazio")
	}
	if len(meta.PaymentMethods) == 0 {
		t.Fatal("ClientMetadata.PaymentMethods não pode ser vazio")
	}
	if meta.Compliance != pack.CompliancePolicy() {
		t.Fatalf("ClientMetadata.Compliance=%+v divergiu de CompliancePolicy()=%+v", meta.Compliance, pack.CompliancePolicy())
	}
	if meta.Capabilities.ReferenceCatalogSystems == nil {
		t.Fatal("ClientMetadata.Capabilities.ReferenceCatalogSystems deve ser slice não-nil")
	}
	if meta.Capabilities.TaxExports == nil {
		t.Fatal("ClientMetadata.Capabilities.TaxExports deve ser slice não-nil")
	}

	derived := localization.DeriveCapabilities(pack, meta.Capabilities.ReferenceCatalogSystems)
	if meta.Capabilities.PostalLookup != derived.PostalLookup {
		t.Fatalf("ClientMetadata.Capabilities.PostalLookup=%v divergiu de DeriveCapabilities=%v", meta.Capabilities.PostalLookup, derived.PostalLookup)
	}
	if meta.AddressSchema.SupportsPostalLookup != derived.PostalLookup {
		t.Fatalf("ClientMetadata.AddressSchema.SupportsPostalLookup=%v divergiu de DeriveCapabilities.PostalLookup=%v", meta.AddressSchema.SupportsPostalLookup, derived.PostalLookup)
	}
	if meta.Capabilities.ControlledPrescription != derived.ControlledPrescription {
		t.Fatalf("ClientMetadata.Capabilities.ControlledPrescription=%v divergiu de DeriveCapabilities=%v", meta.Capabilities.ControlledPrescription, derived.ControlledPrescription)
	}
	if !slices.Equal(meta.Capabilities.TaxExports, derived.TaxExports) {
		t.Fatalf("ClientMetadata.Capabilities.TaxExports=%v divergiu de DeriveCapabilities=%v", meta.Capabilities.TaxExports, derived.TaxExports)
	}
}
