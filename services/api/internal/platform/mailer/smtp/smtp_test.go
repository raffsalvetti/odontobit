package smtp

import (
	"bufio"
	"context"
	"io"
	"net"
	"strings"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
)

func startFakeSMTPServer(t *testing.T) (string, <-chan string) {
	t.Helper()
	lc := &net.ListenConfig{}
	ln, err := lc.Listen(context.Background(), "tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("falha ao iniciar servidor SMTP fake: %v", err)
	}
	t.Cleanup(func() {
		_ = ln.Close()
	})

	dataCh := make(chan string, 4)
	go func() {
		for {
			conn, acceptErr := ln.Accept()
			if acceptErr != nil {
				return
			}
			go func(c net.Conn) {
				defer func() { _ = c.Close() }()

				reader := bufio.NewReader(c)
				writeLine := func(line string) {
					_, _ = io.WriteString(c, line+"\r\n")
				}

				writeLine("220 fake-smtp.local ESMTP ready")
				inData := false
				var dataBuf strings.Builder
				for {
					line, readErr := reader.ReadString('\n')
					if readErr != nil {
						return
					}
					if inData {
						if line == ".\r\n" || line == ".\n" {
							inData = false
							dataCh <- dataBuf.String()
							writeLine("250 OK queued")
							continue
						}
						dataBuf.WriteString(line)
						continue
					}

					upper := strings.ToUpper(strings.TrimSpace(line))
					switch {
					case strings.HasPrefix(upper, "EHLO"), strings.HasPrefix(upper, "HELO"):
						writeLine("250 fake-smtp.local")
					case strings.HasPrefix(upper, "MAIL FROM:"):
						writeLine("250 OK")
					case strings.HasPrefix(upper, "RCPT TO:"):
						writeLine("250 OK")
					case upper == "DATA":
						inData = true
						writeLine("354 End data with <CR><LF>.<CR><LF>")
					case upper == "QUIT":
						writeLine("221 Bye")
						return
					default:
						writeLine("250 OK")
					}
				}
			}(conn)
		}
	}()

	return ln.Addr().String(), dataCh
}

func TestSMTPClientHardening(t *testing.T) {
	t.Run("rejeita_header_injection_CRLF_em_From_To_e_Subject", func(t *testing.T) {
		addr, _ := startFakeSMTPServer(t)

		cases := []struct {
			name string
			from string
			msg  mailer.Message
		}{
			{
				name: "crlf_em_subject",
				from: "noreply@odontobit.local",
				msg: mailer.Message{
					To:      "dra.ana@clinica.local",
					Subject: "Convite\r\nBcc: atacante@evil.test",
					Body:    "corpo",
				},
			},
			{
				name: "lf_em_to",
				from: "noreply@odontobit.local",
				msg: mailer.Message{
					To:      "dra.ana@clinica.local\nBcc: atacante@evil.test",
					Subject: "Convite",
					Body:    "corpo",
				},
			},
			{
				name: "crlf_em_from",
				from: "noreply@odontobit.local\r\nX-Evil: 1",
				msg: mailer.Message{
					To:      "dra.ana@clinica.local",
					Subject: "Convite",
					Body:    "corpo",
				},
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				client := New(addr, tc.from)
				err := client.Send(context.Background(), tc.msg)
				if err == nil {
					t.Fatalf("esperava erro ao tentar injetar CRLF em %s", tc.name)
				}
			})
		}
	})

	t.Run("codifica_assunto_UTF8_em_RFC2047_e_envia_MIME_correto", func(t *testing.T) {
		addr, dataCh := startFakeSMTPServer(t)
		client := New(addr, "noreply@odontobit.local")

		err := client.Send(context.Background(), mailer.Message{
			To:      "dra.ana@clinica.local",
			Subject: "Ativação do acesso — Clínica São João",
			Body:    "Olá Dra. Ana!",
		})
		if err != nil {
			t.Fatalf("Send retornou erro inesperado: %v", err)
		}

		raw := <-dataCh
		if !strings.Contains(raw, "Subject: =?utf-8?q?") {
			t.Fatalf("esperava assunto UTF-8 codificado via RFC 2047 (=?utf-8?q?...), obteve:\n%s", raw)
		}
		if !strings.Contains(raw, "MIME-Version: 1.0") || !strings.Contains(raw, "Content-Type: text/plain; charset=UTF-8") {
			t.Fatalf("cabeçalhos MIME esperados ausentes:\n%s", raw)
		}
	})
}
