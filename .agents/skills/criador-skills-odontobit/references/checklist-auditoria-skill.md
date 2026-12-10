# Checklist de Auditoria Final de Skill (Gate Pré-Commit)

Use este checklist ao encerrar a criação ou evolução de qualquer skill em `.agents/skills/<nome>/`.

---

## 1. Gate Determinístico (Bloqueante)

- [ ] `python3 .agents/skills/criador-skills-odontobit/scripts/validar_skill.py --all --strict` retornou **`[OK]`** (`exit 0`, zero erros e zero avisos).
- [ ] Se a skill possui scripts em `scripts/`, todos possuem testes em `tests/test_*.py` passando com `python3 -B -m unittest discover -s .agents/skills/<nome>/tests -p "test_*.py" -v`.
- [ ] Scripts usam apenas **Python 3.8+ stdlib** (ou ferramentas já presentes no repositório, sem novas dependências não justificadas).
- [ ] Nenhum artefato temporário de eval (`evals/`, `iteration-*`, `feedback.json`) foi deixado dentro do repositório Git.

---

## 2. Fronteira, Roteamento e Progressive Disclosure

- [ ] O `name` é idêntico ao diretório e segue padrão `kebab-case` do projeto.
- [ ] A `description` declara claramente **o que a skill faz** e **quando acioná-la** (*"Use sempre que..."*), sem ultrapassar 1024 caracteres.
- [ ] Não há disputa ambígua de escopo com outras skills em `.agents/skills/` (especificação vs. fatiamento vs. prontidão vs. implementação vs. criação de skills).
- [ ] `SKILL.md` está enxuto (`<= 300` linhas ideal; nunca `> 500`), com detalhes pesados delegados a `references/` (máximo 1 nível de profundidade, todos linkados com indicação de quando carregar).
- [ ] Instruções explicam o **porquê** das restrições críticas em vez de depender de regras opacas.

---

## 3. Segurança e Aderência ao OdontoBit (`AGENTS.md`)

- [ ] Se a skill é de auditoria/validação, o modo ***read-only*** está explícito (sem editar código ou docs durante o parecer).
- [ ] Não há violação das invariantes de `AGENTS.md` §4 (zero hardcode de país no núcleo fora de `MOD-LOC-BR`, guarda legal, `ADR-0007`, `AllowInReadOnly`, `If-Match`/concorrência).
- [ ] Nenhum comando ou convenção incompatível com o Antigravity foi copiado sem adaptação.
- [ ] *Principle of Lack of Surprise:* todas as ações executadas pela skill (especialmente scripts e comandos de escrita) correspondem transparentemente ao que a `description` promete.

---

## 4. Evidência de Qualidade (Quando Evals Aplicados)

- [ ] A skill foi testada em ao menos 2 prompts realistas contra baseline (`without_skill` ou `old_skill`).
- [ ] Asserções objetivas foram verificadas por evidência concreta (sem falsos positivos triviais).
- [ ] Melhorias aplicadas após o feedback humano foram **generalizadas** (sem remendos específicos apenas para os exemplos de teste).
- [ ] Veredito final registrado: **`APROVADA`** (pronta para commit em `.agents/skills/`) ou **`AJUSTAR`** (listar pendências objetivas).
