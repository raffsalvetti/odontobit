package smtp

import (
	"context"
	"errors"
	"fmt"
	"mime"
	"net"
	netsmtp "net/smtp"
	"strings"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
)

// Client implementa mailer.Mailer enviando mensagens via SMTP local (Mailpit em dev).
type Client struct {
	addr string
	from string
}

// New cria um cliente SMTP apontando para host:port.
func New(addr, from string) *Client {
	return &Client{
		addr: addr,
		from: from,
	}
}

// Send envia uma mensagem de texto via SMTP respeitando o contexto da requisição.
func (c *Client) Send(ctx context.Context, msg mailer.Message) (retErr error) {
	fromAddr, err := sanitizeSMTPHeaderValue(c.from)
	if err != nil {
		return fmt.Errorf("mailer/smtp: remetente inválido: %w", err)
	}
	toAddr, err := sanitizeSMTPHeaderValue(msg.To)
	if err != nil {
		return fmt.Errorf("mailer/smtp: destinatário inválido: %w", err)
	}
	subjectClean, err := sanitizeSMTPHeaderValue(msg.Subject)
	if err != nil {
		return fmt.Errorf("mailer/smtp: assunto inválido: %w", err)
	}

	host, _, err := net.SplitHostPort(c.addr)
	if err != nil {
		return fmt.Errorf("mailer/smtp: endereço SMTP inválido %q: %w", c.addr, err)
	}

	dialer := &net.Dialer{Timeout: 5 * time.Second}
	conn, err := dialer.DialContext(ctx, "tcp", c.addr)
	if err != nil {
		return fmt.Errorf("mailer/smtp: falha ao conectar em %s: %w", c.addr, err)
	}

	client, err := netsmtp.NewClient(conn, host)
	if err != nil {
		closeErr := conn.Close()
		return errors.Join(fmt.Errorf("mailer/smtp: falha ao iniciar cliente SMTP: %w", err), closeErr)
	}
	quitCalled := false
	defer func() {
		if !quitCalled {
			if closeErr := client.Close(); closeErr != nil {
				retErr = errors.Join(retErr, closeErr)
			}
		}
	}()

	if err = client.Mail(fromAddr); err != nil {
		return fmt.Errorf("mailer/smtp: MAIL FROM falhou: %w", err)
	}
	if err = client.Rcpt(toAddr); err != nil {
		return fmt.Errorf("mailer/smtp: RCPT TO falhou: %w", err)
	}

	writer, err := client.Data()
	if err != nil {
		return fmt.Errorf("mailer/smtp: DATA falhou: %w", err)
	}

	payload := strings.Join([]string{
		"From: " + fromAddr,
		"To: " + toAddr,
		"Subject: " + mime.QEncoding.Encode("utf-8", subjectClean),
		"MIME-Version: 1.0",
		"Content-Type: text/plain; charset=UTF-8",
		"",
		msg.Body,
	}, "\r\n") + "\r\n"

	if _, writeErr := writer.Write([]byte(payload)); writeErr != nil {
		closeErr := writer.Close()
		return errors.Join(fmt.Errorf("mailer/smtp: falha ao escrever corpo do e-mail: %w", writeErr), closeErr)
	}
	if err = writer.Close(); err != nil {
		return fmt.Errorf("mailer/smtp: falha ao finalizar DATA: %w", err)
	}
	quitCalled = true
	if err = client.Quit(); err != nil {
		return fmt.Errorf("mailer/smtp: QUIT falhou: %w", err)
	}

	return nil
}

func sanitizeSMTPHeaderValue(raw string) (string, error) {
	if strings.ContainsAny(raw, "\r\n") {
		return "", errors.New("cabeçalho contém quebra de linha proibida (CRLF)")
	}
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return "", errors.New("valor de cabeçalho obrigatório vazio")
	}
	return trimmed, nil
}
