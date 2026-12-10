# Guia de Design de Skills — OdontoBit (Antigravity)

Referência técnica para projetar skills de alta confiabilidade em `.agents/skills/`, combinando as regras do Antigravity com as lições de engenharia de skills orientadas a evidência.

---

## 1. Anatomia e Descoberta no Antigravity

No monorepo OdontoBit, todas as skills do projeto vivem versionadas em `.agents/skills/<nome-da-skill>/` (descoberta hierárquica automática a partir da raiz do repositório):

```text
.agents/skills/<nome-kebab-case>/
├── SKILL.md           # Obrigatório: frontmatter YAML + fluxo enxuto (<= 300 linhas ideal)
├── references/        # Opcional: guias, templates, rubricas e checklists (1 nível de profundidade)
├── scripts/           # Opcional: automação determinística (Python 3.8+ stdlib pura)
├── tests/             # Recomendado sempre que houver scripts/: testes unittest do script
├── examples/          # Opcional: exemplos completos de entrada/saída
└── resources/         # Opcional: arquivos estáticos auxiliares
```

- **Precedência:** skills em `.agents/skills/` têm prioridade sobre configurações globais e built-ins. Evite colidir com nomes de skills nativas ou irmãs.
- **Regra de nome:** `name` no frontmatter **deve ser idêntico** ao nome do diretório (`a-z`, `0-9` e hífen simples, `<= 64` chars). Prefira o sufixo `-odontobit` para skills específicas do projeto.
- **Chaves permitidas no frontmatter:** apenas `name`, `description`, `license`, `allowed-tools`, `metadata` e `compatibility`. Chaves extras (`version`, `author`, etc.) quebram validadores.

---

## 2. Progressive Disclosure (Economia de Contexto)

O Antigravity carrega skills em 3 camadas para não poluir a janela de contexto:

| Camada | O que entra no contexto | Orçamento alvo |
| :--- | :--- | :--- |
| **1. Metadados** | Apenas `name` + `description` (sempre visíveis em toda conversa) | `<= 1024` chars (~80–140 palavras) |
| **2. Corpo (`SKILL.md`)** | Carregado somente quando a skill é ativada | Ideal `<= 300` linhas (teto rígido: `500`) |
| **3. Recursos (`references/`, `scripts/`)** | Lidos sob demanda (scripts podem rodar sem entrar no contexto) | Sem teto rígido; se `> 300` linhas, incluir `## Sumário` |

**Boas práticas de organização:**
- Mantenha `references/` com **no máximo 1 nível de profundidade** (ex.: `references/template-x.md`, não `references/a/b/x.md`).
- Todo arquivo em `references/` deve ser **explicitamente linkado** a partir de `SKILL.md` com indicação clara de **quando** lê-lo. Arquivo não linkado é peso morto.
- Para skills que cobrem múltiplos domínios (ex.: Go vs. Flutter), deixe o roteamento no `SKILL.md` e separe os detalhes em `references/go.md` e `references/flutter.md` para carregar apenas a variante aplicável.

---

## 3. Como Redigir a `description` (Superfície de Roteamento)

A `description` é o único sinal que o agente enxerga para decidir se ativa a skill.

1. **Inclua o que faz + gatilhos explícitos de quando usar:** modelos tendem a *sub-disparar* skills úteis se a descrição for tímida demais. Declare explicitamente contextos e sinônimos (*"Use sempre que o usuário pedir para..."*).
2. **Foque na intenção do usuário, não na mecânica interna:** escreva *"Use sempre que o usuário pedir para validar colisões entre fatias antes de codar"* em vez de *"Lê arquivos markdown com regex e monta dicionários"*.
3. **Delimite fronteiras contra skills irmãs:** se já existem `fatiamento-sprint-odontobit` (escrever fatias) e `prontidao-sprint-odontobit` (auditoria *read-only* Go/No-Go antes de codar), uma nova skill de implementação de código deve explicitar que atua **durante a codificação/PR** — nunca disputar o mesmo verbo/gatilho.
4. **Proibições de formato:** nunca use `<` ou `>` na `description` e mantenha o texto em `pt-BR`.

---

## 4. Estilo de Instruções e Níveis de Liberdade

- **Explique o porquê:** modelos modernos seguem melhor uma regra quando entendem a consequência de violá-la. Troque *"NUNCA EDITE ARQUIVOS"* por *"Esta auditoria é estritamente read-only: não edite arquivos durante o parecer para preservar a separação Autor ≠ Revisor e permitir que o usuário decida quais achados priorizar"*.
- **Calibre o grau de liberdade por risco:**
  - **Baixa liberdade (comando exato):** operações frágeis, validadores, comandos de build/test e formatos rígidos de saída (ex.: `python3 .agents/skills/.../validar_skill.py --all --strict`).
  - **Média liberdade (template/heurística):** relatórios, pareceres, checklists de auditoria.
  - **Alta liberdade (critério analítico):** investigação de bugs, revisão arquitetural, análise de trade-offs.
- **Não repita conhecimento genérico:** não ensine o agente a programar em Go/Flutter ou usar Git básico. Documente apenas procedimentos, invariantes e armadilhas **específicos do OdontoBit**.

---

## 5. Quando Extrair Lógica para `scripts/`

Crie um script Python em `scripts/` sempre que:
- A verificação exigir **100% de determinismo** (contar migrations `0000N`, detectar colisões de rotas/arquivos entre fatias, validar YAML/links/regex, checar cobertura de IDs).
- Nos testes da skill (Etapa 4), os subagentes acabarem escrevendo comandos parecidos repetidamente para coletar o mesmo dado.

**Padrão técnico de scripts no OdontoBit:**
- **Python 3.8+ stdlib puro** (evita exigir `pip install` e funciona dentro do sandbox padrão).
- **Saída clara e exit code determinístico:** `0` em sucesso, `1` em falha; suporte a `--strict` (e `--json` quando outro script/agente consumir o resultado).
- **Testes obrigatórios:** crie `tests/test_<script>.py` usando `unittest` + `tempfile.TemporaryDirectory` cobrindo casos válidos e regressões.

---

## 6. Alinhamento Obrigatório às Invariantes do OdontoBit

Toda skill criada para este monorepo deve respeitar `AGENTS.md`:
- **Spec-Driven (`AGENTS.md` §3):** `docs/` prevalece sobre código legado; nunca instrua o agente a alterar requisitos silenciosamente para acomodar erro de código.
- **Zero hardcode de país no núcleo (`ADR-0008`):** nunca assuma Brasil, `BRL`, `CPF`, `CRO` ou `CEP` como regra global fora de `MOD-LOC-BR`.
- **Segurança e *Principle of Lack of Surprise*:** skills nunca devem sugerir atalhos que enfraqueçam RLS, RBAC, `AllowInReadOnly`, guarda legal (sem `DELETE` físico) ou asserções de testes (`ADR-0007`).
- **Compatibilidade Antigravity:** nunca copie comandos específicos de outras CLIs (como flags externas não instaladas ou pastas `.claude/commands/`). Use `invoke_subagent`, `run_workflow`, `read_file`/`edit_file` e `.agents/skills/`.
