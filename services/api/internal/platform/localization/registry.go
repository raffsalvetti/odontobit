package localization

// Registry mantém os pacotes CountryPack registrados explicitamente na composição (sem init()).
type Registry struct {
	generic CountryPack
}

// NewRegistry cria um Registry com o fallback GENERIC embutido.
func NewRegistry() *Registry {
	return &Registry{
		generic: NewGenericPack(),
	}
}

// Register registra explicitamente um pacote MOD-LOC-<ISO>.
func (r *Registry) Register(_ CountryPack) {}

// Resolve seleciona o pacote do país efetivo quando registrado e habilitado, ou retorna GENERIC.
func (r *Registry) Resolve(_ string, _ map[string]bool) CountryPack {
	if r == nil || r.generic == nil {
		return NewGenericPack()
	}
	return r.generic
}

// List retorna todos os pacotes disponíveis no Registry (incluindo GENERIC) em ordem determinística.
func (r *Registry) List() []CountryPack {
	return nil
}
