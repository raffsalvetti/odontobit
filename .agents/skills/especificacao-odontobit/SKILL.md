---
name: especificacao-odontobit
description: >-
  Apoia a criação, expansão, revisão e auditoria da documentação funcional e
  arquitetural do OdontoBit em docs/. Use sempre que o usuário pedir para
  redigir novos requisitos (RF/RN/RNF), revisar consistência entre documentos,
  evoluir módulos (MOD-*), criar ADRs ou auditar lacunas na especificação.
---

# Especificação e Revisão Documental — OdontoBit

Use esta skill para manter `docs/` coerente, rastreável e pronta para orientar a implementação em `apps/` e `services/`.

## 1. Quando carregar referências auxiliares

- Antes de criar ou alterar requisitos, consulte [convencoes-e-prefixos.md](./references/convencoes-e-prefixos.md) para verificar o mapa de documentos, catálogo oficial de módulos (`MOD-*`), prefixos de IDs (`RF-*`, `RN-*`, `RNF-*`) e templates padrão.
- Consulte sempre `docs/README.md` e `docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md` quando a mudança envolver novos módulos, dependências entre módulos ou impactos em planos comerciais.

## 2. Fluxo para Criar ou Expandir Documentação

1. **Localizar o domínio correto:** identifique qual documento em `docs/especificacao-funcional/` (ou novo documento em `docs/`) é o dono da responsabilidade. Evite duplicar o mesmo requisito em dois arquivos — use referências cruzadas explícitas pelo ID (ex.: *"conforme `RF-IMG-007`"*).
2. **Checar dependências e degradação graciosa:** se o novo requisito integrar dois módulos (`MOD-*`), documente explicitamente:
   - Se a dependência é **obrigatória** ou **opcional**;
   - Como o módulo se comporta quando o módulo integrado está **desativado** no tenant;
   - Se o grafo e a matriz em `01-visao-geral-e-arquitetura-modular.md` precisam ser atualizados.
3. **Alocar IDs sem colisão:** rode o validador (Seção 4) ou verifique os prefixos existentes em [convencoes-e-prefixos.md](./references/convencoes-e-prefixos.md) antes de atribuir novos números `RF-*`, `RN-*` ou `RNF-*`.
4. **Escrever com critério testável:**
   - **RF** (tabela 3 colunas): `| \`RF-XXX-NNN\` | **Título Curto:** descrição objetiva e verificável. | Essencial/Importante/Desejável |`
   - **RN** (lista): `- **\`RN-XXX-NNN\`:** restrição, cálculo, invariante ou comportamento obrigatório.`
   - **RNF** (tabela 3 colunas): inclua sempre meta mensurável / critério de aceite na 3ª coluna.
5. **Considerar impactos transversais:** avalie se a mudança exige novas permissões RBAC (`MOD-CORE`), eventos de auditoria (`MOD-AUD`), adequação LGPD/CFO/TISS/ANVISA ou novos relatórios (`MOD-REL`).
6. **Atualizar índice:** se criar ou renomear um documento em `docs/`, atualize `docs/README.md`.

## 3. Fluxo para Revisar ou Auditar Documentação

Ao revisar um ou mais arquivos de `docs/`, produza o parecer organizado nesta ordem:

1. **Validação estrutural automatizada:** execute o script de validação (Seção 4) e reporte primeiro qualquer erro objetivo (IDs duplicados, lacunas de numeração, códigos `MOD-*` inválidos, metadados/seções/status de ADRs fora do padrão em `docs/adr/`, estrutura/Gherkin fora do padrão em `docs/sprints/`, referências cruzadas órfãs em `docs/mvp/`, `docs/arquitetura/`, `docs/adr/` ou `docs/sprints/`, e links quebrados ou fora de sincronia em `docs/README.md`).
2. **Coerência arquitetural e modular:** verifique aderência à matriz de dependências e à degradação graciosa em `01-visao-geral-e-arquitetura-modular.md`.
3. **Cobertura de regras de negócio e casos de borda:** aponte requisitos sem `RN-*` para estados inválidos, concorrência, cancelamento/estorno, multi-tenancy, offline ou conformidade regulatória brasileira.
4. **Ambiguidades para decisão:** liste perguntas objetivas para o autor antes de reescrever regras de negócio por conta própria.

## 4. Validação Obrigatória (Script Auxiliar)

Sempre execute o script [validar_especificacao.py](./scripts/validar_especificacao.py) a partir da raiz do repositório após qualquer alteração em `docs/` (ou no início de uma auditoria):

```bash
python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py
```

- **Saída `0`:** sem erros estruturais bloqueantes (avalie eventuais avisos exibidos).
- **Saída `1`:** corrija ou reporte explicitamente os erros encontrados (como colisões de IDs, códigos `MOD-*` desconhecidos, prioridades fora do padrão MoSCoW, metadados/seções faltantes em ADRs, estrutura/Gherkin fora do padrão em `docs/sprints/`, referências cruzadas órfãs em `docs/mvp/`, `docs/arquitetura/`, `docs/adr/` ou `docs/sprints/`, ou links quebrados/divergentes em `docs/README.md`).
- Para tratar avisos também como falha, use `--strict`.
- Ao alterar o próprio validador, execute também sua suíte de testes: `python3 -B -m unittest discover -s .agents/skills/especificacao-odontobit/tests -p "test_*.py" -v`.
