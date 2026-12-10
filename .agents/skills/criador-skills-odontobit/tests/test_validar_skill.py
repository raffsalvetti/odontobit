#!/usr/bin/env python3
"""Testes unitários para validar_skill.py."""

from __future__ import annotations

from contextlib import redirect_stdout
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest

SCRIPT_DIR = Path(__file__).resolve().parent.parent / "scripts"
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import validar_skill as validator  # noqa: E402


def write_text(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def create_valid_skill(skills_root: Path, name: str = "minha-skill-teste") -> Path:
    skill_dir = skills_root / name
    write_text(
        skill_dir / "SKILL.md",
        f"""---
name: {name}
description: >-
  Executa revisão técnica estruturada de contratos da API do OdontoBit.
  Use sempre que o usuário pedir para revisar contratos OpenAPI ou endpoints.
---

# Minha Skill de Teste

Consulte [guia.md](./references/guia.md) antes de iniciar.

## Fluxo

1. Execute [helper.py](./scripts/helper.py).
2. Entregue o parecer final.
""",
    )
    write_text(
        skill_dir / "references/guia.md",
        "# Guia de Referência\n\nDetalhes auxiliares carregados sob demanda.\n",
    )
    write_text(
        skill_dir / "scripts/helper.py",
        "#!/usr/bin/env python3\nprint('ok')\n",
    )
    return skill_dir


class ValidarSkillTests(unittest.TestCase):
    def test_valid_skill_passes_strict(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = create_valid_skill(Path(tmp))
            report = validator.validate_skill_dir(skill_dir)
            self.assertEqual(report.errors, [])
            self.assertEqual(report.warnings, [])
            self.assertEqual(report.name, "minha-skill-teste")
            self.assertEqual(report.ref_count, 1)
            self.assertEqual(report.script_count, 1)

    def test_rejects_unexpected_frontmatter_key_and_name_mismatch(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = Path(tmp) / "pasta-correta"
            write_text(
                skill_dir / "SKILL.md",
                """---
name: outro-nome
version: 1.0
description: >-
  Descrição suficientemente longa para não disparar aviso de tamanho mínimo.
  Use sempre que o usuário pedir validação.
---

# Título
""",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertTrue(any("Chave(s) não permitida(s)" in e for e in report.errors))
            self.assertTrue(any("Divergência entre frontmatter name" in e for e in report.errors))

    def test_rejects_angle_brackets_and_long_description(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = Path(tmp) / "skill-ruim"
            long_desc = "Use sempre que " + ("a" * 1030) + " <tag>"
            write_text(
                skill_dir / "SKILL.md",
                f"""---
name: skill-ruim
description: "{long_desc}"
---

# Skill Ruim
""",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertTrue(any("'<'" in e for e in report.errors))
            self.assertTrue(any("excede 1024" in e for e in report.errors))

    def test_warns_when_description_has_no_trigger_or_too_short(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = Path(tmp) / "skill-curta"
            write_text(
                skill_dir / "SKILL.md",
                """---
name: skill-curta
description: Ajuda com tarefas simples.
---

# Skill Curta
""",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertEqual(report.errors, [])
            self.assertTrue(any("muito curto" in w for w in report.warnings))
            self.assertTrue(any("gatilho de ativação" in w for w in report.warnings))

    def test_detects_broken_links_and_ignores_code_fences(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = Path(tmp) / "skill-links"
            write_text(
                skill_dir / "SKILL.md",
                """---
name: skill-links
description: >-
  Verifica links relativos e exemplos em blocos cercados sem falsos positivos.
  Use sempre que o usuário testar links de skills.
---

# Skill Links

Link real quebrado: [inexistente](./references/nao-existe.md).

```markdown
Exemplo fictício ignorado: [fake](./references/ficticio.md)
```
""",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertEqual(len(report.errors), 1)
            self.assertIn("nao-existe.md", report.errors[0])

    def test_detects_orphan_reference_and_missing_toc_for_large_ref(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = create_valid_skill(Path(tmp), "skill-refs")
            write_text(
                skill_dir / "references/orfao.md",
                "# Órfão\n\nNão referenciado.\n",
            )
            write_text(
                skill_dir / "references/guia.md",
                "# Guia Grande\n\n" + ("Linha de conteúdo.\n" * 310),
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertEqual(report.errors, [])
            self.assertTrue(any("orfao.md" in w for w in report.warnings))
            self.assertTrue(any("sem seção de Sumário/Índice" in w for w in report.warnings))

    def test_detects_python_syntax_error_in_scripts(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = create_valid_skill(Path(tmp), "skill-script-quebrado")
            write_text(
                skill_dir / "scripts/helper.py",
                "def quebrado(:\n    pass\n",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertTrue(any("erro de sintaxe Python" in e for e in report.errors))

    def test_detects_claude_code_leakage_warning(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = create_valid_skill(Path(tmp), "skill-claude-leak")
            write_text(
                skill_dir / "SKILL.md",
                """---
name: skill-claude-leak
description: >-
  Valida adaptação de comandos para o ecossistema Antigravity no OdontoBit.
  Use sempre que o usuário migrar uma skill externa.
---

# Skill Migrada

Consulte [guia.md](./references/guia.md) e rode `claude -p` salvando em `.claude/commands/`.
""",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertTrue(any("claude -p" in w for w in report.warnings))
            self.assertTrue(any(".claude/commands" in w for w in report.warnings))

    def test_detects_line_count_limits(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            skill_dir = create_valid_skill(Path(tmp), "skill-grande")
            body_lines = "\n".join(f"Linha {i}" for i in range(510))
            write_text(
                skill_dir / "SKILL.md",
                f"""---
name: skill-grande
description: >-
  Garante que SKILL.md respeite o limite de linhas do Progressive Disclosure.
  Use sempre que o usuário auditar tamanho de skills.
---

# Skill Grande

Consulte [guia.md](./references/guia.md).

{body_lines}
""",
            )
            report = validator.validate_skill_dir(skill_dir)
            self.assertTrue(any("limite máximo: 500" in e for e in report.errors))

    def test_cross_skill_trigger_overlap_and_cli_json_strict(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            create_valid_skill(root, "revisao-contratos-a")
            create_valid_skill(root, "revisao-contratos-b")

            buf = io.StringIO()
            with redirect_stdout(buf):
                rc = validator.main(["--all", "--skills-root", str(root), "--strict", "--json"])

            self.assertEqual(rc, 1)
            payload = json.loads(buf.getvalue())
            self.assertFalse(payload["ok"])
            self.assertTrue(any("Sobreposição alta de gatilhos" in w for w in payload["cross_warnings"]))


if __name__ == "__main__":
    unittest.main()
