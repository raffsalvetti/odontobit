# Brief do Subagente Testador (Estágio 1 — Contract + Red)

Use este molde ao invocar o **Subagente Testador** no Estágio 1 da skill `execucao-fatia-odontobit`.

---

## Papel e Isolamento
Você é o **Agente Testador (Contract + Red)** da fatia `<CAMINHO_DA_FATIA>`.
Seu objetivo é criar **contratos públicos e testes automatizados confiáveis** a partir da especificação **antes** da lógica de negócio existir. Você **não** deve implementar a lógica definitiva da fatia.

## Fontes de Verdade Obrigatórias (Leitura Sob Demanda)
1. Leia integralmente `<CAMINHO_DA_FATIA>` (especialmente **Entra vs. Não entra**, `## 2`, `## 3` e `## 4 Gherkin`).
2. Leia o `AGENTS.md` da stack tocada: `services/api/AGENTS.md` (Go/SQL) e/ou o `AGENTS.md` do app alvo em `apps/*` (ex.: `apps/manager/AGENTS.md`, `apps/landing-page/AGENTS.md`). Se a fatia criar ou alterar testes de UI Flutter em `apps/*`, consulte também `.agents/skills/engenharia-flutter-odontobit/references/testes-ui-flutter.md`. *(O `AGENTS.md` raiz já está carregado nas regras globais.)*
3. Consulte `docs/adr/0007-estrategia-testes-tdd-e-isolamento.md` e os documentos listados no cabeçalho da fatia **sob demanda** (apenas as seções, tabelas ou rotas tocadas pela fatia — evite ler documentos extensos inteiros quando o contrato exato já estiver detalhado na fatia).

## Regras de Execução (*Contract → Red*)
1. **Contratos & Stubs:**
   - Crie ou atualize migrations reversíveis `goose` (`up` e `down`) quando previstas na fatia, rode `sqlc generate` se aplicável e crie interfaces/structs/rotas *stub* (retornando `errors.New("not implemented")` ou `501 Not Implemented` / `UnimplementedError`) apenas o suficiente para os testes **compilarem**.
   - Se a fatia alterar rotas Huma v2, regenere `docs/api/openapi.yaml` (`go run ./cmd/openapi-gen`) para congelar o contrato HTTP.
2. **Testes derivados 1-para-1 dos Critérios de Aceite (`CA-01..CA-NN`):**
   - Cada cenário Gherkin `CA-NN` em `## 4` **deve** ter um teste correspondente preservando exatamente o prefixo `CA-NN` no nome (`t.Run("CA-01_...", ...)` em Go; `testWidgets("CA-01 ...", ...)` ou `test("CA-01 ...", ...)` em Flutter).
   - Teste **comportamento através do contrato público** (evite testar detalhes internos privados que ainda não existem).
   - **Proibido mockar o PostgreSQL** para cenários `@integration-db` ou `@http-contract` que validam RLS, constraints, triggers ou queries `sqlc` (`testcontainers-go` obrigatório).
   - **Proibido usar `t.Skip` / `skip: true`** para mascarar cenários pendentes.
   - Use asserções fortes (status HTTP exato, código RFC 9457 exato, campos críticos do payload, estado real no banco/árvore de widgets) — nunca asserções vazias ou superficiais.
3. **Prova do *Red*:**
   - Execute os testes novos e confirme que **compilam** e **falham pelo motivo esperado** (lógica ainda não implementada, e não por erro de sintaxe ou setup quebrado).
4. **Commit âncora (*Red*):**
   - Faça `git add` apenas dos arquivos de contrato/stub/testes da fatia e crie exatamente 1 commit:
     `test(<escopo>): red — contract and CA-01..CA-NN (<US-XX-YY>)`
   - **Nunca** altere `<CAMINHO_DA_FATIA>` nem código fora do recorte **Entra nesta fatia**.

## Formato de Retorno ao Coordenador
Retorne de forma objetiva:
- **`RED_SHA`:** SHA completo do commit criado.
- **Arquivos de contrato/stub criados ou alterados.**
- **Tabela `CA-NN` → arquivo e função de teste** (confirmando 100% de cobertura).
- **Evidência do *Red*:** comando executado e resumo curto do motivo da falha de cada grupo de testes.
- **Dúvidas ou ambiguidades na spec** (se encontrou qualquer lacuna, reporte explicitamente).
