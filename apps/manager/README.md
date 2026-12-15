# OdontoBit Manager (`apps/manager`)

Aplicação principal de gestão odontológica do **OdontoBit** (Flutter Web no MVP via Firebase Hosting — `ADR-0006`, estruturada de forma modular *feature-first* para futura portabilidade Desktop/Mobile).

## Execução local (alinhada ao `services/api`)

A partir da raiz do monorepo, após subir o backend (`make up && make db-migrate && make dev-seed && make api-run`):

```bash
make web-run
```

O comando inicia o Flutter Web em `http://localhost:3000` (porta fixa compatível com `CORS_ALLOWED_ORIGINS` e links de convite/redefinição de senha do Firebase Auth Emulator).

## Verificação obrigatória

A partir de `apps/manager/`:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

Consulte [apps/manager/AGENTS.md](AGENTS.md) e [ADR-0006](../../docs/adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md) para regras arquiteturais completas.
