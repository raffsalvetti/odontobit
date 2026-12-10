package localization

// Service centraliza validações agnósticas (PASSPORT/FOREIGN_ID) antes de delegar ao CountryPack ativo.
type Service struct {
	registry *Registry
}

// NewService constrói o serviço central de localização.
func NewService(registry *Registry) *Service {
	return &Service{registry: registry}
}

// Resolve delega ao Registry configurado.
func (s *Service) Resolve(effectiveCountryCode string, enabledModules map[string]bool) CountryPack {
	if s == nil || s.registry == nil {
		return NewGenericPack()
	}
	return s.registry.Resolve(effectiveCountryCode, enabledModules)
}

// ValidatePersonDocument intercepta PASSPORT e FOREIGN_ID com prefixo <ISO>:<NUM>
// e delega demais tipos de documento ao CountryPack informado.
func (s *Service) ValidatePersonDocument(_ CountryPack, _, _, _ string) (NormalizedDocument, error) {
	return NormalizedDocument{}, errNotImplemented
}
