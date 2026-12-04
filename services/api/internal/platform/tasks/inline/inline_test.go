package inline_test

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"net"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
	smtpmailer "github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer/smtp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks/inline"
)

type capturedEmail struct {
	rcptTo string
	raw    string
}

type fakeSMTPServer struct {
	addr     string
	ln       net.Listener
	mu       sync.Mutex
	messages []capturedEmail
}

func startFakeSMTP(t *testing.T) *fakeSMTPServer {
	t.Helper()
	lc := &net.ListenConfig{}
	ln, err := lc.Listen(context.Background(), "tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("falha ao iniciar servidor SMTP local de teste: %v", err)
	}
	srv := &fakeSMTPServer{
		addr: ln.Addr().String(),
		ln:   ln,
	}
	go srv.serve()
	t.Cleanup(func() { _ = ln.Close() })
	return srv
}

func (s *fakeSMTPServer) serve() {
	for {
		conn, err := s.ln.Accept()
		if err != nil {
			return
		}
		go s.handleConn(conn)
	}
}

func (s *fakeSMTPServer) handleConn(conn net.Conn) {
	defer func() { _ = conn.Close() }()
	rw := bufio.NewReadWriter(bufio.NewReader(conn), bufio.NewWriter(conn))
	writeLine := func(line string) {
		_, _ = rw.WriteString(line + "\r\n")
		_ = rw.Flush()
	}

	writeLine("220 localhost ESMTP test")
	var rcpt string
	for {
		line, err := rw.ReadString('\n')
		if err != nil {
			return
		}
		line = strings.TrimRight(line, "\r\n")
		upper := strings.ToUpper(line)
		switch {
		case strings.HasPrefix(upper, "EHLO"), strings.HasPrefix(upper, "HELO"):
			writeLine("250-localhost")
			writeLine("250 OK")
		case strings.HasPrefix(upper, "MAIL FROM:"):
			writeLine("250 OK")
		case strings.HasPrefix(upper, "RCPT TO:"):
			rcpt = strings.TrimSpace(strings.TrimPrefix(line, "RCPT TO:"))
			rcpt = strings.Trim(rcpt, "<>")
			writeLine("250 OK")
		case upper == "DATA":
			writeLine("354 End data with <CR><LF>.<CR><LF>")
			var body strings.Builder
			for {
				dataLine, dErr := rw.ReadString('\n')
				if dErr != nil {
					return
				}
				if strings.TrimRight(dataLine, "\r\n") == "." {
					break
				}
				body.WriteString(dataLine)
			}
			s.mu.Lock()
			s.messages = append(s.messages, capturedEmail{
				rcptTo: rcpt,
				raw:    body.String(),
			})
			s.mu.Unlock()
			writeLine("250 OK")
		case upper == "QUIT":
			writeLine("221 Bye")
			return
		default:
			writeLine("250 OK")
		}
	}
}

func (s *fakeSMTPServer) received() []capturedEmail {
	s.mu.Lock()
	defer s.mu.Unlock()
	out := make([]capturedEmail, len(s.messages))
	copy(out, s.messages)
	return out
}

func TestInlineTasksAndSMTPMailer(t *testing.T) {
	t.Run("CA-14_tasks_inline_retenta_erro_transitorio_e_entrega_email_SMTP", func(t *testing.T) {
		smtpSrv := startFakeSMTP(t)
		mailClient := smtpmailer.New(smtpSrv.addr, "noreply@odontobit.local")
		enqueuer := inline.New(3, 10*time.Millisecond)

		var attempts atomic.Int32
		enqueuer.Register("send-email", func(ctx context.Context, task tasks.Task) error {
			n := attempts.Add(1)
			if n == 1 {
				return errors.New("erro transitório simulado na 1ª tentativa")
			}
			var msg mailer.Message
			if err := json.Unmarshal(task.Payload, &msg); err != nil {
				return err
			}
			return mailClient.Send(ctx, msg)
		})

		payload, err := json.Marshal(mailer.Message{
			To:      "dra.ana@clinica.local",
			Subject: "Convite OdontoBit",
			Body:    "Bem-vinda ao OdontoBit.",
		})
		if err != nil {
			t.Fatalf("json.Marshal falhou: %v", err)
		}

		err = enqueuer.Enqueue(context.Background(), tasks.Task{
			Name:           "send-email",
			IdempotencyKey: "idem-mail-01",
			Payload:        payload,
		})
		if err != nil {
			t.Fatalf("Enqueue falhou após retentativa: %v", err)
		}

		if got := attempts.Load(); got != 2 {
			t.Fatalf("esperava exatamente 2 tentativas do handler, obteve %d", got)
		}

		msgs := smtpSrv.received()
		if len(msgs) != 1 {
			t.Fatalf("esperava exatamente 1 mensagem recebida no SMTP local, obteve %d", len(msgs))
		}
		if msgs[0].rcptTo != "dra.ana@clinica.local" {
			t.Fatalf("esperava destinatário dra.ana@clinica.local, obteve %q", msgs[0].rcptTo)
		}
		if !strings.Contains(msgs[0].raw, "Subject: Convite OdontoBit") {
			t.Fatalf("esperava assunto 'Convite OdontoBit' na mensagem SMTP, obteve: %s", msgs[0].raw)
		}
	})
}
