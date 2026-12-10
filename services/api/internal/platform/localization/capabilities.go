package localization

import "context"

// PostalLookupProvider é a interface ISP opcional para consulta de endereço por código postal (Sprint 2).
type PostalLookupProvider interface {
	LookupPostalCode(ctx context.Context, postalCode string) (Address, error)
}

// TaxExportSpec descreve uma exportação fiscal regulatória suportada pelo país (Sprints 7-8).
type TaxExportSpec struct {
	Code   string `json:"code"`
	Scope  string `json:"scope"`
	Period string `json:"period"`
}

// TaxExportRequest representa a entrada genérica para validação/geração de exportações fiscais (Sprints 7-8).
type TaxExportRequest struct {
	ExportType string
}

// TaxExportValidationResult representa o resultado da validação pré-exportação (Sprints 7-8).
type TaxExportValidationResult struct {
	Valid bool
}

// TaxExportArtifact representa o artefato gerado por um TaxExportProvider (Sprints 7-8).
type TaxExportArtifact struct {
	Filename    string
	ContentType string
	Content     []byte
}

// TaxExportProvider é a interface ISP opcional para exportações fiscais regulatórias (Sprints 7-8).
type TaxExportProvider interface {
	SupportedTaxExports() []TaxExportSpec
	ValidateTaxExport(ctx context.Context, req TaxExportRequest) (TaxExportValidationResult, error)
	GenerateTaxExport(ctx context.Context, req TaxExportRequest) (TaxExportArtifact, error)
}

// ControlledPrescriptionSpec descreve parâmetros de prescrição controlada (Sprint 7).
type ControlledPrescriptionSpec struct {
	Copies int
}

// ControlledPrescriptionInput representa entrada para validação de prescrição controlada (Sprint 7).
type ControlledPrescriptionInput struct{}

// ControlledPrescriptionProvider é a interface ISP opcional para regras de prescrição controlada (Sprint 7).
type ControlledPrescriptionProvider interface {
	ControlledPrescriptionSpec() ControlledPrescriptionSpec
	ValidateControlledPrescription(req ControlledPrescriptionInput) error
}

// DeriveCapabilities inspeciona dinamicamente via type assertion quais interfaces ISP opcionais
// o CountryPack implementa, evitando hardcode de capacidades em ClientLocalizationMetadata (ADR-0008).
func DeriveCapabilities(pack CountryPack, referenceCatalogSystems []string) CapabilitiesMetadata {
	catalogs := make([]string, len(referenceCatalogSystems))
	copy(catalogs, referenceCatalogSystems)

	taxExports := make([]string, 0)

	var (
		hasPostalLookup bool
		hasControlled   bool
	)

	if pack != nil {
		_, hasPostalLookup = pack.(PostalLookupProvider)
		_, hasControlled = pack.(ControlledPrescriptionProvider)
		if provider, ok := pack.(TaxExportProvider); ok {
			specs := provider.SupportedTaxExports()
			taxExports = make([]string, 0, len(specs))
			for _, spec := range specs {
				if spec.Code != "" {
					taxExports = append(taxExports, spec.Code)
				}
			}
		}
	}

	return CapabilitiesMetadata{
		PostalLookup:            hasPostalLookup,
		ControlledPrescription:  hasControlled,
		ReferenceCatalogSystems: catalogs,
		TaxExports:              taxExports,
	}
}
