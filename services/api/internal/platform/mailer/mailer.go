package mailer

import "context"

// Message representa um e-mail transacional enviado pela plataforma (ADR-0009).
type Message struct {
	To      string
	Subject string
	Body    string
}

// Mailer abstrai o envio de e-mails transacionais (Resend em prod, SMTP/Mailpit em dev).
type Mailer interface {
	Send(ctx context.Context, msg Message) error
}
