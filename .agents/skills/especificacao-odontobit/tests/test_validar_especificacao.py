#!/usr/bin/env python3
"""Testes automatizados para validar_especificacao.py."""

from __future__ import annotations

from contextlib import redirect_stderr, redirect_stdout
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

SCRIPT_DIR = Path(__file__).resolve().parent.parent / "scripts"
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import validar_especificacao as validator  # noqa: E402


def write_text(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def create_minimal_valid_repo(root: Path) -> None:
    """Cria uma árvore docs/ mínima e 100% válida (spec, mvp, arquitetura, adr, README)."""
    write_text(
        root / "docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md",
        """# Visão Geral

| Código | Módulo | Categoria |
| :--- | :--- | :--- |
| `MOD-CORE` | Núcleo | Obrigatório |
| `MOD-FIN` | Financeiro | Opcional |

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-MOD-001` | **Tenant:** isolamento multi-tenant. | Essencial |
| `RF-MOD-002` | **Módulos:** ativação/desativação dinâmica. | Essencial |

- **`RN-MOD-001`:** módulo desativado degrada graciosamente.

| ID | Requisito Não-Funcional | Critério de Aceite |
| :--- | :--- | :--- |
| `RNF-SEG-001` | **Isolamento:** RLS obrigatório (`ADR-0001`). | 100% isolado |
""",
    )

    write_text(
        root / "docs/mvp/README.md",
        """# MVP

- [Escopo](01-escopo.md)
""",
    )

    write_text(
        root / "docs/mvp/01-escopo.md",
        """# Escopo MVP

## `EP-01` Fundação

### `US-01-01` Provisionamento (`MOD-CORE`)

Cobre `RF-MOD-001..002`, `RN-MOD-001`, `RNF-SEG-001` conforme `ADR-0001`.
""",
    )

    write_text(
        root / "docs/adr/0001-arquitetura-inicial.md",
        """# ADR-0001 — Arquitetura Inicial

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001..002`, `RNF-SEG-001`, `MOD-CORE`, `EP-01`, `US-01-01`

## Contexto
Contexto arquitetural.

## Decisão
Decisão tomada.

## Alternativas Consideradas
- **Opção A:** descartada.

## Consequências
Impactos esperados.
""",
    )

    write_text(
        root / "docs/arquitetura/modelo-de-dados-mvp.md",
        """# Modelagem de Dados do MVP

Baseado na [Especificação](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md),
no [MVP](../mvp/01-escopo.md) e no [ADR-0001](../adr/0001-arquitetura-inicial.md).

Atende `RF-MOD-001..002`, `RN-MOD-001`, `RNF-SEG-001`, `MOD-CORE`, `EP-01`, `US-01-01` e `ADR-0001`.
""",
    )

    write_text(
        root / "docs/README.md",
        """# Documentação

- [Visão Geral](especificacao-funcional/01-visao-geral-e-arquitetura-modular.md)
- [Índice MVP](mvp/README.md)
- [Escopo MVP](mvp/01-escopo.md)

## Arquitetura Técnica e ADRs

| # | Documento | Escopo |
| :-: | :--- | :--- |
| — | [Modelagem](arquitetura/modelo-de-dados-mvp.md) | DER |
| `0001` | [ADR-0001: Arquitetura Inicial](adr/0001-arquitetura-inicial.md) | Base |
""",
    )


def make_adr(
    num: str,
    title: str = "Decisão",
    status: str = "Aceito",
    data: str = "2026-12-04",
    reqs: str = "`RF-MOD-001`",
) -> str:
    return f"""# ADR-{num} — {title}

- **Status:** {status}
- **Data:** {data}
- **Requisitos Relacionados:** {reqs}

## Contexto
C

## Decisão
D

## Alternativas Consideradas
A

## Consequências
K
"""


class ValidarEspecificacaoTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmpdir = tempfile.TemporaryDirectory()
        self.root = Path(self._tmpdir.name)
        create_minimal_valid_repo(self.root)

    def tearDown(self) -> None:
        self._tmpdir.cleanup()

    def test_valid_minimal_repo_passes_without_errors_or_warnings(self) -> None:
        errors, warnings, counts = validator.validate(self.root)
        self.assertEqual(errors, [])
        self.assertEqual(warnings, [])
        self.assertEqual(counts.get("adr_files"), 1)
        self.assertEqual(counts.get("arch_files"), 1)
        self.assertEqual(counts.get("covered_reqs"), 4)

    def test_adr_missing_metadata_and_sections_are_blocking_errors(self) -> None:
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            """# ADR-0001 — Arquitetura Inicial

## Contexto
Sem metadados e sem demais seções obrigatórias.
""",
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        for item in (
            "Status",
            "Data",
            "Requisitos Relacionados",
            "Decisão",
            "Alternativas Consideradas",
            "Consequências",
        ):
            self.assertIn(item, joined)

    def test_adr_invalid_status_date_and_empty_related_ids_are_errors(self) -> None:
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            make_adr(
                "0001",
                status="Em Revisão",
                data="2026-02-30",
                reqs="TBD (nenhum ainda)",
            ),
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        self.assertIn("Status inválido", joined)
        self.assertIn("Data inválida", joined)
        self.assertIn("Requisitos Relacionados", joined)

    def test_adr_superseded_status_variants_and_self_supersede(self) -> None:
        # Cria ADR-0002 válido e lista no README
        write_text(
            self.root / "docs/adr/0002-nova-decisao.md",
            make_adr("0002", title="Nova Decisão"),
        )
        write_text(
            self.root / "docs/README.md",
            (self.root / "docs/README.md").read_text(encoding="utf-8")
            + "| `0002` | [ADR-0002: Nova Decisão](adr/0002-nova-decisao.md) | Nova |\n",
        )

        # 1. Alvo inexistente -> erro
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            make_adr("0001", status="Substituído por ADR-0099"),
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(any("ADR-0099" in err for err in errors), errors)

        # 2. Auto-substituição -> erro
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            make_adr("0001", status="Substituído por ADR-0001"),
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("substituir a si mesmo" in err for err in errors), errors
        )

        # 3. Formatos válidos: texto puro, backticks e link Markdown
        for valid_status in (
            "Substituído por ADR-0002",
            "Substituído por `ADR-0002`",
            "Substituído por [ADR-0002](0002-nova-decisao.md)",
        ):
            write_text(
                self.root / "docs/adr/0001-arquitetura-inicial.md",
                make_adr("0001", status=valid_status),
            )
            errors, warnings, _ = validator.validate(self.root)
            self.assertEqual(errors, [], f"Falhou para status: {valid_status}")
            self.assertEqual(warnings, [], f"Avisos para status: {valid_status}")

    def test_adr_filename_pattern_and_h1_rules(self) -> None:
        # Nome de arquivo fora do padrão
        write_text(
            self.root / "docs/adr/0002_Invalido.md",
            make_adr("0002", title="Nome Ruim"),
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("0002_Invalido.md" in err and "NNNN-slug.md" in err for err in errors),
            errors,
        )
        (self.root / "docs/adr/0002_Invalido.md").unlink()

        # Divergência entre arquivo e H1
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            make_adr("0002", title="Número Trocado"),
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("0001" in err and "ADR-0002" in err for err in errors), errors
        )

        # Primeiro H1 fora do padrão seguido de H1 válido abaixo não deve mascarar erro
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            """# Decisão de Banco

# ADR-0001 — Título Escondido Abaixo

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`

## Contexto
C

## Decisão
D

## Alternativas Consideradas
A

## Consequências
K
""",
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("cabeçalho H1" in err for err in errors),
            f"Esperava erro no primeiro H1 inválido, obtido: {errors}",
        )

    def test_adr_duplicate_number_is_error_and_gap_is_warning(self) -> None:
        write_text(
            self.root / "docs/adr/0001-duplicado.md",
            make_adr("0001", title="Duplicado", status="Proposto"),
        )
        write_text(
            self.root / "docs/adr/0003-terceiro.md",
            make_adr("0003", title="Terceiro"),
        )
        errors, warnings, _ = validator.validate(self.root)
        self.assertTrue(
            any("duplicado" in err.lower() and "ADR-0001" in err for err in errors),
            errors,
        )
        self.assertTrue(any("ADR-0002" in warn for warn in warnings), warnings)

    def test_compact_and_inverted_requirement_ranges(self) -> None:
        # Intervalo compacto com alvo inexistente (RF-MOD-003 não existe) + invertido
        write_text(
            self.root / "docs/arquitetura/modelo-de-dados-mvp.md",
            """# Modelagem de Dados

Intervalo compacto com furo: `RF-MOD-001..003`.
Intervalo invertido compacto: `RF-MOD-002..001`.
Intervalo invertido textual: `RF-MOD-002` a `RF-MOD-001`.
""",
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        self.assertIn("RF-MOD-003", joined)
        self.assertIn("RF-MOD-002..001", joined)
        self.assertIn("RF-MOD-002` a `RF-MOD-001", joined)

    def test_code_fences_are_ignored_in_adrs_links_and_cross_refs(self) -> None:
        # Snippets com IDs fictícios e links fictícios dentro de code fences não geram falso positivo
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            """# ADR-0001 — Arquitetura Inicial

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`

## Contexto
Exemplo de snippet:

```markdown
# ADR-9999 — Exemplo
`RF-FAKE-999`, `MOD-FAKE`, `EP-99`, `US-99-01`, `ADR-9999`
[quebrado](../nao-existe.md)
```

## Decisão
D

## Alternativas Consideradas
A

## Consequências
K
""",
        )
        errors, warnings, _ = validator.validate(self.root)
        self.assertEqual(errors, [])
        self.assertEqual(warnings, [])

        # Mas seções obrigatórias apenas dentro de code fence NÃO satisfazem o template
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            """# ADR-0001 — Arquitetura Inicial

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`

## Contexto
```markdown
## Decisão
## Alternativas Consideradas
## Consequências
```
""",
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        for sec in ("Decisão", "Alternativas Consideradas", "Consequências"):
            self.assertIn(sec, joined)

    def test_adr_unknown_cross_references_are_errors(self) -> None:
        write_text(
            self.root / "docs/adr/0001-arquitetura-inicial.md",
            """# ADR-0001 — Arquitetura Inicial

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-999`, `MOD-FAKE`, `EP-99`, `US-99-01`, `ADR-0042`

## Contexto
Veja [quebrado](../arquitetura/inexistente.md).

## Decisão
D

## Alternativas Consideradas
A

## Consequências
K
""",
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        for token in (
            "RF-MOD-999",
            "MOD-FAKE",
            "EP-99",
            "US-99-01",
            "ADR-0042",
            "inexistente.md",
        ):
            self.assertIn(token, joined)

    def test_arquitetura_unknown_cross_references_and_broken_links_are_errors(self) -> None:
        write_text(
            self.root / "docs/arquitetura/modelo-de-dados-mvp.md",
            """# Modelagem de Dados

Referências inválidas: `RF-MOD-999`, `MOD-NOPE`, `EP-88`, `US-88-01`, `ADR-0077`.
Link quebrado: [ADR Quebrado](../adr/0077-nao-existe.md).
""",
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        for token in (
            "RF-MOD-999",
            "MOD-NOPE",
            "EP-88",
            "US-88-01",
            "ADR-0077",
            "0077-nao-existe.md",
        ):
            self.assertIn(token, joined)

    def test_unknown_adr_mentions_in_mvp_spec_and_readme_are_errors(self) -> None:
        write_text(
            self.root / "docs/mvp/01-escopo.md",
            """# Escopo MVP

## `EP-01` Fundação

### `US-01-01` Provisionamento (`MOD-CORE`)

Cobre `RF-MOD-001..002`, `RN-MOD-001`, `RNF-SEG-001` conforme `ADR-0091`.
""",
        )
        spec_path = (
            self.root
            / "docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md"
        )
        write_text(
            spec_path,
            spec_path.read_text(encoding="utf-8") + "\nVer também `ADR-0092`.\n",
        )
        readme_path = self.root / "docs/README.md"
        write_text(
            readme_path,
            readme_path.read_text(encoding="utf-8") + "\nReferência órfã: `ADR-0093`.\n",
        )

        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("ADR-0091" in err and "docs/mvp/01-escopo.md" in err for err in errors),
            errors,
        )
        self.assertTrue(
            any(
                "ADR-0092" in err and "docs/especificacao-funcional/" in err
                for err in errors
            ),
            errors,
        )
        self.assertTrue(
            any("ADR-0093" in err and "docs/README.md" in err for err in errors),
            errors,
        )

    def test_relative_links_are_validated_in_spec_mvp_and_adr_readme(self) -> None:
        spec_path = (
            self.root
            / "docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md"
        )
        write_text(
            spec_path,
            spec_path.read_text(encoding="utf-8") + "\nVeja [quebrado](../adr/nao-existe.md).\n",
        )
        mvp_path = self.root / "docs/mvp/01-escopo.md"
        write_text(
            mvp_path,
            mvp_path.read_text(encoding="utf-8") + "\nVeja [quebrado](../arquitetura/sumiu.md).\n",
        )
        write_text(
            self.root / "docs/adr/README.md",
            "# Índice de ADRs\n\nReferência `RF-MOD-999` e [quebrado](9999-sumiu.md).\n",
        )

        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        self.assertIn("nao-existe.md", joined)
        self.assertIn("sumiu.md", joined)
        self.assertIn("RF-MOD-999", joined)
        self.assertIn("9999-sumiu.md", joined)

    def test_readme_relative_md_links_outside_standard_subdirs_are_validated(
        self,
    ) -> None:
        readme_path = self.root / "docs/README.md"
        write_text(
            readme_path,
            readme_path.read_text(encoding="utf-8")
            + "\n- [Guia Extra](guia-extra.md)\n- [Fora](../NAO_EXISTE.md)\n",
        )
        errors, _, _ = validator.validate(self.root)
        joined = "\n".join(errors)
        self.assertIn("guia-extra.md", joined)
        self.assertIn("../NAO_EXISTE.md", joined)

    def test_inline_triple_backtick_does_not_open_code_fence(self) -> None:
        lines = [
            "```inline``` texto normal",
            "Linha seguinte ainda fora de bloco: `RF-FAKE-999`",
            "~~~`tilde-com-backtick`",
            "Dentro do bloco tilde: `RF-FAKE-888`",
            "~~~",
        ]
        non_code = list(validator.iter_non_code_lines(lines))
        self.assertEqual(
            [lineno for lineno, _ in non_code],
            [1, 2],
        )

        # Integração: linha iniciando com ```inline``` não pode esconder erro abaixo
        write_text(
            self.root / "docs/arquitetura/modelo-de-dados-mvp.md",
            """# Modelagem de Dados

```inline``` exemplo de código inline no início da linha.
Referência inválida logo abaixo: `RF-MOD-999`.
""",
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("RF-MOD-999" in err for err in errors),
            f"Esperava erro para RF-MOD-999 após ```inline```, obtido: {errors}",
        )

    def test_readme_sync_for_adr_and_arquitetura(self) -> None:
        write_text(
            self.root / "docs/adr/0002-nao-listado.md",
            make_adr("0002", title="Não Listado"),
        )
        write_text(
            self.root / "docs/arquitetura/contratos-api-mvp.md",
            "# Contratos API\n\nCobre `RF-MOD-001` e `ADR-0001`.\n",
        )
        write_text(
            self.root / "docs/README.md",
            """# Documentação

- [Visão Geral](especificacao-funcional/01-visao-geral-e-arquitetura-modular.md)
- [Índice MVP](mvp/README.md)
- [Escopo MVP](mvp/01-escopo.md)

## Arquitetura Técnica e ADRs

| # | Documento | Escopo |
| :-: | :--- | :--- |
| — | [Modelagem](arquitetura/modelo-de-dados-mvp.md) | DER |
| — | [Fantasma](arquitetura/fantasma.md) | Quebrado |
| `0001` | [ADR-0001: Arquitetura Inicial](adr/0001-arquitetura-inicial.md) | Base |
| `0009` | [ADR-0009: Fantasma](adr/0009-fantasma.md) | Quebrado |
""",
        )
        errors, warnings, _ = validator.validate(self.root)
        joined_warnings = "\n".join(warnings)
        joined_errors = "\n".join(errors)

        self.assertIn("adr/0002-nao-listado.md", joined_warnings)
        self.assertIn("arquitetura/contratos-api-mvp.md", joined_warnings)
        self.assertIn("arquitetura/fantasma.md", joined_errors)
        self.assertIn("adr/0009-fantasma.md", joined_errors)

    def test_readme_adr_table_label_and_column_mismatch_without_backticks(self) -> None:
        write_text(
            self.root / "docs/adr/0002-segundo.md",
            make_adr("0002", title="Segundo"),
        )
        write_text(
            self.root / "docs/README.md",
            """# Documentação

- [Visão Geral](especificacao-funcional/01-visao-geral-e-arquitetura-modular.md)
- [Índice MVP](mvp/README.md)
- [Escopo MVP](mvp/01-escopo.md)

## Arquitetura Técnica e ADRs

| # | Documento | Escopo |
| :-: | :--- | :--- |
| — | [Modelagem](arquitetura/modelo-de-dados-mvp.md) | DER |
| 0002 | [ADR-0001: Inicial](adr/0001-arquitetura-inicial.md) e [ADR-0001: Errado](adr/0002-segundo.md) | Base |
""",
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(
            any("coluna" in err and "0002" in err and "0001" in err for err in errors),
            errors,
        )
        self.assertTrue(
            any("rótulo 'ADR-0001'" in err and "0002-segundo.md" in err for err in errors),
            errors,
        )

    def test_cli_main_exit_codes_and_strict_mode(self) -> None:
        def run_cli(*cli_args: str) -> tuple[int, str]:
            buf = io.StringIO()
            with patch.object(sys, "argv", ["validar_especificacao.py", *cli_args]):
                with redirect_stdout(buf), redirect_stderr(buf):
                    code = validator.main()
            return code, buf.getvalue()

        # 1. Sem erros e sem avisos -> 0
        code, out = run_cli("--root", str(self.root), "--strict")
        self.assertEqual(code, 0, out)

        # 2. Com aviso (ADR não listado no README) -> 0 sem --strict, 1 com --strict
        write_text(
            self.root / "docs/adr/0002-extra.md",
            make_adr("0002", title="Extra"),
        )
        code_relaxed, out_relaxed = run_cli("--root", str(self.root))
        self.assertEqual(code_relaxed, 0, out_relaxed)
        self.assertIn("Avisos", out_relaxed)

        code_strict, out_strict = run_cli("--root", str(self.root), "--strict")
        self.assertEqual(code_strict, 1, out_strict)

        # 3. Com erro -> 1 mesmo sem --strict
        write_text(
            self.root / "docs/adr/0002-extra.md",
            make_adr("0002", status="Invalido"),
        )
        code_err, out_err = run_cli("--root", str(self.root))
        self.assertEqual(code_err, 1, out_err)
        self.assertIn("Erros", out_err)

    def test_country_localization_module_codes(self) -> None:
        doc01 = self.root / "docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md"
        doc01.write_text(
            doc01.read_text(encoding="utf-8").replace(
                "| `MOD-FIN` | Financeiro | Opcional |",
                "| `MOD-FIN` | Financeiro | Opcional |\n| `MOD-LOC-BR` | Localização Brasil (família `MOD-LOC-<ISO>`) | Opcional |",
            ),
            encoding="utf-8",
        )
        adr01 = self.root / "docs/adr/0001-arquitetura-inicial.md"
        adr01.write_text(
            adr01.read_text(encoding="utf-8").replace(
                "`MOD-CORE`, `EP-01`",
                "`MOD-CORE`, `MOD-LOC-BR`, `EP-01`",
            ),
            encoding="utf-8",
        )
        errors, warnings, _ = validator.validate(self.root)
        self.assertEqual(errors, [])
        self.assertEqual(warnings, [])

        # Código de localização não cadastrado no catálogo deve falhar
        adr01.write_text(
            adr01.read_text(encoding="utf-8").replace("`MOD-LOC-BR`", "`MOD-LOC-XX`"),
            encoding="utf-8",
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(any("MOD-LOC-XX" in err for err in errors), errors)

        # Sufixo extra indevido em código de localização também deve falhar inteiro
        adr01.write_text(
            adr01.read_text(encoding="utf-8").replace("`MOD-LOC-XX`", "`MOD-LOC-BR-EXTRA`"),
            encoding="utf-8",
        )
        errors, _, _ = validator.validate(self.root)
        self.assertTrue(any("MOD-LOC-BR-EXTRA" in err for err in errors), errors)

    def _setup_valid_sprints(self) -> Path:
        write_text(
            self.root / "docs/README.md",
            (self.root / "docs/README.md").read_text(encoding="utf-8")
            + "- [Sprints](sprints/README.md)\n",
        )
        write_text(
            self.root / "docs/sprints/README.md",
            "# Sprints\n\n- [Sprint 1](sprint-01/README.md)\n",
        )
        write_text(
            self.root / "docs/sprints/_template-fatia.md",
            """# `<US-XX-YYa>` — Template

Placeholders não devem disparar erro: `RF-FAKE-999`, `MOD-FAKE`, `US-99-99`.
Link válido: [Guia](README.md).
""",
        )
        write_text(
            self.root / "docs/sprints/sprint-01/README.md",
            "# Sprint 1\n\n- [Fatia 01](01-US-01-01a-provisionamento-base.md)\n",
        )
        slice_path = (
            self.root / "docs/sprints/sprint-01/01-US-01-01a-provisionamento-base.md"
        )
        write_text(
            slice_path,
            """# `US-01-01a` — Provisionamento Base

- **Fatia:** `US-01-01a` (`US-01-01`, `EP-01`, `MOD-CORE`)
- **Rastreabilidade:** `RF-MOD-001`, `RN-MOD-001`, `RNF-SEG-001`, `ADR-0001`

## 1. Objetivo
Entregar base de provisionamento.

## 2. Regras de Negócio e Invariantes
- Isolamento (`RNF-SEG-001`).

## 3. Casos de Borda Obrigatórios
1. Tenant inexistente → `CA-02`.

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Provisionamento base
  Como operador SaaS
  Quero provisionar um tenant
  Para isolar os dados da clínica

  Regra: Isolamento inicial

    @integration-db @security
    Cenário: CA-01 — Provisionamento cria tenant isolado
      Dado um PostgreSQL real
      Quando provisiono o tenant "t1"
      Então o tenant "t1" deve existir isolado por RLS

    @unit
    Esquema do Cenário: CA-02 — Validação de entradas de provisionamento
      Dado um payload de provisionamento
      Quando envio código "<codigo>"
      Então o resultado deve ser "<status>"

      Exemplos:
        | codigo | status |
        | ok     | valido |
        | vazio  | erro   |
```

## 5. Definition of Done (DoD) e Evidência do Agente
- [ ] Testes `CA-01..CA-02` verdes.

## 6. Checklist de Validação Humana (HITL)
- [ ] Conferir diff de contrato.
""",
        )
        return slice_path

    def test_valid_sprints_structure_passes_without_errors_or_warnings(self) -> None:
        self._setup_valid_sprints()
        errors, warnings, counts = validator.validate(self.root)
        self.assertEqual(errors, [])
        self.assertEqual(warnings, [])
        self.assertEqual(counts.get("sprints"), 1)
        self.assertEqual(counts.get("sprint_slices"), 1)
        self.assertEqual(counts.get("gherkin_scenarios"), 2)

    def test_sprint_slice_invalid_filename_missing_sections_and_unknown_refs(self) -> None:
        self._setup_valid_sprints()
        bad_slice = self.root / "docs/sprints/sprint-01/bad_slice_name.md"
        write_text(
            bad_slice,
            """# Fatia Quebrada

Referências inválidas: `RF-MOD-999`, `MOD-NOPE`, `ADR-0099`.

## 1. Objetivo
Sem as outras 5 seções nem Gherkin.
""",
        )
        # Also test valid filename shape with nonexistent parent US-99-99
        orphan_us = self.root / "docs/sprints/sprint-01/02-US-99-99a-orfa.md"
        write_text(
            orphan_us,
            (
                self.root
                / "docs/sprints/sprint-01/01-US-01-01a-provisionamento-base.md"
            ).read_text(encoding="utf-8"),
        )
        errors, warnings, _ = validator.validate(self.root)
        joined_errors = "\n".join(errors)
        joined_warnings = "\n".join(warnings)
        self.assertIn("nome de fatia fora do padrão", joined_errors)
        self.assertIn("RF-MOD-999", joined_errors)
        self.assertIn("MOD-NOPE", joined_errors)
        self.assertIn("ADR-0099", joined_errors)
        self.assertIn("seção(ões) obrigatória(s) de fatia ausente(s)", joined_errors)
        self.assertIn("nenhum bloco ```gherkin", joined_errors)
        self.assertIn("história-mãe inexistente 'US-99-99'", joined_errors)
        self.assertIn("bad_slice_name.md", joined_warnings)

    def test_sprint_gherkin_atomicity_tags_ca_ids_and_examples_validation(self) -> None:
        slice_path = self._setup_valid_sprints()
        write_text(
            slice_path,
            """# `US-01-01a` — Gherkin com Múltiplas Violações

## 1. Objetivo
O

## 2. Regras de Negócio e Invariantes
R

## 3. Casos de Borda Obrigatórios
B

## 4. Critérios de Aceite (Gherkin)

```gherkin
Funcionalidade: Violações
  @security @tag-invalida
  Cenário: CA-01 — Cenário sem tag de camada e não atômico
    Dado estado inicial
    Quando executo ação 1
    Então vejo resultado 1
    Quando executo ação 2
    Então vejo resultado 2
    Mas quando tento de novo
    Então falha

  @unit
  Cenário: CA-01 — ID duplicado
    Dado estado
    Quando ação
    Então resultado

  @unit
  Cenário: Sem prefixo CA
    Dado estado
    Quando ação
    Então resultado

  @unit
  Esquema do Cenário: CA-03 — Esquema sem exemplos e com lacuna CA-02
    Dado estado
    Quando ação "<x>"
    Então resultado
```

## 5. Definition of Done (DoD) e Evidência do Agente
D

## 6. Checklist de Validação Humana (HITL)
H
""",
        )
        errors, warnings, _ = validator.validate(self.root)
        joined_errors = "\n".join(errors)
        joined_warnings = "\n".join(warnings)
        self.assertIn("# language: pt", joined_errors)
        self.assertIn("tag Gherkin desconhecida '@tag-invalida'", joined_errors)
        self.assertIn("ao menos uma tag de camada", joined_errors)
        self.assertIn("cenário não atômico", joined_errors)
        self.assertIn("Mas quando", joined_errors)
        self.assertIn("identificador Gherkin duplicado 'CA-01'", joined_errors)
        self.assertIn("deve iniciar com ID 'CA-NN — <descrição>'", joined_errors)
        self.assertIn("deve possuir seção 'Exemplos:'", joined_errors)
        self.assertIn("faltando CA-02", joined_warnings)

    def test_sprint_invalid_subdir_and_gherkin_tag_scope_isolation(self) -> None:
        slice_path = self._setup_valid_sprints()
        # Subdiretório fora do padrão sprint-NN deve gerar erro em vez de ser ignorado
        (self.root / "docs/sprints/sprint-1").mkdir(parents=True, exist_ok=True)

        # Tags em Exemplos: e em Regra: anterior não podem vazar para o próximo cenário/funcionalidade
        write_text(
            slice_path,
            """# `US-01-01a` — Isolamento de Tags Gherkin

## 1. Objetivo
O

## 2. Regras de Negócio e Invariantes
R

## 3. Casos de Borda Obrigatórios
B

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Primeira funcionalidade

  Regra: Regra sem tag para testar vazamento via Exemplos

    @unit
    Esquema do Cenário: CA-01 — Esquema com tag no bloco de exemplos
      Dado entrada "<x>"
      Quando processo "<x>"
      Então resultado "<y>"

      @http-contract
      Exemplos:
        | x | y |
        | a | b |

    Cenário: CA-02 — Não deve herdar tag dos Exemplos anteriores
      Dado estado limpo
      Quando executo ação
      Então deve falhar por falta de tag de camada

  @unit
  Regra: Regra com tag de camada

    Cenário: CA-03 — Herda tag da regra
      Dado estado
      Quando executo
      Então ok

Funcionalidade: Segunda funcionalidade sem tag de camada

  Cenário: CA-04 — Não deve herdar tag da Regra da funcionalidade anterior
    Dado estado limpo
    Quando executo ação
    Então deve falhar por falta de tag de camada
```

## 5. Definition of Done (DoD) e Evidência do Agente
D

## 6. Checklist de Validação Humana (HITL)
H
""",
        )
        errors, _, _ = validator.validate(self.root)
        joined_errors = "\n".join(errors)
        self.assertIn("docs/sprints/sprint-1", joined_errors)
        self.assertIn("subdiretório de sprint fora do padrão 'sprint-NN'", joined_errors)
        self.assertTrue(
            any("CA-02" in err and "ao menos uma tag de camada" in err for err in errors),
            errors,
        )
        self.assertTrue(
            any("CA-04" in err and "ao menos uma tag de camada" in err for err in errors),
            errors,
        )
        self.assertFalse(
            any("CA-01" in err or "CA-03" in err for err in errors),
            errors,
        )


if __name__ == "__main__":
    unittest.main()
