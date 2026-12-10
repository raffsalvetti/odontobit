"""Testes unitários do script auditar_fatia.py."""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT_DIR = Path(__file__).resolve().parent.parent / "scripts"
sys.path.insert(0, str(SCRIPT_DIR))

import auditar_fatia  # noqa: E402


def _git(repo: Path, *args: str) -> str:
    proc = subprocess.run(
        ["git", *args],
        cwd=str(repo),
        capture_output=True,
        text=True,
        check=True,
    )
    return proc.stdout.strip()


def _init_repo(repo: Path) -> str:
    _git(repo, "init")
    _git(repo, "config", "user.email", "test@odontobit.local")
    _git(repo, "config", "user.name", "Test Bot")
    (repo / "README.md").write_text("# repo\n", encoding="utf-8")
    _git(repo, "add", ".")
    _git(repo, "commit", "-m", "chore: init")
    _git(repo, "branch", "-M", "master")
    return _git(repo, "rev-parse", "HEAD")


SAMPLE_SLICE = """# Fatia Teste

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Exemplo
  Regra: Regras básicas
    @unit
    Cenário: CA-01 — Valida CPF válido
      Dado um CPF válido
      Quando valido
      Então retorna ok

    @http-contract @security
    Esquema do Cenário: CA-02 — Rejeita sem token
      Dado requisição sem token
      Quando envio
      Então retorna 401
```
"""


class TestAuditarFatia(unittest.TestCase):
    def test_fluxo_red_green_valido_passa_strict(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            base = _init_repo(repo)

            slice_file = repo / "docs/sprints/sprint-01/02-US-01-06a-demo.md"
            slice_file.parent.mkdir(parents=True, exist_ok=True)
            slice_file.write_text(SAMPLE_SLICE, encoding="utf-8")
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "docs: add slice")

            # Commit Red: apenas testes CA-01 e CA-02
            test_file = repo / "services/api/internal/platform/localization/pack_test.go"
            test_file.parent.mkdir(parents=True, exist_ok=True)
            test_file.write_text(
                'package localization\n'
                'import "testing"\n'
                'func TestPack(t *testing.T) {\n'
                '  t.Run("CA-01_valida_cpf", func(t *testing.T) {})\n'
                '  t.Run("CA-02_rejeita_sem_token", func(t *testing.T) {})\n'
                '}\n',
                encoding="utf-8",
            )
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "test: red CA-01..CA-02")
            red_sha = _git(repo, "rev-parse", "HEAD")

            # Commit Green: implementação + teste unitário interno novo (permitido)
            impl_file = repo / "services/api/internal/platform/localization/pack.go"
            impl_file.write_text(
                "package localization\n"
                "func Validate() bool { return true }\n",
                encoding="utf-8",
            )
            extra_test = repo / "services/api/internal/platform/localization/helper_test.go"
            extra_test.write_text(
                'package localization\n'
                'import "testing"\n'
                'func TestHelper(t *testing.T) {}\n',
                encoding="utf-8",
            )
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "feat: green")

            log_file = repo / "go-test.log"
            log_file.write_text(
                "=== RUN   TestPack/CA-01_valida_cpf\n"
                "--- PASS: TestPack/CA-01_valida_cpf (0.00s)\n"
                "=== RUN   TestPack/CA-02_rejeita_sem_token\n"
                "--- PASS: TestPack/CA-02_rejeita_sem_token (0.00s)\n"
                "PASS\n",
                encoding="utf-8",
            )

            rc = auditar_fatia.main(
                [
                    "--repo-root",
                    str(repo),
                    "--slice",
                    str(slice_file),
                    "--red-commit",
                    red_sha,
                    "--base-commit",
                    base,
                    "--test-log",
                    str(log_file),
                    "--strict",
                ]
            )
            self.assertEqual(rc, 0)

    def test_detecta_ca_em_comentario_como_ausente(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            _init_repo(repo)
            slice_file = repo / "docs/sprints/sprint-01/demo.md"
            slice_file.parent.mkdir(parents=True, exist_ok=True)
            slice_file.write_text(SAMPLE_SLICE, encoding="utf-8")

            test_file = repo / "services/api/internal/demo/demo_test.go"
            test_file.parent.mkdir(parents=True, exist_ok=True)
            test_file.write_text(
                'package demo\n'
                'import "testing"\n'
                'func TestDemo(t *testing.T) {\n'
                '  t.Run("CA-01_ok", func(t *testing.T) {})\n'
                '  // CA-02 apenas em comentario nao vale\n'
                '}\n',
                encoding="utf-8",
            )

            report = auditar_fatia.audit_slice(
                repo_root=repo,
                slice_path=slice_file,
                red_commit=None,
                base_commit=None,
                test_log=None,
                allowed_red_edits=set(),
            )
            self.assertEqual(report.missing_cas, ["CA-02"])
            self.assertTrue(any("CA-02" in e for e in report.errors))

    def test_bloqueia_edicao_de_teste_congelado_no_red(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            _init_repo(repo)
            slice_file = repo / "docs/sprints/sprint-01/demo.md"
            slice_file.parent.mkdir(parents=True, exist_ok=True)
            slice_file.write_text(SAMPLE_SLICE, encoding="utf-8")

            test_file = repo / "services/api/internal/demo/demo_test.go"
            test_file.parent.mkdir(parents=True, exist_ok=True)
            test_file.write_text(
                'package demo\n'
                'import "testing"\n'
                'func TestDemo(t *testing.T) {\n'
                '  t.Run("CA-01_ok", func(t *testing.T) { t.Fatal("red") })\n'
                '  t.Run("CA-02_ok", func(t *testing.T) { t.Fatal("red") })\n'
                '}\n',
                encoding="utf-8",
            )
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "test: red")
            red_sha = _git(repo, "rev-parse", "HEAD")

            # Implementador tenta adulterar o arquivo de teste do Red
            test_file.write_text(
                'package demo\n'
                'import "testing"\n'
                'func TestDemo(t *testing.T) {\n'
                '  t.Run("CA-01_ok", func(t *testing.T) {})\n'
                '  t.Run("CA-02_ok", func(t *testing.T) {})\n'
                '}\n',
                encoding="utf-8",
            )
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "feat: green cheating")

            report = auditar_fatia.audit_slice(
                repo_root=repo,
                slice_path=slice_file,
                red_commit=red_sha,
                base_commit=None,
                test_log=None,
                allowed_red_edits=set(),
            )
            self.assertEqual(
                report.modified_red_test_files,
                ["services/api/internal/demo/demo_test.go"],
            )
            self.assertTrue(any("congelado no commit Red" in e for e in report.errors))

            # Se explicitamente autorizado, libera
            report_allowed = auditar_fatia.audit_slice(
                repo_root=repo,
                slice_path=slice_file,
                red_commit=red_sha,
                base_commit=None,
                test_log=None,
                allowed_red_edits={"services/api/internal/demo/demo_test.go"},
            )
            self.assertEqual(report_allowed.errors, [])

    def test_bloqueia_alteracao_da_spec_apos_red(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            _init_repo(repo)
            slice_file = repo / "docs/sprints/sprint-01/demo.md"
            slice_file.parent.mkdir(parents=True, exist_ok=True)
            slice_file.write_text(SAMPLE_SLICE, encoding="utf-8")
            test_file = repo / "services/api/internal/demo/demo_test.go"
            test_file.parent.mkdir(parents=True, exist_ok=True)
            test_file.write_text(
                'package demo\n'
                'import "testing"\n'
                'func TestDemo(t *testing.T) {\n'
                '  t.Run("CA-01_ok", func(t *testing.T) {})\n'
                '  t.Run("CA-02_ok", func(t *testing.T) {})\n'
                '}\n',
                encoding="utf-8",
            )
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "test: red")
            red_sha = _git(repo, "rev-parse", "HEAD")

            slice_file.write_text(SAMPLE_SLICE + "\n<!-- alterado -->\n", encoding="utf-8")
            _git(repo, "add", ".")
            _git(repo, "commit", "-m", "docs: tamper spec")

            report = auditar_fatia.audit_slice(
                repo_root=repo,
                slice_path=slice_file,
                red_commit=red_sha,
                base_commit=None,
                test_log=None,
                allowed_red_edits=set(),
            )
            self.assertTrue(any("especificação da fatia" in e for e in report.errors))

    def test_bloqueia_invariantes_proibidas_no_diff(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            base = _init_repo(repo)

            # 1. t.Skip em Go
            tgo = repo / "services/api/internal/demo/a_test.go"
            tgo.parent.mkdir(parents=True, exist_ok=True)
            tgo.write_text(
                'package demo\nimport "testing"\nfunc TestA(t *testing.T) { t.Skip("temp") }\n',
                encoding="utf-8",
            )
            # 2. //nolint sem motivo + SET app.tenant_id sem LOCAL + import loc no núcleo
            core_go = repo / "services/api/internal/modules/core/repo.go"
            core_go.parent.mkdir(parents=True, exist_ok=True)
            core_go.write_text(
                'package core\n'
                'import _ "odontobit/internal/modules/loc/br"\n'
                'func Bad() {\n'
                '  _ = "SET app.tenant_id = $1" //nolint:gosec\n'
                '}\n',
                encoding="utf-8",
            )
            # 3. float64 em financial
            fin_go = repo / "services/api/internal/modules/financial/calc.go"
            fin_go.parent.mkdir(parents=True, exist_ok=True)
            fin_go.write_text("package financial\ntype Entry struct { Amount float64 }\n", encoding="utf-8")
            # 4. print() e skip: true em Flutter
            dart_prod = repo / "apps/manager/lib/features/clinic/page.dart"
            dart_prod.parent.mkdir(parents=True, exist_ok=True)
            dart_prod.write_text("void f() { print('secret'); }\n", encoding="utf-8")
            dart_test = repo / "apps/manager/test/clinic_test.dart"
            dart_test.parent.mkdir(parents=True, exist_ok=True)
            dart_test.write_text("void main() { test('CA-01', () {}, skip: true); }\n", encoding="utf-8")

            report = auditar_fatia.audit_slice(
                repo_root=repo,
                slice_path=None,
                red_commit=None,
                base_commit=base,
                test_log=None,
                allowed_red_edits=set(),
            )
            joined = "\n".join(report.errors)
            self.assertIn("Skip em teste Go", joined)
            self.assertIn("skip: true", joined)
            self.assertIn("//nolint", joined)
            self.assertIn("SET app.tenant_id", joined)
            self.assertIn("float32/float64", joined)
            self.assertIn("print()", joined)
            self.assertIn("internal/modules/loc/", joined)

    def test_log_go_test_com_skip_ou_fail_bloqueia(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            _init_repo(repo)
            slice_file = repo / "docs/sprints/sprint-01/demo.md"
            slice_file.parent.mkdir(parents=True, exist_ok=True)
            slice_file.write_text(SAMPLE_SLICE, encoding="utf-8")
            tgo = repo / "services/api/internal/demo/demo_test.go"
            tgo.parent.mkdir(parents=True, exist_ok=True)
            tgo.write_text(
                'package demo\n'
                'import "testing"\n'
                'func TestDemo(t *testing.T) {\n'
                '  t.Run("CA-01_ok", func(t *testing.T) {})\n'
                '  t.Run("CA-02_ok", func(t *testing.T) {})\n'
                '}\n',
                encoding="utf-8",
            )
            log_file = repo / "test.log"
            log_file.write_text(
                "--- PASS: TestDemo/CA-01_ok (0.00s)\n"
                "--- SKIP: TestDemo/CA-02_ok (0.00s)\n",
                encoding="utf-8",
            )
            report = auditar_fatia.audit_slice(
                repo_root=repo,
                slice_path=slice_file,
                red_commit=None,
                base_commit=None,
                test_log=log_file,
                allowed_red_edits=set(),
            )
            self.assertTrue(any("SKIP proibido" in e and "CA-02" in e for e in report.errors))

    def test_saida_json_valida(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            base = _init_repo(repo)
            proc = subprocess.run(
                [
                    sys.executable,
                    str(SCRIPT_DIR / "auditar_fatia.py"),
                    "--repo-root",
                    str(repo),
                    "--base-commit",
                    base,
                    "--json",
                ],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(proc.returncode, 0)
            payload = json.loads(proc.stdout)
            self.assertTrue(payload["ok"])


if __name__ == "__main__":
    unittest.main()
