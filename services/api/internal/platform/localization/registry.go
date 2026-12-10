package localization

import (
	"slices"
	"strings"
	"sync"
)

// Registry mantém os pacotes CountryPack registrados explicitamente na composição (sem init()).
type Registry struct {
	mu      sync.RWMutex
	generic CountryPack
	packs   map[string]CountryPack
}

// NewRegistry cria um Registry com o fallback GENERIC embutido.
func NewRegistry() *Registry {
	return &Registry{
		generic: NewGenericPack(),
		packs:   make(map[string]CountryPack),
	}
}

// Register registra explicitamente um pacote MOD-LOC-<ISO>.
func (r *Registry) Register(pack CountryPack) {
	if r == nil || pack == nil {
		return
	}
	code := strings.ToUpper(strings.TrimSpace(pack.CountryCode()))
	if code == "" || code == CountryCodeGeneric {
		return
	}

	r.mu.Lock()
	defer r.mu.Unlock()

	if r.packs == nil {
		r.packs = make(map[string]CountryPack)
	}
	r.packs[code] = pack
}

// Resolve seleciona o pacote do país efetivo quando registrado e habilitado, ou retorna GENERIC.
func (r *Registry) Resolve(effectiveCountryCode string, enabledModules map[string]bool) CountryPack {
	if r == nil {
		return NewGenericPack()
	}

	r.mu.RLock()
	defer r.mu.RUnlock()

	fallback := r.generic
	if fallback == nil {
		fallback = NewGenericPack()
	}

	code := strings.ToUpper(strings.TrimSpace(effectiveCountryCode))
	if code == "" || code == CountryCodeGeneric {
		return fallback
	}

	pack, ok := r.packs[code]
	if !ok || pack == nil {
		return fallback
	}

	if modCode := pack.ModuleCode(); modCode != "" && !enabledModules[modCode] {
		return fallback
	}

	return pack
}

// List retorna todos os pacotes disponíveis no Registry (incluindo GENERIC) em ordem determinística.
func (r *Registry) List() []CountryPack {
	if r == nil {
		return []CountryPack{NewGenericPack()}
	}

	r.mu.RLock()
	defer r.mu.RUnlock()

	codes := make([]string, 0, len(r.packs))
	for code := range r.packs {
		codes = append(codes, code)
	}
	slices.Sort(codes)

	result := make([]CountryPack, 0, len(codes)+1)
	for _, code := range codes {
		result = append(result, r.packs[code])
	}

	fallback := r.generic
	if fallback == nil {
		fallback = NewGenericPack()
	}
	result = append(result, fallback)

	return result
}
