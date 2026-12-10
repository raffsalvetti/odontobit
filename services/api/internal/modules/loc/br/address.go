package br

import (
	"strings"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const cepLength = 8

var officialUFsList = []string{
	"AC", "AL", "AM", "AP", "BA", "CE", "DF", "ES", "GO",
	"MA", "MG", "MS", "MT", "PA", "PB", "PE", "PI", "PR",
	"RJ", "RN", "RO", "RR", "RS", "SC", "SE", "SP", "TO",
}

var officialUFsSet = map[string]struct{}{
	"AC": {}, "AL": {}, "AM": {}, "AP": {}, "BA": {}, "CE": {}, "DF": {}, "ES": {}, "GO": {},
	"MA": {}, "MG": {}, "MS": {}, "MT": {}, "PA": {}, "PB": {}, "PE": {}, "PI": {}, "PR": {},
	"RJ": {}, "RN": {}, "RO": {}, "RR": {}, "RS": {}, "SC": {}, "SE": {}, "SP": {}, "TO": {},
}

func isOfficialUF(uf string) bool {
	_, ok := officialUFsSet[uf]
	return ok
}

func cloneOfficialUFs() []string {
	out := make([]string, len(officialUFsList))
	copy(out, officialUFsList)
	return out
}

// ValidateAddress valida formato de CEP (8 dígitos), UF brasileira oficial (27 UFs) e normaliza os campos.
func (p *Pack) ValidateAddress(addr localization.Address) (localization.Address, error) {
	cepDigits, ok := extractDigitsAllowing(addr.PostalCode, '-', ' ')
	if !ok || len(cepDigits) != cepLength {
		return localization.Address{}, &localization.ValidationError{
			Field:      "address.postal_code",
			ReasonCode: localization.ReasonInvalidPostalCode,
			Params: map[string]string{
				"expected_length": "8",
			},
		}
	}

	uf := strings.ToUpper(strings.TrimSpace(addr.State))
	if !isOfficialUF(uf) {
		return localization.Address{}, &localization.ValidationError{
			Field:      "address.state",
			ReasonCode: localization.ReasonInvalidRegion,
			Params: map[string]string{
				"region": uf,
			},
		}
	}

	country := strings.ToUpper(strings.TrimSpace(addr.Country))
	if country == "" {
		country = countryCodeBR
	} else if country != countryCodeBR {
		return localization.Address{}, &localization.ValidationError{
			Field:      "address.country",
			ReasonCode: localization.ReasonInvalidRegion,
			Params: map[string]string{
				"country": country,
			},
		}
	}

	return localization.Address{
		Street:     strings.TrimSpace(addr.Street),
		Number:     strings.TrimSpace(addr.Number),
		Complement: strings.TrimSpace(addr.Complement),
		District:   strings.TrimSpace(addr.District),
		City:       strings.TrimSpace(addr.City),
		State:      uf,
		PostalCode: cepDigits,
		Country:    country,
	}, nil
}
