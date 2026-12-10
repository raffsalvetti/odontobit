# `US-01-05a` — Scaffolding `services/api`, Ambiente Local (Sem GCP), OpenAPI 3.1 e CI

- **Fatia:** `US-01-05a` (História-mãe: `US-01-05` | Épico: `EP-01` | Sprint 1 — Ordem `01/09`)
- **Branch sugerida:** `feat/us-01-05a-scaffolding-api-ambiente-local`
- **Commit base:** `feat(api): scaffold services/api, local dev stack, openapi-gen and CI (US-01-05)`
- **Módulos:** `MOD-CORE`
- **Rastreabilidade:** `RNF-DIS-001`, `RNF-SEG-001`, `RNF-SEG-002`, `ADR-0001`, `ADR-0002`, `ADR-0004`, `ADR-0005`, `ADR-0007`, `ADR-0009`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [Ambiente de Desenvolvimento Local](../../arquitetura/ambiente-desenvolvimento-local.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - `docker-compose.yml`, script `initdb` criando as 3 roles PostgreSQL (`odontobit_migrator`, `odontobit_app`, `odontobit_provisioner`) e extensões (`pg_trgm`, `btree_gist`), Firebase Auth Emulator, Mailpit, `.env.example` e `Makefile` (`db-migrate`, `api-run`, `test`, `openapi-check`).
  - Scaffolding do módulo Go em `services/api/`: `go.mod`, `sqlc.yaml`, `cmd/api`, `cmd/openapi-gen` (com flag `--check`), `internal/platform/{config,db,http,storage,tasks,mailer,ratelimit,audit,events}` (interfaces + adaptadores locais), primeira migration de fumaça/base em `migrations/`.
  - Servidor HTTP `chi` + **Huma v2** com erros padronizados **RFC 9457**, correlação `X-Request-Id`, `log/slog` estruturado, CORS configurável (expondo `ETag, X-Request-Id`), probes `/healthz` e `/readyz`, e geração inicial de `docs/api/openapi.yaml` (OpenAPI 3.1).
  - Adaptadores de desenvolvimento local com trava *fail-fast* (`storage/local` HMAC-SHA256 com `/dev/storage/*` montado direto no `chi` fora do Huma v2, `tasks/inline`, `mailer/smtp` Mailpit, `INTERNAL_AUTH_MODE=local-static-token`).
  - Workflow de CI (`.github/workflows/ci.yml`) validando `docs/` e `services/api/` como gates obrigatórios em todo PR (`ADR-0007`), já estruturado com o job de `apps/manager/` (que passa a ser gate estrito de remodelagem modular a partir da `06-US-01-03a`, sem forçar refatoração do protótipo legado nesta fatia).
- **Não entra nesta fatia:**
  - Tabelas de domínio de `tenants`/`users`/`roles` (entram na `03-US-01-01a`).
  - Pacotes de localização `CountryPack`/`MOD-LOC-BR` (entram na `02-US-01-06a`).
  - `cmd/admin-cli` e `dev-seed` completo (entram na `03-US-01-01a`).
  - Pipeline de **CD/promoção** com execução automatizada de migrações em staging/produção (`US-01-05` CA 2 — diferido formalmente para **`US-01-05b` na Sprint 8**, mantendo custo zero de nuvem até a validação local do MVP).
  - **Infraestrutura IaC no GCP** (perfis Piloto/Staging vs. Produção HA, backups AES-256 + PITR com RPO ≤ 15 min / RTO ≤ 2h) e **procedimento de restauração validado em staging** (`US-01-05` CAs 3–4 — diferidos formalmente para **`US-01-05b` na Sprint 8**).
  - **Adaptador `Mailer` Resend** (API HTTP + Secret Manager + SPF/DKIM/DMARC) e **alertas operacionais ativos** de disponibilidade da API e falhas no subsistema de auditoria (`RN-AUD-003`, `US-01-05` CA 5 — diferidos formalmente para **`US-01-05b` na Sprint 8**).

---

## 1. Objetivo

Estabelecer a fundação executável do backend Go (`services/api/`) e o ambiente de desenvolvimento 100% local (sem dependência do GCP), garantindo paridade real das 3 roles PostgreSQL, helper `WithTenantTx` *fail-closed*, contrato OpenAPI 3.1 *Types-First* sem *drift* e pipeline de CI verde desde o primeiro commit.

---

## 2. Regras de Negócio e Invariantes

- **Trava *fail-fast* de ambiente (`ambiente-desenvolvimento-local.md` §2):** `cmd/api` **deve abortar no startup** se `APP_ENV != "local"` e qualquer adaptador de desenvolvimento estiver ativo (`STORAGE_DRIVER=local`, `TASKS_DRIVER=inline`, `INTERNAL_AUTH_MODE=local-static-token` ou `FIREBASE_AUTH_EMULATOR_HOST` definido).
- **Paridade real de roles e timeouts (`ADR-0002`):** nunca usar o superusuário `postgres` em runtime; `odontobit_app` e `odontobit_provisioner` são `NOSUPERUSER NOBYPASSRLS`, `odontobit_migrator` executa apenas migrations `goose`, e o pool `odontobit_app` aplica `statement_timeout` (`15s`) e `idle_in_transaction_session_timeout` (`30s`).
- **Helper central `WithTenantTx` (`ADR-0002`):** toda transação de tenant executa `SELECT set_config('app.tenant_id', $1, true)` (`LOCAL` à transação — **proibido** `SET` em escopo de sessão) e rejeita `tenantID` vazio (`uuid.Nil`) antes mesmo de abrir a query.
- **Contrato OpenAPI 3.1 sem *drift* (`ADR-0004`):** `docs/api/openapi.yaml` é gerado exclusivamente via `go run ./cmd/openapi-gen`; rotas dev-only (`/dev/storage/*`) são montadas direto no `chi` fora do Huma v2 para nunca contaminar o contrato canônico.
- **Erros RFC 9457 e privacidade em logs (`contratos-api-mvp.md` §2.3, `RNF-SEG-002`):** respostas de erro retornam `application/problem+json` com `code` e `request_id`, sem vazar *stack traces*, detalhes internos do PostgreSQL ou segredos em respostas nem em `log/slog`.
- **Reversibilidade de migrations (`ADR-0007`):** toda migration `goose` deve passar ciclicamente em `up → down → up` contra PostgreSQL real via `testcontainers-go`.

---

## 3. Casos de Borda Obrigatórios

1. **Startup inseguro fora de `local`:** iniciar `cmd/api` com `APP_ENV=production` ou `staging` e qualquer adaptador local ativo retorna erro fatal antes de abrir a porta HTTP → `CA-06`.
2. **Banco indisponível em `/readyz` vs. `/healthz`:** `/healthz` continua respondendo `200 OK` (liveness), enquanto `/readyz` responde `503 Service Unavailable` em RFC 9457 sem detalhes internos do banco → `CA-01`, `CA-02`, `CA-03`.
3. **Paridade de roles e timeouts do pool `odontobit_app`:** `odontobit_app` e `odontobit_provisioner` sem `SUPERUSER`/`BYPASSRLS`, `odontobit_migrator` presente, extensões instaladas e timeouts de `15s`/`30s` ativos → `CA-08`.
4. **`WithTenantTx` sem `tenant_id` e isolamento de conexão no pool:** `WithTenantTx(ctx, uuid.Nil, ...)` falha sem executar callback; após transação válida, a conexão devolvida ao pool não retém o `app.tenant_id` anterior → `CA-09`, `CA-10`.
5. **URL assinada HMAC adulterada, expirada, excedendo tamanho ou com `path traversal` em `storage/local`:**
   - assinatura adulterada ou `exp` vencido → `403` (`CA-13`);
   - corpo acima de `max_bytes` → `413` sem gravar arquivo residual em disco (`CA-13`);
   - chave contendo `../` (`path traversal`) → `400` (`CA-13`).
6. **Retentativa em erro transitório de `tasks/inline`:** handler que falha na 1ª tentativa é reexecutado e entrega e-mail ao SMTP local → `CA-14`.
7. **Drift de OpenAPI:** alterar um struct HTTP do Huma v2 sem regenerar `docs/api/openapi.yaml` faz `cmd/openapi-gen --check` sair com código diferente de `0` → `CA-15`, `CA-16`.
8. **Segredos em logs:** falhas de banco ou de `Authorization` não imprimem `DATABASE_URL` nem tokens JWT no `log/slog` → `CA-07`.

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Fundação do backend Go, ambiente local e contrato OpenAPI 3.1
  Como equipe de engenharia e operação SaaS
  Quero subir o backend Go e suas dependências 100% localmente com guardrails reais de segurança e contrato OpenAPI 3.1
  Para desenvolver e validar todas as sprints do MVP sem dependência do GCP

  Regra: Saúde da API, formato RFC 9457 e cabeçalhos CORS

    @http-contract
    Cenário: CA-01 — Probe /healthz retorna 200 OK com cabeçalho de correlação
      Dado que o servidor API está em execução
      Quando uma requisição GET é enviada para "/healthz"
      Então o status HTTP deve ser 200
      E o cabeçalho "X-Request-Id" deve estar presente e não vazio na resposta

    @http-contract
    Cenário: CA-02 — Probe /readyz retorna 200 OK quando o PostgreSQL está acessível
      Dado que o servidor API está conectado a um PostgreSQL saudável
      Quando uma requisição GET é enviada para "/readyz"
      Então o status HTTP deve ser 200

    @http-contract
    Cenário: CA-03 — Probe /readyz retorna 503 em RFC 9457 quando o PostgreSQL está indisponível
      Dado que o pool PostgreSQL do servidor API está indisponível ou fechado
      Quando uma requisição GET é enviada para "/readyz"
      Então o status HTTP deve ser 503
      E o cabeçalho Content-Type deve ser "application/problem+json"
      E o corpo deve conter "type", "title", "status", "detail", "code" e "request_id" sem detalhes internos do PostgreSQL

    @http-contract
    Cenário: CA-04 — Erros 4xx retornam RFC 9457 padronizado
      Dado um endpoint Huma v2 em execução
      Quando uma requisição falha com erro 4xx de validação ou rota inexistente
      Então o cabeçalho Content-Type deve ser "application/problem+json"
      E o corpo deve conter os campos "type", "title", "status", "detail", "code" e "request_id"

    @http-contract
    Cenário: CA-05 — Preflight CORS de origem autorizada expõe ETag e X-Request-Id
      Dado o servidor API configurado com a origem permitida "http://localhost:3000"
      Quando uma requisição OPTIONS preflight é enviada com "Origin: http://localhost:3000"
      Então o cabeçalho "Access-Control-Expose-Headers" deve conter "ETag" e "X-Request-Id"

  Regra: Guardrails de startup e privacidade em logs

    @unit @security
    Esquema do Cenário: CA-06 — Trava fail-fast impede adaptadores locais fora de APP_ENV=local
      Dado que "APP_ENV" está configurado como "<ambiente>"
      E a variável insegura "<variavel>" está definida como "<valor>"
      Quando a validação de configuração de startup de "cmd/api" é executada
      Então a inicialização deve falhar imediatamente com erro descritivo
      E nenhum servidor HTTP deve ser iniciado

      Exemplos:
        | ambiente   | variavel                    | valor              |
        | production | STORAGE_DRIVER              | local              |
        | production | TASKS_DRIVER                | inline             |
        | staging    | INTERNAL_AUTH_MODE          | local-static-token |
        | production | FIREBASE_AUTH_EMULATOR_HOST | localhost:9099     |

    @unit @security
    Cenário: CA-07 — Logs estruturados slog nunca vazam segredos ou tokens
      Dado o logger "log/slog" configurado com um buffer de captura em memória
      Quando ocorre um erro contendo "DATABASE_URL=postgres://user:supersecret@localhost:5432/db" ou header "Authorization: Bearer jwt.secreto.123"
      Então a saída serializada do logger não deve conter "supersecret" nem "jwt.secreto.123"

  Regra: Paridade PostgreSQL (roles, timeouts, WithTenantTx fail-closed e migrations)

    @integration-db @security
    Cenário: CA-08 — Roles PostgreSQL, extensões e timeouts do pool odontobit_app
      Dado um PostgreSQL real inicializado com o script "initdb" e migrations "goose"
      Quando consulto os atributos das roles, extensões e configurações de sessão do pool "odontobit_app"
      Então as roles "odontobit_app" e "odontobit_provisioner" devem ter "rolsuper = false" e "rolbypassrls = false"
      E a role "odontobit_migrator" deve existir
      E as extensões "pg_trgm" e "btree_gist" devem estar instaladas
      E a sessão do pool "odontobit_app" deve aplicar "statement_timeout = 15s" e "idle_in_transaction_session_timeout = 30s"

    @integration-db @security
    Cenário: CA-09 — WithTenantTx define app.tenant_id em escopo LOCAL sem vazamento no pool
      Dado um PostgreSQL real com pool "odontobit_app" configurado com tamanho máximo 1
      Quando executo "WithTenantTx" com tenant_id "0195c8a1-0000-7000-8000-000000000001"
      Então "current_setting('app.tenant_id', true)" dentro da transação deve retornar "0195c8a1-0000-7000-8000-000000000001"
      E após o encerramento da transação uma nova consulta fora de "WithTenantTx" na mesma conexão deve retornar vazio para "current_setting('app.tenant_id', true)"

    @integration-db @security
    Cenário: CA-10 — WithTenantTx rejeita tenant_id vazio (fail-closed)
      Dado um pool PostgreSQL inicializado
      Quando chamo "WithTenantTx" com tenant_id vazio ("00000000-0000-0000-0000-000000000000")
      Então deve retornar erro de domínio imediatamente
      E a função de callback não deve ser executada

    @integration-db
    Cenário: CA-11 — Migrations goose são reversíveis e idempotentes (up -> down -> up)
      Dado um PostgreSQL real limpo inicializado com as 3 roles
      Quando executo a sequência "goose up", depois "goose down" até a versão 0 e novamente "goose up"
      Então todas as etapas devem concluir sem erros

  Regra: Adaptadores de desenvolvimento local (storage/local, tasks/inline e mailer/smtp)

    @http-contract
    Cenário: CA-12 — Adaptador storage/local aceita upload PUT válido via URL assinada HMAC
      Dado que "APP_ENV=local" e "STORAGE_DRIVER=local" com rotas "/dev/storage/*" montadas no chi
      E uma URL assinada de upload gerada para "staging/t1/up1" com limite de 1024 bytes e TTL de 5 minutos
      Quando envio um PUT com 512 bytes usando a URL assinada válida
      Então o status HTTP deve ser 200
      E o arquivo com 512 bytes deve existir no diretório de armazenamento local

    @http-contract @security
    Esquema do Cenário: CA-13 — Adaptador storage/local bloqueia assinatura inválida, expirada, excesso de tamanho e path traversal
      Dado que "APP_ENV=local" e "STORAGE_DRIVER=local" com rotas "/dev/storage/*" montadas no chi
      Quando envio um PUT para "<chave>" no cenário de violação "<violacao>"
      Então o status HTTP deve ser <status>
      E nenhum arquivo residual deve ser gravado no diretório de armazenamento local

      Exemplos:
        | chave            | violacao                | status |
        | staging/t1/up1   | assinatura_adulterada   | 403    |
        | staging/t1/up1   | ttl_expirado            | 403    |
        | staging/t1/up1   | payload_2048_acima_1024 | 413    |
        | ../etc/escape    | path_traversal          | 400    |

    @unit
    Cenário: CA-14 — Adaptador tasks/inline realiza retentativa em erro transitório e entrega e-mail via mailer/smtp
      Dado o adaptador "tasks/inline" e o "mailer/smtp" apontando para um servidor SMTP local de teste
      E que o handler de envio simula erro transitório na 1ª tentativa e sucesso na 2ª tentativa
      Quando enfileiro uma tarefa de envio de e-mail para "dra.ana@clinica.local" com assunto "Convite OdontoBit" e chave de idempotência "idem-mail-01"
      Então o handler deve ser executado 2 vezes com sucesso na retentativa
      E o servidor SMTP local deve receber exatamente 1 mensagem para "dra.ana@clinica.local" com assunto "Convite OdontoBit"

  Regra: Contrato OpenAPI 3.1 Types-First sem drift

    @unit
    Cenário: CA-15 — cmd/openapi-gen --check valida OpenAPI 3.1 sem rotas dev-only
      Dado o código Go atual em "services/api/" e o arquivo versionado "docs/api/openapi.yaml"
      Quando executo "go run ./cmd/openapi-gen --check"
      Então o comando deve concluir com código de saída 0
      E "docs/api/openapi.yaml" deve declarar versão OpenAPI "3.1.x" válida
      E nenhuma rota com prefixo "/dev/storage/" deve constar em "docs/api/openapi.yaml"

    @unit
    Cenário: CA-16 — Verificação de drift detecta divergência entre contrato Huma v2 e arquivo YAML
      Dado um arquivo YAML temporário divergente do contrato gerado pelo Huma v2
      Quando executo a função de verificação de drift do "cmd/openapi-gen"
      Então a verificação deve retornar erro não-nulo sinalizando drift de contrato
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-16` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip` nem relaxamento de asserções).
- [ ] `docker compose up -d postgres firebase-auth-emulator mailpit` sobe limpo com as 3 roles e extensões criadas.
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` (com `testcontainers-go`) e `go run ./cmd/openapi-gen --check` passam com saída `0`.
- [ ] `apps/manager/`: job de CI configurado no `.github/workflows/ci.yml` (execução local opcional nesta fatia se o protótipo legado já passar limpo; gate estrito `--fatal-infos` nas pastas modulares entra na `06-US-01-03a`).
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.
- [ ] `.env.local` e `./.local-data/` configurados no `.gitignore`; nenhum segredo commitado.
- [ ] `.github/workflows/ci.yml` configurado e verde validando `docs/` e `services/api/` em todo PR (com pipeline preparado para `apps/manager/`).

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff inicial de `migrations/` e `docs/api/openapi.yaml`.
- [ ] Tabela `CA-01..CA-16` → arquivo e nome exato do subteste (`Red` confirmado → `Green`).
- [ ] Saída verde de todos os comandos do DoD acima.

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Confirmar no diff do PR que **nenhuma tabela de domínio** (`tenants`, `users`, `roles`) nem pacote `CountryPack` entrou fora do recorte.
- [ ] Subir o ambiente local (`docker compose up -d postgres firebase-auth-emulator mailpit && make db-migrate && make api-run`) e testar `curl -i http://localhost:8080/healthz` e `curl -i http://localhost:8080/readyz` verificando `X-Request-Id`.
- [ ] Abrir `docs/api/openapi.yaml` gerado e confirmar OpenAPI `3.1.x` sem rotas `/dev/storage/*`.
- [ ] Conferir que a aba **Actions** (`.github/workflows/ci.yml`) passou verde em `docs/` e `services/api/` (e que o job de `apps/manager/` está pronto para ativação estrita na `06-US-01-03a`).
