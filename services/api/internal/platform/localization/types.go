package localization

// PaperSize identifica os tamanhos de papel suportados pelo renderizador PDF server-side (ADR-0005, ADR-0008).
type PaperSize string

const (
	PaperSizeA4         PaperSize = "A4"
	PaperSizeA5         PaperSize = "A5"
	PaperSizeLetter     PaperSize = "LETTER"
	PaperSizeHalfLetter PaperSize = "HALF_LETTER"
	PaperSizeLetterhead PaperSize = "LETTERHEAD"
)

// ToothNotation identifica a notação de exibição/impressão do odontograma (banco usa sempre FDI).
type ToothNotation string

const (
	ToothNotationFDI       ToothNotation = "FDI"
	ToothNotationUniversal ToothNotation = "UNIVERSAL"
)

const (
	EntityTypeIndividual   = "INDIVIDUAL"
	EntityTypeOrganization = "ORGANIZATION"

	DocTypePassport  = "PASSPORT"
	DocTypeForeignID = "FOREIGN_ID"

	CountryCodeGeneric = "GENERIC"
)

// CountryPack define o contrato núcleo (puro e sem I/O) que o fallback GENERIC e todo
// módulo MOD-LOC-<ISO> devem implementar (ADR-0008).
type CountryPack interface {
	// Identificação e padrões regionais
	ModuleCode() string
	CountryCode() string
	DefaultLocale() string
	SupportedLocales() []string
	DefaultCurrency() string
	DefaultTimezone() string
	SupportedPaperSizes() []PaperSize
	ToothNotation() ToothNotation

	// Validação, normalização e formatação canônica
	ValidatePersonDocument(docType, raw string) (NormalizedDocument, error)
	ValidateClinicTaxID(entityType, docType, raw string) (NormalizedDocument, error)
	ValidateProfessionalLicense(lic ProfessionalLicense) (NormalizedLicense, error)
	ValidateAddress(addr Address) (Address, error)
	ValidateClinicMetadata(meta map[string]any) (normalized map[string]any, err error)
	FormatDocument(docType, normalized string) string

	// Políticas e metadados declarativos localizados para a UI
	SupportedPaymentMethods() []PaymentMethodSpec
	CompliancePolicy() CompliancePolicy
	ClientMetadata(locale string) ClientLocalizationMetadata
}

// NormalizedDocument representa um documento validado, normalizado para persistência e formatado para PDF/UI.
type NormalizedDocument struct {
	Type       string
	Normalized string
	Formatted  string
}

// ProfessionalLicense representa os dados brutos de um registro de conselho para validação.
type ProfessionalLicense struct {
	Authority string
	Region    string
	Number    string
}

// NormalizedLicense representa uma licença de conselho validada e formatada.
type NormalizedLicense struct {
	Authority string
	Region    string
	Number    string
	Formatted string
}

// Address representa um endereço postal em formato global agnóstico de país.
type Address struct {
	Street     string `json:"street,omitempty"`
	Number     string `json:"number,omitempty"`
	Complement string `json:"complement,omitempty"`
	District   string `json:"district,omitempty"`
	City       string `json:"city,omitempty"`
	State      string `json:"state,omitempty"`
	PostalCode string `json:"postal_code,omitempty"`
	Country    string `json:"country,omitempty"`
}

// PaymentMethodSpec descreve um meio de pagamento suportado pelo pacote de localização.
type PaymentMethodSpec struct {
	Code          string `json:"code" doc:"Código canônico do meio de pagamento."`
	LabelKey      string `json:"label_key" doc:"Chave i18n (.arb) do rótulo localizado."`
	FallbackLabel string `json:"fallback_label" doc:"Rótulo padrão de fallback."`
}

// CompliancePolicy consolida regras regulatórias e de retenção da jurisdição.
type CompliancePolicy struct {
	RetentionYears                int    `json:"retention_years" doc:"Prazo mínimo legal de guarda de prontuários em anos."`
	AgeOfMajority                 int    `json:"age_of_majority" doc:"Idade de maioridade civil na jurisdição."`
	PrivacyFramework              string `json:"privacy_framework" doc:"Arcabouço regulatório de privacidade (ex.: LGPD, GENERIC)."`
	RequiresLicenseOnClinicalDocs bool   `json:"requires_license_on_clinical_docs" doc:"Indica se documentos clínicos exigem licença de conselho ativa."`
}

// PersonDocumentTypeSpec descreve um tipo de documento pessoal aceito para a UI.
type PersonDocumentTypeSpec struct {
	Code                   string `json:"code" doc:"Código canônico do documento (ex.: CPF, PASSPORT)."`
	LabelKey               string `json:"label_key" doc:"Chave i18n (.arb) do rótulo."`
	FallbackLabel          string `json:"fallback_label" doc:"Rótulo padrão de fallback."`
	Mask                   string `json:"mask,omitempty" doc:"Máscara declarativa opcional para preenchimento na UI."`
	Pattern                string `json:"pattern,omitempty" doc:"Expressão regular opcional de pré-validação."`
	RequiresIssuingCountry bool   `json:"requires_issuing_country,omitempty" doc:"Indica se exige país emissor ISO 3166-1 alpha-2."`
	IsDefault              bool   `json:"is_default" doc:"Indica se é o tipo de documento padrão."`
}

// ClinicTaxIDTypeSpec descreve um tipo de identificador fiscal de clínica por entity_type.
type ClinicTaxIDTypeSpec struct {
	Code          string `json:"code" doc:"Código canônico do documento fiscal (ex.: CPF, CNPJ)."`
	EntityType    string `json:"entity_type" doc:"Tipo de entidade aplicável (INDIVIDUAL ou ORGANIZATION)."`
	LabelKey      string `json:"label_key" doc:"Chave i18n (.arb) do rótulo."`
	FallbackLabel string `json:"fallback_label" doc:"Rótulo padrão de fallback."`
	Mask          string `json:"mask,omitempty" doc:"Máscara declarativa opcional para preenchimento na UI."`
	Pattern       string `json:"pattern,omitempty" doc:"Expressão regular opcional de pré-validação."`
}

// LicenseSchemaMetadata descreve o esquema declarativo de registro de conselho.
type LicenseSchemaMetadata struct {
	AuthorityDefault       string   `json:"authority_default" doc:"Autoridade ou conselho de classe padrão (ex.: CRO)."`
	AuthorityLabelKey      string   `json:"authority_label_key" doc:"Chave i18n (.arb) da autoridade."`
	FallbackAuthorityLabel string   `json:"fallback_authority_label" doc:"Rótulo padrão da autoridade."`
	RegionRequired         bool     `json:"region_required" doc:"Indica se a região/UF é obrigatória."`
	RegionLabelKey         string   `json:"region_label_key" doc:"Chave i18n (.arb) da região/UF."`
	FallbackRegionLabel    string   `json:"fallback_region_label" doc:"Rótulo padrão da região/UF."`
	AllowedRegions         []string `json:"allowed_regions" nullable:"false" doc:"Lista fechada de regiões/UFs válidas, ou vazia quando livre."`
}

// AddressSchemaMetadata descreve o esquema declarativo de endereço postal.
type AddressSchemaMetadata struct {
	PostalCodeLabelKey      string `json:"postal_code_label_key" doc:"Chave i18n (.arb) do código postal."`
	FallbackPostalCodeLabel string `json:"fallback_postal_code_label" doc:"Rótulo padrão do código postal."`
	PostalCodeMask          string `json:"postal_code_mask,omitempty" doc:"Máscara opcional do código postal."`
	SupportsPostalLookup    bool   `json:"supports_postal_lookup" doc:"Derivado dinamicamente se o pacote implementa PostalLookupProvider."`
	StateLabelKey           string `json:"state_label_key" doc:"Chave i18n (.arb) do estado/província."`
	FallbackStateLabel      string `json:"fallback_state_label" doc:"Rótulo padrão do estado/província."`
	DistrictVisible         bool   `json:"district_visible" doc:"Indica se o campo bairro/distrito é exibido na UI."`
}

// SelectOptionSpec descreve uma opção tipada e localizável de um campo enum.
type SelectOptionSpec struct {
	Value         string `json:"value" doc:"Valor canônico persistido no backend."`
	LabelKey      string `json:"label_key" doc:"Chave i18n (.arb) do rótulo localizado."`
	FallbackLabel string `json:"fallback_label" doc:"Rótulo padrão de fallback."`
}

// ExtraClinicFieldSpec descreve um campo adicional tipado em clinic_profiles.country_metadata_json.
type ExtraClinicFieldSpec struct {
	Key           string             `json:"key" doc:"Chave oficial aceita em country_metadata_json."`
	Type          string             `json:"type" doc:"Tipo de dado do campo (ex.: string, enum)."`
	LabelKey      string             `json:"label_key" doc:"Chave i18n (.arb) do rótulo."`
	FallbackLabel string             `json:"fallback_label" doc:"Rótulo padrão de fallback."`
	Mask          string             `json:"mask,omitempty" doc:"Máscara declarativa opcional para preenchimento na UI."`
	Pattern       string             `json:"pattern,omitempty" doc:"Expressão regular opcional de pré-validação."`
	MaxLength     int                `json:"max_length,omitempty" doc:"Tamanho máximo aceito para o campo."`
	EntityTypes   []string           `json:"entity_types" nullable:"false" doc:"Tipos de entidade aplicáveis (INDIVIDUAL, ORGANIZATION)."`
	Options       []string           `json:"options,omitempty" doc:"Valores válidos quando type=enum (compatibilidade)."`
	OptionSpecs   []SelectOptionSpec `json:"option_specs,omitempty" doc:"Opções tipadas com label_key e fallback_label quando type=enum."`
	Required      bool               `json:"required" doc:"Indica se o campo é obrigatório."`
}

// CapabilitiesMetadata representa as capacidades efetivas do pacote, derivadas dinamicamente por type assertion.
type CapabilitiesMetadata struct {
	PostalLookup            bool     `json:"postal_lookup" doc:"Indica se o pacote implementa PostalLookupProvider."`
	ControlledPrescription  bool     `json:"controlled_prescription" doc:"Indica se o pacote implementa ControlledPrescriptionProvider."`
	ReferenceCatalogSystems []string `json:"reference_catalog_systems" nullable:"false" doc:"Catálogos oficiais de procedimentos suportados (ex.: TUSS)."`
	TaxExports              []string `json:"tax_exports" nullable:"false" doc:"Códigos de exportações fiscais derivados de TaxExportProvider."`
}

// ClientLocalizationMetadata é o contrato OpenAPI 3.1 fortemente tipado consumido pelo Flutter e landing page.
type ClientLocalizationMetadata struct {
	CountryCode         string                   `json:"country_code" doc:"Código ISO 3166-1 alpha-2 ou GENERIC."`
	ModuleCode          string                   `json:"module_code" doc:"Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC."`
	IsGenericFallback   bool                     `json:"is_generic_fallback" doc:"Indica se o pacote ativo é o fallback GENERIC."`
	Locale              string                   `json:"locale" doc:"Locale efetivo BCP 47 dos metadados."`
	SupportedLocales    []string                 `json:"supported_locales" nullable:"false" doc:"Locales BCP 47 suportados pelo pacote."`
	CurrencyCode        string                   `json:"currency_code" doc:"Código de moeda padrão ISO 4217."`
	CurrencyMinorUnits  int                      `json:"currency_minor_units" doc:"Casas decimais ISO 4217 da moeda padrão."`
	DefaultTimezone     string                   `json:"default_timezone" doc:"Fuso horário IANA padrão do país."`
	PaperSizes          []PaperSize              `json:"paper_sizes" nullable:"false" doc:"Tamanhos de papel suportados."`
	ToothNotation       ToothNotation            `json:"tooth_notation" doc:"Notação de exibição/impressão do odontograma."`
	PersonDocumentTypes []PersonDocumentTypeSpec `json:"person_document_types" nullable:"false" doc:"Tipos de documentos pessoais suportados."`
	ClinicTaxIDTypes    []ClinicTaxIDTypeSpec    `json:"clinic_tax_id_types" nullable:"false" doc:"Tipos de documentos fiscais de clínica por entity_type."`
	LicenseSchema       LicenseSchemaMetadata    `json:"license_schema" doc:"Esquema de validação/exibição de licença de conselho."`
	AddressSchema       AddressSchemaMetadata    `json:"address_schema" doc:"Esquema de endereço postal e suporte a lookup."`
	ExtraClinicFields   []ExtraClinicFieldSpec   `json:"extra_clinic_fields" nullable:"false" doc:"Campos adicionais declarativos de clínica por entity_type."`
	PaymentMethods      []PaymentMethodSpec      `json:"payment_methods" nullable:"false" doc:"Meios de pagamento locais suportados."`
	Compliance          CompliancePolicy         `json:"compliance" doc:"Políticas legais e de retenção da jurisdição."`
	Capabilities        CapabilitiesMetadata     `json:"capabilities" doc:"Capacidades dinâmicas derivadas por type assertion ISP."`
}
