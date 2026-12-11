package main

import (
	"context"
	"fmt"
	"io"
	"net/http"
	"os"
)

// RunOptions configura as dependências injetáveis da admin-cli (evita os.Exit e estado global nos testes).
type RunOptions struct {
	LookupEnv  func(string) (string, bool)
	HTTPClient *http.Client
	Stdout     io.Writer
	Stderr     io.Writer
}

// Run executa os subcomandos operacionais da admin-cli retornando o código de saída do processo.
// Stub Contract/Red: será implementado no estágio Green.
func Run(_ context.Context, _ []string, opts RunOptions) int {
	stderr := opts.Stderr
	if stderr == nil {
		stderr = os.Stderr
	}
	if _, err := fmt.Fprintln(stderr, "admin-cli: not implemented"); err != nil {
		return 1
	}
	return 2
}

func main() {
	code := Run(context.Background(), os.Args[1:], RunOptions{
		LookupEnv:  os.LookupEnv,
		HTTPClient: http.DefaultClient,
		Stdout:     os.Stdout,
		Stderr:     os.Stderr,
	})
	if code != 0 {
		os.Exit(code)
	}
}
