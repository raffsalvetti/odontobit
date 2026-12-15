# Ambiente de Desenvolvimento Local (Sem Dependência do GCP)

Este documento define o setup padrão de desenvolvimento local do monorepo **OdontoBit** (`services/api/` + `apps/manager/`), permitindo executar e testar 100% das Sprints 1 a 8 localmente sem depender de projetos ativos no Cloud SQL, Identity Platform, Cloud Storage, Cloud Tasks ou Secret Manager (`US-01-05`, `ADR-0001` a `ADR-0009`).

---

## 1. Mapeamento Produção (GCP) ↔ Desenvolvimento Local

| Serviço em Produção (`ADR-0001`..`0009`) | Equivalente Local (`docker-compose.yml`) | Como o `services/api/` se conecta |
| :--- | :--- | :--- |
| **Cloud SQL (PostgreSQL 16 + RLS + 3 roles)** | Container `postgres:16-alpine` com script `initdb` criando `odontobit_migrator`, `odontobit_app` (`NOSUPERUSER NOBYPASSRLS`) e `odontobit_provisioner`, além das extensões `pg_trgm` e `btree_gist` | `DATABASE_URL_APP`, `DATABASE_URL_MIGRATOR` e `DATABASE_URL_PROVISIONER` em `.env.local` |
| **Identity Platform / Firebase Auth** | **Firebase Auth Emulator** (`firebase-tools` em container na porta `9099` com **volume persistente `--import`/`--export-on-exit`** sincronizado ao ciclo de vida do volume PostgreSQL) | Variável `FIREBASE_AUTH_EMULATOR_HOST=localhost:9099` (suportada nativamente pelo Firebase Admin SDK em Go e por `useAuthEmulator` no Flutter Web) |
| **Cloud Storage (GCS) + Signed URLs V4** | Adaptador `internal/platform/storage/local` (armazenando em volume local `./.local-data/storage/` com buckets `app/` e `legal/`, expondo rotas dev-only `/dev/storage/*` montadas diretamente no roteador `chi` — fora do Huma v2 para nunca vazar para `docs/api/openapi.yaml` nem afetar `cmd/openapi-gen --check` — assinadas por HMAC-SHA256 + CORS liberado para `localhost`) | `STORAGE_DRIVER=local` + `LOCAL_STORAGE_SIGNING_SECRET` (ativo **somente** quando `APP_ENV=local`) |
| **Cloud Tasks** | Adaptador `internal/platform/tasks/inline` implementando `TaskEnqueuer` (despacha tarefas assíncronas em goroutine com retentativa controlada para os handlers locais) | `TASKS_DRIVER=inline` |
| **Resend (`Mailer` transacional)** | **Mailpit** (`axllent/mailpit`: SMTP `localhost:1025`, interface web `http://localhost:8025`) | `MAILER_DRIVER=smtp`, `SMTP_HOST=localhost`, `SMTP_PORT=1025` |
| **OIDC IAM (`/internal/v1/*`)** | Middleware de autenticação interna em modo `APP_ENV=local` aceitando token estático local `Authorization: Bearer <LOCAL_INTERNAL_TOKEN>` | `INTERNAL_AUTH_MODE=local-static-token` (**proibido** fora de `APP_ENV=local` — trava de startup) |
| **Secret Manager** | Arquivo `.env.local` (ignorado no `.gitignore`) derivado do `.env.example` versionado | Carregado apenas em `APP_ENV=local` |

> **Por que adaptador `storage/local` com HMAC em vez de depender apenas de `fake-gcs-server`?** O `fake-gcs-server` possui limitações recorrentes com assinaturas **GCS Signed URLs V4**, `x-goog-content-length-range` e preflight **CORS** a partir do Flutter Web. O adaptador `storage/local` implementa a mesma interface `internal/platform/storage.Client`, reproduz o fluxo exato em 2 fases (*Presign → PUT direto do browser → Confirm com verificação de tamanho/MIME/SHA-256*) e mantém o desenvolvimento 100% determinístico e offline.

---

## 2. Guardrails de Segurança do Modo Local

1. **Fail-fast em ambientes não-locais:** o startup de `cmd/api` **deve abortar com erro fatal** se `APP_ENV != "local"` e qualquer adaptador de desenvolvimento estiver configurado (`STORAGE_DRIVER=local`, `TASKS_DRIVER=inline`, `INTERNAL_AUTH_MODE=local-static-token` ou `FIREBASE_AUTH_EMULATOR_HOST` definido).
2. **Paridade real de RLS e Roles:** mesmo em desenvolvimento local, o `services/api/` **nunca** usa o superusuário `postgres` em runtime. As migrações `goose` rodam como `odontobit_migrator`, a API de domínio roda como `odontobit_app` (`NOBYPASSRLS`) e `/internal/v1/*` roda como `odontobit_provisioner` — garantindo que qualquer erro de política RLS ou permissão de grant apareça no primeiro teste local.
3. **Sem segredos commitados:** `.env.local` e `./.local-data/` permanecem estritamente no `.gitignore`; apenas `.env.example` (com valores fictícios locais) é versionado.

---

## 3. Fluxo Padrão do Desenvolvedor (Dia 1 da Sprint 1)

```text
1. Subir dependências locais:
   docker compose up -d postgres firebase-auth-emulator mailpit

2. Aplicar migrações com a role migrator:
   make db-migrate

3. Subir a API Go (APP_ENV=local):
   make api-run

4. Provisionar tenant + usuário master de desenvolvimento usando a própria admin-cli:
   make dev-seed
   # Executa: admin-cli tenants provision --country BR --locale pt-BR --currency BRL --send-invite ...
   # Link de convite aparece imediatamente em http://localhost:8025 (Mailpit)

5. Subir o Flutter Web apontando para API local e Auth Emulator na porta fixa 3000:
   make web-run
   # Executa: flutter run -d chrome --web-port=3000 com --dart-define (CORS liberado para http://localhost:3000)
```

---

## 4. Separação entre Ambiente Dev Interativo e Testes Automatizados (`ADR-0007`)

- **Desenvolvimento interativo (`docker-compose.yml`):** persiste estado entre reinícios no volume local para trabalhar com `apps/manager/` e `cmd/admin-cli`.
- **Testes automatizados (`go test -race ./...`):** continuam usando instâncias descartáveis via **`testcontainers-go`** (`ADR-0007`) com migrations `goose` limpas e fakes *in-memory* de IdP/Storage/Mailer — garantindo isolamento absoluto entre a base local do desenvolvedor e a suíte de testes de integração/CI.
