package clinicprofile

import (
	"errors"
	"testing"
)

func TestValidateContactsFreeFormatPhones(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name         string
		in           ClinicContacts
		wantPhone    string
		wantWhatsApp string
	}{
		{
			name: "formato_brasileiro_com_mascara_e_espacos",
			in: ClinicContacts{
				Phone:    "  (11) 3333-4444  ",
				WhatsApp: " (11) 99999-8888 ",
			},
			wantPhone:    "(11) 3333-4444",
			wantWhatsApp: "(11) 99999-8888",
		},
		{
			name: "formato_com_ramal_e_ddi_livre",
			in: ClinicContacts{
				Phone:    "+55 (11) 3333-4444 ramal 204",
				WhatsApp: "0800 123 4567",
			},
			wantPhone:    "+55 (11) 3333-4444 ramal 204",
			wantWhatsApp: "0800 123 4567",
		},
		{
			name: "formato_e164_continua_aceito",
			in: ClinicContacts{
				Phone:    "+5511999998888",
				WhatsApp: "+14155552671",
			},
			wantPhone:    "+5511999998888",
			wantWhatsApp: "+14155552671",
		},
		{
			name: "campos_vazios_aceitos",
			in: ClinicContacts{
				Phone:    "   ",
				WhatsApp: "",
			},
			wantPhone:    "",
			wantWhatsApp: "",
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			got, err := validateContacts(tc.in)
			if err != nil {
				t.Fatalf("esperava aceitação de telefone em formato livre, obteve erro: %v", err)
			}
			if got.Phone != tc.wantPhone {
				t.Errorf("Phone = %q, esperava %q", got.Phone, tc.wantPhone)
			}
			if got.WhatsApp != tc.wantWhatsApp {
				t.Errorf("WhatsApp = %q, esperava %q", got.WhatsApp, tc.wantWhatsApp)
			}
		})
	}
}

func TestValidateContactsKeepsEmailAndWebsiteValidation(t *testing.T) {
	t.Parallel()

	t.Run("rejeita_email_invalido", func(t *testing.T) {
		t.Parallel()

		_, err := validateContacts(ClinicContacts{
			Phone: "(11) 3333-4444",
			Email: "email-invalido",
		})
		if !errors.Is(err, ErrValidation) {
			t.Fatalf("esperava ErrValidation para e-mail inválido, obteve: %v", err)
		}
	})

	t.Run("rejeita_website_sem_esquema_http", func(t *testing.T) {
		t.Parallel()

		_, err := validateContacts(ClinicContacts{
			WhatsApp: "(11) 99999-8888",
			Website:  "ftp://clinica.test",
		})
		if !errors.Is(err, ErrValidation) {
			t.Fatalf("esperava ErrValidation para website inválido, obteve: %v", err)
		}
	})
}
