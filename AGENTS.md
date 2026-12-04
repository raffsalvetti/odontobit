# AGENTS.md — OdontoBit Monorepo

Instruções globais para agentes de IA operando neste repositório. Regras específicas de cada aplicação ou serviço devem ser colocadas em arquivos `AGENTS.md` dentro de seus respectivos diretórios.

---

## 1. Sobre o Produto

O **OdontoBit** é um SaaS modular para gestão de consultórios e clínicas odontológicas no Brasil — atendendo desde cirurgiões-dentistas autônomos (PF) até clínicas multidisciplinares e redes (PJ) — com conformidade para **LGPD**, **CFO**, **TISS/TUSS (ANS)**, **ANVISA**, **Carnê-Leão/DMED** e **NFS-e/NF-e**.

## 2. Estrutura do Monorepo

| Caminho | Responsabilidade |
| :--- | :--- |
| `docs/` | **Fonte de verdade do produto.** Especificação funcional (`docs/especificacao-funcional/01..08`), backlog/MVP (`docs/mvp/`), arquitetura técnica (`docs/arquitetura/`), ADRs (`docs/adr/`) e contratos OpenAPI (`docs/api/`). |
| `apps/manager/` | Aplicação principal de gestão (Flutter Web no MVP via Firebase Hosting — `ADR-0006`, evoluindo para Desktop/Mobile). |
| `apps/landing-page/` | Site institucional, captação comercial e onboarding via Firebase (`ADR-0001`). |
| `services/api/` | Monólito modular em Go (Huma v2 sobre `chi`, `pgx/v5`, `sqlc`, `goose`) rodando no Cloud Run com Cloud SQL PostgreSQL + RLS (`ADR-0001` a `ADR-0005`). |
| `.agents/` | Customizações versionadas de agentes (`skills/`, `rules/`, `agents/`). |

## 3. Governança e Princípios Arquiteturais

1. **Documentação como Fonte de Verdade (*Spec-Driven*):**
   - Antes de projetar ou implementar qualquer funcionalidade, consulte [docs/README.md](docs/README.md), o documento correspondente em `docs/especificacao-funcional/`, o escopo/histórias aplicáveis em `docs/mvp/`, bem como as decisões em `docs/adr/` e os modelos/contratos em `docs/arquitetura/`.
   - Em caso de divergência entre código existente e especificação funcional, a especificação prevalece — nunca altere requisitos silenciosamente para acomodar código legado.
   - Ao criar, alterar ou remover requisitos (`RF-*`, `RN-*`, `RNF-*`) em `docs/especificacao-funcional/`, mantenha o backlog em `docs/mvp/` sincronizado e rastreável (100% de cobertura de IDs).
   - Sempre referencie os identificadores relevantes (`RF-*`, `RN-*`, `RNF-*`, `EP-*`, `US-*`) em planos técnicos, ADRs e descrições de mudanças.

2. **Modularidade e Degradação Graciosa:**
   - Respeite o catálogo de módulos (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`, `MOD-CLIN`, `MOD-SERV`, `MOD-CONV`, `MOD-CRM`, `MOD-FIN`, `MOD-FISC`, `MOD-EST`, `MOD-PROT`, `MOD-PER`, `MOD-AUD`, `MOD-REL`, `MOD-MULTI`) e a matriz de dependências definida em `docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md`.
   - Integrações opcionais entre módulos devem degradar graciosamente quando o módulo alvo estiver desabilitado no *tenant* (*Feature Flags* / *Entitlements*).

3. **Segurança, Multi-Tenancy e Conformidade:**
   - Isolamento estrito por `tenant_id` (e `unit_id` quando `MOD-MULTI` ativo) em toda consulta e comando.
   - Autorização RBAC (*deny-by-default*) obrigatória no backend; a UI apenas reflete permissões para melhorar a UX.
   - Nunca exclua fisicamente registros com histórico clínico, fiscal ou financeiro (*soft delete* + trilha de auditoria imutável).
   - Trate dados de prontuário, anamnese e imagens clínicas como dados pessoais sensíveis de saúde (LGPD / sigilo odontológico).

4. **Fronteiras entre Componentes:**
   - Mantenha contratos explícitos entre `apps/*` e `services/*`.
   - Não vaze regras de negócio críticas, segredos ou validação fiscal/RBAC exclusivamente para o cliente.

## 4. Convenções de Trabalho para Agentes

- **Idioma:** Toda documentação de produto, explicações ao usuário e textos de interface devem ser escritos em **português brasileiro (pt-BR)**.
- **Alinhamento antes da execução:** Para alterações estruturais, novos módulos ou mudanças que cruzem vários documentos/componentes, apresente um plano conciso antes de editar arquivos.
- **Sem suposições silenciosas:** Não invente regras fiscais, regulatórias ou requisitos não documentados; sinalize lacunas e proponha alternativas claras.
- **Fluxo *Test-First* e Anti-Regressão (`ADR-0007`):** Para histórias de negócio, segurança, RLS, RBAC e degradação modular, escreva os testes derivados dos Critérios de Aceite antes da implementação da lógica (*Contract → Red → Green*) e nunca enfraqueça asserções de testes aprovados para forçar o verde.
- **Verificação obrigatória:** Ao modificar documentos ou código, execute as validações aplicáveis (para `docs/`, rode `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict`, que valida `docs/especificacao-funcional/`, `docs/mvp/`, `docs/arquitetura/`, `docs/adr/` e a sincronia completa de `docs/README.md`; em `apps/manager/`, rode `dart format --output=none --set-exit-if-changed .`, `flutter analyze` e `flutter test`; em `services/api/`, rode `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `cmd/openapi-gen --check`).
- **Uso de Skills:** Consulte as skills disponíveis em `.agents/skills/` sempre que a tarefa corresponder a um fluxo especializado (por exemplo, `especificacao-odontobit` para criar, revisar ou auditar documentação funcional).
