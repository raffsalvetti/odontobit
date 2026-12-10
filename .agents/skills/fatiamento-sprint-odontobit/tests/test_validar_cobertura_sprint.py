#!/usr/bin/env python3
"""Testes unitários para validar_cobertura_sprint.py (RTM Anti-Limbo)."""

from __future__ import annotations

import importlib.util
from pathlib import Path
import sys
import tempfile
import unittest

SCRIPT_PATH = (
    Path(__file__).resolve().parent.parent / "scripts" / "validar_cobertura_sprint.py"
)
SPEC = importlib.util.spec_from_file_location("validar_cobertura_sprint", SCRIPT_PATH)
assert SPEC is not None and SPEC.loader is not None
MOD = importlib.util.module_from_spec(SPEC)
sys.modules["validar_cobertura_sprint"] = MOD
SPEC.loader.exec_module(MOD)


def build_valid_repo(root: Path) -> None:
    """Cria uma árvore sintética mínima e válida de roadmap, backlog e Sprint 1."""
    mvp = root / "docs" / "mvp"
    sprint1 = root / "docs" / "sprints" / "sprint-01"
    mvp.mkdir(parents=True)
    sprint1.mkdir(parents=True)

    (mvp / "01-escopo-e-roadmap-mvp.md").write_text(
        """# Escopo e Roadmap MVP

| Sprint | Foco Principal | Épicos / Histórias Chave | Incremento Entregável (Demo) |
| :---: | :--- | :--- | :--- |
| **Sprint 1** | Fundação | `EP-01` (`US-01-01`, `US-01-02` — parte `a` base) | Fundação e base. |
| **Sprint 2** | Continuação | `EP-01` (`US-01-02` — parte `b` extensão), `EP-02` (`US-02-01`) | Extensão. |
""",
        encoding="utf-8",
    )

    (mvp / "02-backlog-mvp.md").write_text(
        """# Backlog MVP

## `EP-01` — Fundação

### `US-01-01` — História Completa
- **Rastreabilidade:** `RF-MOD-001`, `RN-MOD-001`
- **Critérios de Aceite:**
  1. Primeiro critério completo.
  2. Segundo critério completo.

### `US-01-02` — História Faseada
- **Rastreabilidade:** `RF-MOD-002`, `RN-MOD-002`, `RNF-SEG-001`
- **Critérios de Aceite:**
  1. Parte local na Sprint 1 e parte avançada na Sprint 2.
  2. Critério totalmente diferido para Sprint 2.
""",
        encoding="utf-8",
    )

    (sprint1 / "01-US-01-01-base.md").write_text(
        """# Fatia 01/02 — `US-01-01`

- **Fatia:** `US-01-01` (História-mãe: `US-01-01` | Épico: `EP-01` | Sprint 1 — Ordem `01/02`)
- **Rastreabilidade:** `RF-MOD-001`, `RN-MOD-001`
- **Entra nesta fatia:**
  - Migration `00001_init.sql` criando tabelas base.
- **Não entra nesta fatia:**
  - Fluxo da segunda história (entra na `02-US-01-02a`).

## 1. Objetivo
Base.

## 4. Critérios de Aceite (Gherkin)
```gherkin
# language: pt
Funcionalidade: Base
  @unit
  Cenário: CA-01 — Primeiro comportamento
    Dado um contexto
    Quando executo
    Então funciona

  @unit
  Cenário: CA-02 — Segundo comportamento
    Dado outro contexto
    Quando executo
    Então funciona também
```
""",
        encoding="utf-8",
    )

    (sprint1 / "02-US-01-02a-parcial.md").write_text(
        """# Fatia 02/02 — `US-01-02a`

- **Fatia:** `US-01-02a` (História-mãe: `US-01-02` | Épico: `EP-01` | Sprint 1 — Ordem `02/02`)
- **Rastreabilidade:** `RF-MOD-002`, `RN-MOD-002`
- **Entra nesta fatia:**
  - Reutiliza `00001_init.sql` já entregue na `01-US-01-01` e adiciona `00002_extra.sql`.
- **Não entra nesta fatia:**
  - Extensão avançada (diferido formalmente para `US-01-02b` na Sprint 2).

## 1. Objetivo
Parte a.

## 4. Critérios de Aceite (Gherkin)
```gherkin
# language: pt
Funcionalidade: Parte A
  @unit
  Cenário: CA-01 — Comportamento parcial
    Dado um contexto
    Quando executo
    Então funciona
```
""",
        encoding="utf-8",
    )

    (sprint1 / "README.md").write_text(
        """# Sprint 1

## Matriz de Cobertura de Critérios (RTM Anti-Limbo)

| História | Critério | Status | Fatias / Cenários na Sprint | Destino / Observação |
| :---: | :---: | :---: | :--- | :--- |
| `US-01-01` | `AC-1` | `COBERTO` | `01-US-01-01` (`CA-01`) | — |
| `US-01-01` | `AC-2` | `COBERTO` | `01-US-01-01` (`CA-02`) | — |
| `US-01-02` | `AC-1` | `PARCIAL` | `02-US-01-02a` (`CA-01`) | Diferido: `US-01-02b` (Sprint 2 — extensão) |
| `US-01-02` | `AC-2` | `DIFERIDO` | — | Diferido: `US-01-02b` (Sprint 2 — requisito `RNF-SEG-001`) |
""",
        encoding="utf-8",
    )


class TestValidarCoberturaSprint(unittest.TestCase):
    def test_valid_minimal_sprint_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            errors, warnings, summaries = MOD.validate_all(root)
            self.assertEqual(errors, [])
            self.assertEqual(warnings, [])
            self.assertEqual(len(summaries), 1)
            self.assertEqual(summaries[0]["criteria_mapped"], 4)
            self.assertEqual(summaries[0]["criteria_total"], 4)
            self.assertEqual(summaries[0]["reqs_covered"], 5)

    def test_detects_missing_us_from_sprint(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            (root / "docs" / "sprints" / "sprint-01" / "02-US-01-02a-parcial.md").unlink()
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("US-01-02" in e and "não possui nenhuma fatia" in e for e in errors))

    def test_detects_slice_for_unallocated_us(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            (root / "docs" / "sprints" / "sprint-01" / "03-US-02-01-intrusa.md").write_text(
                "# Intrusa\n- **Fatia:** `US-02-01` (História-mãe: `US-02-01`)\n",
                encoding="utf-8",
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("US-02-01" in e and "não está alocada à Sprint 1" in e for e in errors))

    def test_detects_missing_rtm_section(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            (root / "docs" / "sprints" / "sprint-01" / "README.md").write_text(
                "# Sprint 1\nSem matriz.\n", encoding="utf-8"
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("Matriz de Cobertura de Critérios" in e for e in errors))

    def test_detects_limbo_missing_criterion(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            readme = root / "docs" / "sprints" / "sprint-01" / "README.md"
            text = readme.read_text(encoding="utf-8")
            # Remove linha do AC-2 de US-01-01
            lines = [ln for ln in text.splitlines() if "`US-01-01` | `AC-2`" not in ln]
            readme.write_text("\n".join(lines) + "\n", encoding="utf-8")
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("LIMBO DETECTADO" in e and "US-01-01 AC-2" in e for e in errors))

    def test_detects_nonexistent_ca_in_slice(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            readme = root / "docs" / "sprints" / "sprint-01" / "README.md"
            readme.write_text(
                readme.read_text(encoding="utf-8").replace("`CA-02`", "`CA-99`"),
                encoding="utf-8",
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("CA-99" in e and "não existe" in e for e in errors))

    def test_detects_unregistered_deferment_in_roadmap(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            roadmap = root / "docs" / "mvp" / "01-escopo-e-roadmap-mvp.md"
            # Remove registro da parte b da Sprint 2 no roadmap
            roadmap.write_text(
                roadmap.read_text(encoding="utf-8").replace(
                    "`EP-01` (`US-01-02` — parte `b` extensão), ", ""
                ),
                encoding="utf-8",
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("US-01-02b" in e and "não está registrada" in e for e in errors))

    def test_detects_missing_destination_for_partial_or_deferred(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            readme = root / "docs" / "sprints" / "sprint-01" / "README.md"
            readme.write_text(
                readme.read_text(encoding="utf-8").replace(
                    "Diferido: `US-01-02b` (Sprint 2 — extensão)", "—"
                ),
                encoding="utf-8",
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("Destino / Observação" in e and "vazia" in e for e in errors))

    def test_detects_dropped_requirement_from_rastreabilidade(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            readme = root / "docs" / "sprints" / "sprint-01" / "README.md"
            # Remove a menção a RNF-SEG-001 (requisito de US-01-02 que não está em nenhuma fatia)
            readme.write_text(
                readme.read_text(encoding="utf-8").replace("requisito `RNF-SEG-001`", "sem req"),
                encoding="utf-8",
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("RNF-SEG-001" in e and "não cobertos" in e for e in errors))

    def test_detects_orphan_nao_entra_and_broken_sibling_ref(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            slice1 = root / "docs" / "sprints" / "sprint-01" / "01-US-01-01-base.md"
            slice1.write_text(
                slice1.read_text(encoding="utf-8").replace(
                    "  - Fluxo da segunda história (entra na `02-US-01-02a`).",
                    "  - Fluxo sem dono jogado no ar.\n  - Referência quebrada (`09-US-01-99z`).",
                ),
                encoding="utf-8",
            )
            errors, warnings, _ = MOD.validate_all(root)
            self.assertTrue(any("sem destino explícito" in w for w in warnings))
            self.assertTrue(any("09-US-01-99z" in e and "inexistente" in e for e in errors))

    def test_detects_vague_migration_and_migration_collision(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build_valid_repo(root)
            slice2 = root / "docs" / "sprints" / "sprint-01" / "02-US-01-02a-parcial.md"
            slice2.write_text(
                slice2.read_text(encoding="utf-8").replace(
                    "  - Reutiliza `00001_init.sql` já entregue na `01-US-01-01` e adiciona `00002_extra.sql`.",
                    "  - Cria `00001_init.sql` com migration incremental, se necessário.",
                ),
                encoding="utf-8",
            )
            errors, _, _ = MOD.validate_all(root)
            self.assertTrue(any("se necessário" in e for e in errors))
            self.assertTrue(any("colisão de propriedade da migration '00001_init.sql'" in e for e in errors))

    def test_real_repository_passes_strict(self) -> None:
        repo_root = MOD.find_repo_root(Path(__file__).resolve())
        errors, warnings, summaries = MOD.validate_all(repo_root)
        self.assertEqual(errors, [])
        self.assertEqual(warnings, [])
        self.assertGreaterEqual(len(summaries), 1)


if __name__ == "__main__":
    unittest.main()
