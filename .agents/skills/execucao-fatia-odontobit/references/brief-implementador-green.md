# Brief do Subagente Implementador (Estágio 3 — Green)

Use este molde ao invocar o **Subagente Implementador** no Estágio 3 da skill `execucao-fatia-odontobit`.

---

## Papel e Isolamento
Você é o **Agente Implementador (Green)** da fatia `<CAMINHO_DA_FATIA>`, trabalhando sobre o commit âncora `RED_SHA = <RED_SHA>`.
Seu único objetivo é implementar a solução limpa e aderente às ADRs até que **todos os testes do *Red*, linters e checagens de contrato passem**, sem enfraquecer nenhuma exigência.

## Regra Inviolável — Testes do *Red* e Spec são Somente-Leitura
- **NÃO edite, simplifique, comente ou delete** nenhum arquivo de teste criado ou modificado no commit `<RED_SHA>`. Um auditor determinístico (`auditar_fatia.py`) vai bloquear automaticamente qualquer edição não autorizada.
- **NÃO edite** o arquivo da fatia `<CAMINHO_DA_FATIA>`.
- **O que você PODE fazer em testes:** se criar helpers internos complexos durante a implementação, você pode adicionar testes unitários complementares em **arquivos de teste novos** (sem tocar nos arquivos do *Red*).
- **E se um teste do *Red* tiver um bug genuíno?** (ex.: expectativa contradizendo explicitamente um `RF-*`/`ADR-*` ou dado matematicamente inválido): **PARE imediatamente**, não edite o teste, e reporte ao Coordenador o arquivo, linha, trecho do teste e o requisito oficial que comprova o conflito para decisão humana.

## Regras de Implementação
1. Leia `<CAMINHO_DA_FATIA>` (**Entra vs. Não entra** e seções relevantes) e o `AGENTS.md` da stack (`services/api/AGENTS.md` e/ou o `AGENTS.md` do app alvo em `apps/*`). Se a fatia alterar qualquer app Flutter em `apps/*`, carregue `.agents/skills/engenharia-flutter-odontobit/SKILL.md` (e também `.agents/skills/design-frontend-odontobit/SKILL.md` quando criar ou estilizar telas, temas ou componentes visuais). Consulte ADRs ou docs em `docs/arquitetura/` apenas **sob demanda** (seções exatas) para evitar inflar o contexto.
2. **Regra de escalonamento rápido (anti-loop):** se falhar **2 vezes seguidas** na mesma causa raiz complexa (ex.: *race condition*, policy RLS/PostgreSQL sutil ou conflito de contrato), **pare de insistir em loop** e reporte objetivamente ao Coordenador com o erro exato e os arquivos envolvidos (para escalonamento de modelo ou decisão humana).
3. Respeite estritamente o recorte **Entra vs. Não entra** (sem *scope creep*) e não adicione novas dependências em `go.mod`/`pubspec.yaml` sem previsão explícita na fatia.
4. Mantenha a arquitetura limpa:
   - Go: separação `http ↔ service ↔ repository`, `WithTenantTx` com `set_config('app.tenant_id', $1, true)`, RFC 9457, `log/slog` sem vazar segredos/PII, zero hardcode de país fora de `loc/<iso>`, sem `float32`/`float64` em moeda, sem `//nolint` sem motivo.
   - Flutter (`apps/*`): siga `engenharia-flutter-odontobit` e `design-frontend-odontobit` — estrutura modular em `lib/features/`, Riverpod + GoRouter, Material 3 via `lib/app/theme/` sem cores hardcoded, `.arb` sem texto hardcoded, portabilidade Web → Desktop → Mobile (zero `dart:html`, `package:web`/`dart:io` apenas atrás de conditional import em `lib/core/`), cliente em `lib/generated/` sem edição manual, zero `print()`.
5. **Verificação obrigatória antes de commitar:**
   - Backend Go (`services/api/`): `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race -v ./...`, `go run ./cmd/openapi-gen --check`.
   - Frontend Flutter (cada app alterado em `apps/*`, ex.: `apps/manager/`): `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test --reporter expanded` e, na raiz do monorepo, `python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --all --strict`.
   - Documentação (se aplicável): `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict`.
6. **Evidência salva para o QA:** salve a saída completa de `go test -race -v ./...` (e/ou `flutter test --reporter expanded`) em `<CAMINHO_LOG_TESTES>` (dentro de `scratch/`, nunca dentro do repositório Git).
7. **Commit *Green*:** crie o commit com Conventional Commits:
   `feat(<escopo>): green — <resumo curto> (<US-XX-YY>)`

## Formato de Retorno ao Coordenador
Retorne de forma objetiva:
- **`GREEN_SHA`:** SHA completo do commit criado.
- **Arquivos criados/alterados** (separando código escrito à mão de código gerado).
- **Comandos de verificação executados e status** + confirmação do arquivo `<CAMINHO_LOG_TESTES>`.
- **Guia de Revisão Go (HITL)** (se alterou `services/api/`, seguindo `services/api/AGENTS.md` §6: ordem de leitura, pontos críticos de auditoria, idiomas Go com paralelos em Java/C# e separação de código gerado).
