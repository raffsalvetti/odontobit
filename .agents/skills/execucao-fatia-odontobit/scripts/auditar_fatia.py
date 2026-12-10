#!/usr/bin/env python3
"""Auditor determinístico de execução de fatias do OdontoBit.

Verifica mecanicamente as garantias do fluxo Contract/Red -> Green -> QA Adversarial:
1. Cobertura 1-para-1 dos cenários Gherkin (CA-NN) da fatia nos arquivos de teste
   reais (*_test.go e *_test.dart) — ignorando comentários puros.
2. Evidência opcional de execução real (--test-log) confirmando PASS sem SKIP/FAIL.
3. Imutabilidade dos testes criados/alterados no commit Red (--red-commit) e
   proteção contra alteração silenciosa da especificação da fatia após o Red.
4. Guarda estática de invariantes e anti-atalhos no diff (t.Skip, skip: true,
   //nolint sem motivo, SET app.tenant_id sem LOCAL, float em módulo financeiro,
   print() no Flutter e import indevido de internal/modules/loc/ no núcleo).

Python 3.8+ stdlib puro (sem dependências externas).
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass, field
import json
from pathlib import Path
import re
import subprocess
import sys

FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})\s*(\S*)")
GHERKIN_CA_RE = re.compile(
    r"^\s*(?:Cen[aá]rio|Esquema do Cen[aá]rio)\s*:\s*(CA-\d{2,})\b",
    re.IGNORECASE,
)
CA_LITERAL_RE = re.compile(r"""["'`][^"'`\n]*(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])[^"'`\n]*["'`]""")

# Padrões de teste executável (evitam match em comentários puros)
TEST_FILE_PATTERNS = (
    re.compile(r".*_test\.go$"),
    re.compile(r".*_test\.dart$"),
)

GO_SKIP_RE = re.compile(r"\b\w+\.Skip(?:f|Now)?\s*\(")
DART_SKIP_RE = re.compile(r"\bskip\s*:\s*true\b")
NOLINT_RE = re.compile(r"//\s*nolint(?::[A-Za-z0-9_,-]+)?(.*)$")
SET_SESSION_TENANT_RE = re.compile(
    r"\bSET\s+(?!LOCAL\b)app\.tenant_id\b",
    re.IGNORECASE,
)
GO_FLOAT_RE = re.compile(r"\bfloat(?:32|64)\b")
DART_PRINT_RE = re.compile(r"(?<![A-Za-z0-9_.])print\s*\(")
LOC_IMPORT_RE = re.compile(r'"[^"]*internal/modules/loc/[^"]*"')

# Logs de execução de testes
GO_PASS_CA_RE = re.compile(r"---\s+PASS:\s+\S*(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])")
GO_FAIL_CA_RE = re.compile(r"---\s+FAIL:\s+\S*(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])")
GO_SKIP_CA_RE = re.compile(r"---\s+SKIP:\s+\S*(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])")
DART_FAIL_CA_RE = re.compile(r"\[E\][^\n]*(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])")
DART_SKIP_CA_RE = re.compile(
    r"\(skipped\)[^\n]*(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])|(?<![A-Za-z0-9])(CA-\d{2,})(?![0-9])[^\n]*\(skipped\)",
    re.IGNORECASE,
)


@dataclass
class AuditReport:
    slice_path: str | None = None
    red_commit: str | None = None
    base_commit: str | None = None
    expected_cas: list[str] = field(default_factory=list)
    found_cas: dict[str, list[str]] = field(default_factory=dict)
    missing_cas: list[str] = field(default_factory=list)
    red_test_files: list[str] = field(default_factory=list)
    modified_red_test_files: list[str] = field(default_factory=list)
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    def to_dict(self) -> dict[str, object]:
        return {
            "slice_path": self.slice_path,
            "red_commit": self.red_commit,
            "base_commit": self.base_commit,
            "expected_cas": list(self.expected_cas),
            "found_cas": {k: list(v) for k, v in self.found_cas.items()},
            "missing_cas": list(self.missing_cas),
            "red_test_files": list(self.red_test_files),
            "modified_red_test_files": list(self.modified_red_test_files),
            "errors": list(self.errors),
            "warnings": list(self.warnings),
            "ok": len(self.errors) == 0,
        }


def is_test_file(rel_path: str) -> bool:
    norm = rel_path.replace("\\", "/")
    return any(pat.match(norm) for pat in TEST_FILE_PATTERNS)


def run_git(repo_root: Path, args: list[str]) -> tuple[int, str, str]:
    proc = subprocess.run(
        ["git", *args],
        cwd=str(repo_root),
        capture_output=True,
        text=True,
        check=False,
    )
    return proc.returncode, proc.stdout, proc.stderr


def extract_slice_cas(slice_file: Path) -> list[str]:
    """Extrai todos os IDs CA-NN dentro de blocos ```gherkin da fatia."""
    content = slice_file.read_text(encoding="utf-8").replace("\r\n", "\n")
    in_gherkin = False
    fence_char = ""
    fence_len = 0
    cas: list[str] = []
    seen: set[str] = set()

    for line in content.split("\n"):
        fence_match = FENCE_RE.match(line)
        if not in_gherkin:
            if fence_match and fence_match.group(2).lower() == "gherkin":
                in_gherkin = True
                fence_char = fence_match.group(1)[0]
                fence_len = len(fence_match.group(1))
            continue

        if (
            fence_match
            and fence_match.group(1)[0] == fence_char
            and len(fence_match.group(1)) >= fence_len
            and not fence_match.group(2)
        ):
            in_gherkin = False
            continue

        ca_match = GHERKIN_CA_RE.match(line)
        if ca_match:
            ca_id = ca_match.group(1).upper()
            if ca_id not in seen:
                seen.add(ca_id)
                cas.append(ca_id)

    return cas


def strip_line_comment(line: str) -> str:
    """Remove comentário // fora de strings literais simples/duplas."""
    in_single = False
    in_double = False
    in_backtick = False
    escaped = False
    i = 0
    length = len(line)
    while i < length:
        ch = line[i]
        if escaped:
            escaped = False
            i += 1
            continue
        if ch == "\\" and (in_single or in_double):
            escaped = True
            i += 1
            continue
        if ch == "'" and not in_double and not in_backtick:
            in_single = not in_single
        elif ch == '"' and not in_single and not in_backtick:
            in_double = not in_double
        elif ch == "`" and not in_single and not in_double:
            in_backtick = not in_backtick
        elif (
            ch == "/"
            and i + 1 < length
            and line[i + 1] == "/"
            and not in_single
            and not in_double
            and not in_backtick
        ):
            return line[:i]
        i += 1
    return line


def scan_test_files_for_cas(repo_root: Path) -> dict[str, list[str]]:
    """Mapeia CA-NN encontrados em strings literais de *_test.go e *_test.dart."""
    found: dict[str, list[str]] = {}
    search_roots = [
        repo_root / "services" / "api",
        repo_root / "apps" / "manager",
        repo_root / "apps" / "landing-page",
    ]
    existing_roots = [root for root in search_roots if root.exists()]
    if not existing_roots:
        existing_roots = [repo_root]

    ignored_dirs = {".git", "node_modules", ".dart_tool", "build", "vendor", ".venv"}

    for base in existing_roots:
        for path in sorted(base.rglob("*")):
            if not path.is_file():
                continue
            if any(part in ignored_dirs for part in path.parts):
                continue
            rel = path.relative_to(repo_root).as_posix()
            if not is_test_file(rel):
                continue
            try:
                text = path.read_text(encoding="utf-8", errors="replace")
            except OSError:
                continue

            matched_in_file: set[str] = set()
            for raw_line in text.splitlines():
                code_part = strip_line_comment(raw_line)
                for match in CA_LITERAL_RE.finditer(code_part):
                    matched_in_file.add(match.group(1).upper())

            for ca_id in sorted(matched_in_file):
                found.setdefault(ca_id, []).append(rel)

    return found


def check_test_log(
    test_log_path: Path,
    expected_cas: list[str],
    report: AuditReport,
) -> None:
    if not test_log_path.exists():
        report.errors.append(f"Arquivo de log de testes não encontrado: {test_log_path}")
        return

    content = test_log_path.read_text(encoding="utf-8", errors="replace")
    failed = {m.group(1).upper() for m in GO_FAIL_CA_RE.finditer(content)}
    failed.update(m.group(1).upper() for m in DART_FAIL_CA_RE.finditer(content))

    skipped = {m.group(1).upper() for m in GO_SKIP_CA_RE.finditer(content)}
    for m in DART_SKIP_CA_RE.finditer(content):
        cid = m.group(1) or m.group(2)
        if cid:
            skipped.add(cid.upper())

    go_passed = {m.group(1).upper() for m in GO_PASS_CA_RE.finditer(content)}

    for ca_id in sorted(failed):
        report.errors.append(f"Log de testes indica FALHA em {ca_id}.")
    for ca_id in sorted(skipped):
        report.errors.append(f"Log de testes indica SKIP proibido (ADR-0007) em {ca_id}.")

    if expected_cas:
        # Se o log contém formato '--- PASS:' do go test -v, exige todos os CA-NN passando
        if "--- PASS:" in content:
            missing_pass = [ca for ca in expected_cas if ca not in go_passed]
            if missing_pass:
                report.errors.append(
                    "Log 'go test -v' não registrou '--- PASS:' para: "
                    + ", ".join(missing_pass)
                )
        else:
            # Formato genérico (ex.: flutter test): garante menção aos CA-NN sem falha
            missing_mentions = [
                ca
                for ca in expected_cas
                if not re.search(rf"(?<![A-Za-z0-9]){re.escape(ca)}(?![0-9])", content)
            ]
            if missing_mentions:
                report.warnings.append(
                    "Log de testes não exibiu nomes dos cenários (rode com verbose/-v ou --reporter expanded): "
                    + ", ".join(missing_mentions)
                )


def check_red_immutability(
    repo_root: Path,
    red_commit: str,
    slice_rel: str | None,
    allowed_edits: set[str],
    report: AuditReport,
) -> None:
    rc, _, err = run_git(repo_root, ["rev-parse", "--verify", f"{red_commit}^{{commit}}"])
    if rc != 0:
        report.errors.append(f"Commit Red inválido '{red_commit}': {err.strip()}")
        return

    rc, _, _ = run_git(repo_root, ["merge-base", "--is-ancestor", red_commit, "HEAD"])
    if rc != 0:
        report.errors.append(
            f"O commit Red '{red_commit}' não é ancestral de HEAD (rebase/reescrita sem manter a âncora Red)."
        )
        return

    # Descobre arquivos de teste criados ou alterados no commit Red
    rc, out, _ = run_git(
        repo_root,
        ["diff-tree", "--no-commit-id", "--name-only", "-r", "--root", red_commit],
    )
    if rc != 0:
        report.errors.append(f"Falha ao inspecionar arquivos do commit Red '{red_commit}'.")
        return

    red_tests = sorted(
        line.strip() for line in out.splitlines() if line.strip() and is_test_file(line.strip())
    )
    report.red_test_files = red_tests

    if not red_tests:
        report.warnings.append(
            f"O commit Red '{red_commit}' não alterou nenhum arquivo *_test.go ou *_test.dart."
        )

    # Verifica arquivos modificados desde o commit Red (incluindo working tree)
    rc, diff_out, _ = run_git(repo_root, ["diff", "--name-only", red_commit])
    if rc != 0:
        report.errors.append(f"Falha ao executar git diff contra o commit Red '{red_commit}'.")
        return

    changed_since_red = {
        line.strip().replace("\\", "/") for line in diff_out.splitlines() if line.strip()
    }

    # Proteção contra adulteração silenciosa da especificação da fatia após o Red
    if slice_rel and slice_rel in changed_since_red:
        report.errors.append(
            f"A especificação da fatia '{slice_rel}' foi modificada após o commit Red '{red_commit}'. "
            "Nunca altere requisitos silenciosamente para acomodar a implementação (AGENTS.md §3)."
        )

    # Proteção contra edição dos arquivos de teste congelados no Red
    normalized_allowed = {p.replace("\\", "/").lstrip("./") for p in allowed_edits}
    violated_tests = [
        tf
        for tf in red_tests
        if tf in changed_since_red and tf not in normalized_allowed
    ]
    report.modified_red_test_files = violated_tests

    for tf in violated_tests:
        report.errors.append(
            f"Arquivo de teste congelado no commit Red foi alterado posteriormente: '{tf}'. "
            "Se houve erro real no teste Red, escale para aprovação humana e registre com --allow-red-test-edit."
        )


def parse_added_diff_lines(diff_text: str) -> list[tuple[str, int, str]]:
    """Extrai tuplas (arquivo, linha_aprox, conteudo_adicionado) de um unified diff."""
    results: list[tuple[str, int, str]] = []
    current_file: str | None = None
    current_line = 0
    hunk_re = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")

    for raw in diff_text.splitlines():
        if raw.startswith("+++ b/"):
            current_file = raw[6:].strip()
            continue
        if raw.startswith("+++ /dev/null"):
            current_file = None
            continue
        if raw.startswith("@@ "):
            m = hunk_re.match(raw)
            if m:
                current_line = int(m.group(1))
            continue
        if current_file is None:
            continue
        if raw.startswith("+") and not raw.startswith("+++"):
            results.append((current_file, current_line, raw[1:]))
            current_line += 1
        elif not raw.startswith("-"):
            current_line += 1

    return results


def check_diff_invariants(
    repo_root: Path,
    base_commit: str | None,
    red_commit: str | None,
    report: AuditReport,
) -> None:
    diff_base = base_commit
    if not diff_base and red_commit:
        rc, parent_sha, _ = run_git(repo_root, ["rev-parse", "--verify", f"{red_commit}^"])
        diff_base = parent_sha.strip() if rc == 0 else red_commit

    if not diff_base:
        # Tenta merge-base com master ou main; se não houver, inspeciona HEAD~1 ou working tree
        for ref in ("master", "main"):
            rc, mb, _ = run_git(repo_root, ["merge-base", ref, "HEAD"])
            if rc == 0 and mb.strip():
                diff_base = mb.strip()
                break

    report.base_commit = diff_base

    if diff_base:
        rc, diff_text, err = run_git(repo_root, ["diff", "--unified=0", diff_base])
        if rc != 0:
            report.errors.append(f"Falha ao calcular diff a partir de '{diff_base}': {err.strip()}")
            return
    else:
        rc, diff_text, err = run_git(repo_root, ["diff", "--unified=0"])
        if rc != 0:
            report.errors.append(f"Falha ao calcular diff do working tree: {err.strip()}")
            return

    # Inclui também arquivos untracked (.go, .dart, .sql) no working tree
    added_lines = parse_added_diff_lines(diff_text)
    rc_u, untracked_out, _ = run_git(
        repo_root,
        ["ls-files", "--others", "--exclude-standard"],
    )
    if rc_u == 0:
        for rel in untracked_out.splitlines():
            rel_norm = rel.strip().replace("\\", "/")
            if not rel_norm.endswith((".go", ".dart", ".sql")):
                continue
            full_path = repo_root / rel_norm
            if not full_path.is_file():
                continue
            try:
                for idx, line in enumerate(
                    full_path.read_text(encoding="utf-8", errors="replace").splitlines(),
                    start=1,
                ):
                    added_lines.append((rel_norm, idx, line))
            except OSError:
                continue

    for rel_path, line_no, raw_line in added_lines:
        norm = rel_path.replace("\\", "/")
        code_part = strip_line_comment(raw_line)

        # 1. Proibição de t.Skip / skip: true em testes (ADR-0007)
        if norm.endswith("_test.go") and GO_SKIP_RE.search(code_part):
            report.errors.append(
                f"{norm}:{line_no}: uso proibido de Skip em teste Go (ADR-0007 anti-regressão)."
            )
        if norm.endswith("_test.dart") and DART_SKIP_RE.search(code_part):
            report.errors.append(
                f"{norm}:{line_no}: uso proibido de 'skip: true' em teste Flutter (ADR-0007 anti-regressão)."
            )

        # 2. //nolint sem justificativa explícita em Go
        if norm.endswith(".go"):
            nolint_match = NOLINT_RE.search(raw_line)
            if nolint_match:
                trailing = nolint_match.group(1).strip()
                if not trailing.startswith("//") or len(trailing.lstrip("/").strip()) < 5:
                    report.errors.append(
                        f"{norm}:{line_no}: diretiva '//nolint' sem justificativa explícita ('//nolint:<linter> // motivo')."
                    )

        # 3. SET app.tenant_id em escopo de sessão (sem LOCAL) — ADR-0002
        if norm.endswith((".go", ".sql")) and not is_test_file(norm):
            if SET_SESSION_TENANT_RE.search(code_part):
                report.errors.append(
                    f"{norm}:{line_no}: uso proibido de 'SET app.tenant_id' em escopo de sessão. "
                    "Use 'SET LOCAL app.tenant_id' ou 'set_config(\"app.tenant_id\", $1, true)' (ADR-0002)."
                )

        # 4. Proibição de float32/float64 no domínio financeiro Go (AGENTS.md §4)
        if (
            norm.startswith("services/api/internal/modules/financial/")
            and norm.endswith(".go")
            and not is_test_file(norm)
            and GO_FLOAT_RE.search(code_part)
        ):
            report.errors.append(
                f"{norm}:{line_no}: uso proibido de float32/float64 no módulo financeiro (use decimal exato)."
            )

        # 5. Proibição de print() em código Dart de produção (apps/manager/lib/)
        if (
            norm.startswith("apps/manager/lib/")
            and not norm.startswith("apps/manager/lib/generated/")
            and norm.endswith(".dart")
            and DART_PRINT_RE.search(code_part)
        ):
            report.errors.append(
                f"{norm}:{line_no}: uso proibido de 'print()' em apps/manager/lib/ (risco LGPD / avoid_print)."
            )

        # 6. Zero hardcode de país: módulos do núcleo não podem importar internal/modules/loc/
        if (
            norm.startswith("services/api/internal/modules/")
            and not norm.startswith("services/api/internal/modules/loc/")
            and norm.endswith(".go")
            and not is_test_file(norm)
            and LOC_IMPORT_RE.search(code_part)
        ):
            report.errors.append(
                f"{norm}:{line_no}: módulo de domínio não pode importar 'internal/modules/loc/' diretamente (ADR-0008)."
            )


def audit_slice(
    repo_root: Path,
    slice_path: Path | None,
    red_commit: str | None,
    base_commit: str | None,
    test_log: Path | None,
    allowed_red_edits: set[str],
) -> AuditReport:
    report = AuditReport(red_commit=red_commit, base_commit=base_commit)
    slice_rel: str | None = None

    if slice_path is not None:
        resolved_slice = slice_path if slice_path.is_absolute() else (repo_root / slice_path)
        if not resolved_slice.exists():
            report.errors.append(f"Arquivo de fatia não encontrado: {resolved_slice}")
            return report

        try:
            slice_rel = resolved_slice.resolve().relative_to(repo_root.resolve()).as_posix()
        except ValueError:
            slice_rel = resolved_slice.as_posix()
        report.slice_path = slice_rel

        expected_cas = extract_slice_cas(resolved_slice)
        report.expected_cas = expected_cas
        if not expected_cas:
            report.warnings.append(
                f"Nenhum cenário Gherkin 'CA-NN' encontrado em '{slice_rel}'."
            )
        else:
            found_map = scan_test_files_for_cas(repo_root)
            report.found_cas = {
                ca: found_map[ca] for ca in expected_cas if ca in found_map
            }
            report.missing_cas = [ca for ca in expected_cas if ca not in found_map]
            if report.missing_cas:
                report.errors.append(
                    "Critérios de Aceite da fatia sem teste correspondente (*_test.go / *_test.dart): "
                    + ", ".join(report.missing_cas)
                )

    if test_log is not None:
        resolved_log = test_log if test_log.is_absolute() else (repo_root / test_log)
        check_test_log(resolved_log, report.expected_cas, report)

    if red_commit:
        check_red_immutability(
            repo_root=repo_root,
            red_commit=red_commit,
            slice_rel=slice_rel,
            allowed_edits=allowed_red_edits,
            report=report,
        )

    check_diff_invariants(
        repo_root=repo_root,
        base_commit=base_commit,
        red_commit=red_commit,
        report=report,
    )

    return report


def print_human_report(report: AuditReport, strict: bool) -> None:
    failed = bool(report.errors) or (strict and bool(report.warnings))
    status = "FAIL" if failed else "OK"
    print(f"[{status}] Auditoria determinística de fatia — OdontoBit")
    if report.slice_path:
        print(f"  Fatia: {report.slice_path}")
        print(
            f"  Cobertura CA-NN: {len(report.found_cas)}/{len(report.expected_cas)} mapeados em código de teste"
        )
    if report.red_commit:
        print(
            f"  Âncora Red: {report.red_commit} ({len(report.red_test_files)} arquivo(s) de teste congelados)"
        )
    if report.base_commit:
        print(f"  Base do diff de invariantes: {report.base_commit}")

    if report.errors:
        print("\nErros bloqueantes:")
        for err in report.errors:
            print(f"  [ERRO] {err}")

    if report.warnings:
        print("\nAvisos:")
        for warn in report.warnings:
            print(f"  [AVISO] {warn}")

    if not report.errors and not report.warnings:
        print("  Nenhuma violação encontrada.")


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Audita cobertura CA-NN, imutabilidade de testes Red e invariantes no diff."
    )
    parser.add_argument(
        "--slice",
        type=Path,
        default=None,
        help="Caminho para o arquivo da fatia (ex.: docs/sprints/sprint-01/02-US-01-06a-*.md).",
    )
    parser.add_argument(
        "--red-commit",
        type=str,
        default=None,
        help="SHA ou ref do commit Red (âncora de imutabilidade dos testes).",
    )
    parser.add_argument(
        "--base-commit",
        type=str,
        default=None,
        help="SHA ou ref base para o diff de invariantes (padrão: pai do red-commit ou merge-base com master).",
    )
    parser.add_argument(
        "--test-log",
        type=Path,
        default=None,
        help="Arquivo com a saída real de 'go test -v' / 'flutter test' para verificar PASS/FAIL/SKIP.",
    )
    parser.add_argument(
        "--allow-red-test-edit",
        action="append",
        default=[],
        help="Caminho relativo de arquivo de teste Red cuja edição foi explicitamente aprovada (repetível).",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path.cwd(),
        help="Raiz do repositório Git (padrão: diretório atual).",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Trata avisos também como falha (exit code 1).",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Emite resultado estruturado em JSON.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)

    report = audit_slice(
        repo_root=args.repo_root.resolve(),
        slice_path=args.slice,
        red_commit=args.red_commit,
        base_commit=args.base_commit,
        test_log=args.test_log,
        allowed_red_edits=set(args.allow_red_test_edit),
    )

    if args.json:
        print(json.dumps(report.to_dict(), ensure_ascii=False, indent=2))
    else:
        print_human_report(report, strict=args.strict)

    if report.errors:
        return 1
    if args.strict and report.warnings:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
