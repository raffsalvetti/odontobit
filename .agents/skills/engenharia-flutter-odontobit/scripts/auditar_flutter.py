#!/usr/bin/env python3
"""Auditor estático determinístico de guardrails Flutter para apps/* (OdontoBit).

Executa checagens em Python 3.8+ (stdlib puro) complementares ao `flutter analyze`
para qualquer aplicação Flutter sob `apps/*` (ex.: `apps/manager`, futura
`apps/landing-page` ou `apps/landingpage`), garantindo:
- Portabilidade Web -> Desktop -> Mobile (zero `dart:html`, `package:web`/`dart:io`
  isolados em `lib/core/`, zero `File(` em features/app);
- Isolamento modular (sem import direto entre features `lib/features/A` -> `B`);
- Design System Material 3 (sem `Color(0x...)`/`Colors.*` literais em features/shell);
- Invariantes do OdontoBit (zero hardcode `R$`/`BRL`, zero `double` monetário,
  zero `print()`, zero `skip:` em testes, `analysis_options.yaml` estrito).

Uso:
    python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --all --strict
    python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --app apps/manager --strict
    python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --all --json
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass, field
import json
from pathlib import Path
import re
import sys

IGNORED_DIR_NAMES = {
    ".dart_tool",
    ".idea",
    "build",
    "android",
    "ios",
    "linux",
    "macos",
    "windows",
}

LEGACY_WEB_IMPORT_RE = re.compile(
    r"""^\s*(?:import|export)\s+['"]dart:(?:html|js|js_util|js_interop_unsafe)['"]"""
)

PLATFORM_IMPORT_RE = re.compile(
    r"""^\s*(?:import|export)\s+['"](dart:io|package:web(?:/[^'"]+)?)['"]"""
)

IMPORT_URI_RE = re.compile(
    r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]"""
)

PRINT_CALL_RE = re.compile(r"""(?<![\w.$])print\s*\(""")
DEBUG_PRINT_CALL_RE = re.compile(r"""(?<![\w.$])debugPrint\s*\(""")
RAW_FILE_CALL_RE = re.compile(r"""(?<![\w.$])File\s*\(""")

HARDCODED_CURRENCY_LITERAL_RE = re.compile(
    r"""(['"])(?:[^'"]*\bBRL\b[^'"]*|[^'"]*R\$[^'"]*)\1"""
)

RAW_COLOR_RE = re.compile(
    r"""(?<![\w.$])(?:Color\s*\(\s*0x[0-9a-fA-F]+\s*\)|Colors\.(?!transparent\b)[a-zA-Z_]\w*)"""
)

DOUBLE_MONEY_RE = re.compile(
    r"""\bdouble\??\s+(?:_?[a-zA-Z]*?(?:price|amount|balance|valor|preco|saldo|fee|subtotal|taxAmount|discountAmount)[a-zA-Z0-9_]*)\b""",
    re.IGNORECASE,
)

LOCAL_TIME_RE = re.compile(r"""\.toLocal\s*\(\s*\)""")

TEST_DECL_RE = re.compile(r"""\b(?:testWidgets|test|group)\s*\(""")
SKIP_ARG_RE = re.compile(r"""\bskip\s*:\s*(?!false\b|null\b)\S+""")

SUPPRESSION_RE = re.compile(
    r"""//\s*auditar-flutter:\s*ignore\s+([A-Z0-9_]+)\s*(?:—|--|-|:)\s*(\S.+)"""
)

PUBSPEC_NAME_RE = re.compile(r"""^\s*name\s*:\s*([a-zA-Z0-9_]+)\s*$""", re.MULTILINE)
PUBSPEC_FLUTTER_SDK_RE = re.compile(r"""^\s*sdk\s*:\s*flutter\s*$""", re.MULTILINE)


@dataclass
class Finding:
    severity: str  # "ERROR" | "WARNING"
    code: str
    path: str
    line: int
    message: str

    def to_dict(self) -> dict[str, object]:
        return {
            "severity": self.severity,
            "code": self.code,
            "path": self.path,
            "line": self.line,
            "message": self.message,
        }


@dataclass
class AppAuditReport:
    app_path: str
    package_name: str
    dart_files_checked: int = 0
    test_files_checked: int = 0
    findings: list[Finding] = field(default_factory=list)

    @property
    def errors(self) -> list[Finding]:
        return [f for f in self.findings if f.severity == "ERROR"]

    @property
    def warnings(self) -> list[Finding]:
        return [f for f in self.findings if f.severity == "WARNING"]

    def to_dict(self) -> dict[str, object]:
        return {
            "app_path": self.app_path,
            "package_name": self.package_name,
            "dart_files_checked": self.dart_files_checked,
            "test_files_checked": self.test_files_checked,
            "error_count": len(self.errors),
            "warning_count": len(self.warnings),
            "findings": [f.to_dict() for f in self.findings],
        }


def is_flutter_app_dir(directory: Path) -> bool:
    """Retorna True se o diretório contém um pubspec.yaml com dependência do SDK Flutter."""
    pubspec = directory / "pubspec.yaml"
    if not pubspec.is_file():
        return False
    text = pubspec.read_text(encoding="utf-8", errors="replace")
    return bool(PUBSPEC_FLUTTER_SDK_RE.search(text))


def discover_flutter_apps(repo_root: Path) -> list[Path]:
    """Descobre todos os apps Flutter imediatos em `apps/*`."""
    apps_dir = repo_root / "apps"
    if not apps_dir.is_dir():
        return []
    discovered: list[Path] = []
    for child in sorted(apps_dir.iterdir()):
        if child.is_dir() and not child.name.startswith(".") and is_flutter_app_dir(child):
            discovered.append(child)
    return discovered


def read_package_name(app_dir: Path) -> str:
    pubspec = app_dir / "pubspec.yaml"
    text = pubspec.read_text(encoding="utf-8", errors="replace")
    match = PUBSPEC_NAME_RE.search(text)
    return match.group(1) if match else app_dir.name


def strip_block_comments_preserve_lines(source: str) -> str:
    """Remove comentários de bloco /* ... */ preservando quebras de linha e literais de string."""
    out: list[str] = []
    i = 0
    n = len(source)
    in_single = False
    in_double = False
    in_line_comment = False
    in_block_comment = False

    while i < n:
        ch = source[i]
        nxt = source[i + 1] if i + 1 < n else ""

        if in_line_comment:
            out.append(ch)
            if ch == "\n":
                in_line_comment = False
            i += 1
            continue

        if in_block_comment:
            if ch == "*" and nxt == "/":
                in_block_comment = False
                out.append("  ")
                i += 2
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1
            continue

        if in_single:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if ch == "'":
                in_single = False
            i += 1
            continue

        if in_double:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
                continue
            if ch == '"':
                in_double = False
            i += 1
            continue

        if ch == "/" and nxt == "/":
            in_line_comment = True
            out.append("//")
            i += 2
            continue

        if ch == "/" and nxt == "*":
            in_block_comment = True
            out.append("  ")
            i += 2
            continue

        if ch == "'":
            in_single = True
        elif ch == '"':
            in_double = True

        out.append(ch)
        i += 1

    return "".join(out)


def split_code_and_comment(line: str) -> tuple[str, str]:
    """Separa código e comentário de linha `// ...`, respeitando strings simples/duplas."""
    in_single = False
    in_double = False
    i = 0
    n = len(line)
    while i < n:
        ch = line[i]
        nxt = line[i + 1] if i + 1 < n else ""
        if in_single:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == "'":
                in_single = False
        elif in_double:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_double = False
        else:
            if ch == "/" and nxt == "/":
                return line[:i], line[i:]
            if ch == "'":
                in_single = True
            elif ch == '"':
                in_double = True
        i += 1
    return line, ""


def strip_string_literals(code_line: str) -> str:
    """Substitui o conteúdo de strings por espaços para evitar falsos positivos em chamadas."""
    out: list[str] = []
    in_single = False
    in_double = False
    i = 0
    n = len(code_line)
    while i < n:
        ch = code_line[i]
        if in_single:
            if ch == "\\" and i + 1 < n:
                out.append("  ")
                i += 2
                continue
            if ch == "'":
                in_single = False
                out.append("'")
            else:
                out.append(" ")
        elif in_double:
            if ch == "\\" and i + 1 < n:
                out.append("  ")
                i += 2
                continue
            if ch == '"':
                in_double = False
                out.append('"')
            else:
                out.append(" ")
        else:
            if ch == "'":
                in_single = True
            elif ch == '"':
                in_double = True
            out.append(ch)
        i += 1
    return "".join(out)


def extract_suppressions(comment: str) -> set[str]:
    """Extrai códigos suprimidos explicitamente com justificativa na linha."""
    if not comment:
        return set()
    return {m.group(1) for m in SUPPRESSION_RE.finditer(comment)}


def is_generated_dart_file(rel_posix: str) -> bool:
    if rel_posix.startswith("lib/generated/"):
        return True
    if rel_posix.endswith(".g.dart") or rel_posix.endswith(".freezed.dart"):
        return True
    return False


def audit_analysis_options(app_dir: Path, rel_app: str, report: AppAuditReport) -> None:
    analysis_file = app_dir / "analysis_options.yaml"
    rel_path = f"{rel_app}/analysis_options.yaml"
    if not analysis_file.is_file():
        report.findings.append(
            Finding(
                severity="ERROR",
                code="FLUTTER_ANALYSIS_OPTIONS_MISSING",
                path=rel_path,
                line=1,
                message=(
                    "App Flutter sem analysis_options.yaml. Copie o baseline estrito "
                    "de apps/manager/analysis_options.yaml."
                ),
            )
        )
        return

    content = analysis_file.read_text(encoding="utf-8", errors="replace")
    required_patterns = [
        (r"\bstrict-casts\s*:\s*true\b", "strict-casts: true"),
        (r"\bavoid_web_libraries_in_flutter\s*:\s*true\b", "avoid_web_libraries_in_flutter: true"),
        (r"\bavoid_print\s*:\s*error\b", "avoid_print: error"),
    ]
    missing = [label for pat, label in required_patterns if not re.search(pat, content)]
    if missing:
        report.findings.append(
            Finding(
                severity="ERROR",
                code="FLUTTER_STRICT_ANALYZER_MISSING",
                path=rel_path,
                line=1,
                message=(
                    "analysis_options.yaml não contém regras mínimas obrigatórias: "
                    + ", ".join(missing)
                ),
            )
        )


def check_cross_feature_import(
    uri: str,
    current_feature: str,
    package_name: str,
    rel_file: Path,
) -> str | None:
    """Retorna o nome da feature alvo se o import cruzar fronteira de features."""
    pkg_prefix = f"package:{package_name}/features/"
    if uri.startswith(pkg_prefix):
        rest = uri[len(pkg_prefix) :]
        target_feature = rest.split("/", 1)[0]
        if target_feature and target_feature != current_feature:
            return target_feature
        return None

    if not uri.startswith("package:") and not uri.startswith("dart:"):
        resolved = (rel_file.parent / uri).as_posix()
        # Normaliza '..' manualmente via Path.resolve em uma raiz virtual
        normalized_parts: list[str] = []
        for part in resolved.split("/"):
            if part in ("", "."):
                continue
            if part == "..":
                if normalized_parts:
                    normalized_parts.pop()
            else:
                normalized_parts.append(part)
        if len(normalized_parts) >= 3 and normalized_parts[0] == "lib" and normalized_parts[1] == "features":
            target_feature = normalized_parts[2]
            if target_feature != current_feature:
                return target_feature
    return None


def audit_lib_file(
    file_path: Path,
    app_dir: Path,
    rel_app: str,
    package_name: str,
    report: AppAuditReport,
) -> None:
    rel_inside = file_path.relative_to(app_dir)
    rel_posix = rel_inside.as_posix()
    if is_generated_dart_file(rel_posix):
        return

    report.dart_files_checked += 1
    display_path = f"{rel_app}/{rel_posix}"
    parts = rel_inside.parts

    is_in_core = len(parts) >= 2 and parts[0] == "lib" and parts[1] == "core"
    is_in_features = len(parts) >= 3 and parts[0] == "lib" and parts[1] == "features"
    current_feature = parts[2] if is_in_features else ""
    is_in_theme = len(parts) >= 3 and parts[0] == "lib" and parts[1] == "app" and parts[2] == "theme"
    is_in_shell = len(parts) >= 3 and parts[0] == "lib" and parts[1] == "app" and parts[2] == "shell"
    is_in_localization = any(p in ("localization", "loc", "l10n") for p in parts)

    raw_text = file_path.read_text(encoding="utf-8", errors="replace")
    cleaned = strip_block_comments_preserve_lines(raw_text)

    for line_no, raw_line in enumerate(cleaned.splitlines(), start=1):
        code_part, comment_part = split_code_and_comment(raw_line)
        if not code_part.strip():
            continue

        suppressed = extract_suppressions(comment_part)
        code_no_strings = strip_string_literals(code_part)

        # 1. Proibido dart:html / dart:js / dart:js_util
        if "FLUTTER_LEGACY_WEB_LIB" not in suppressed and LEGACY_WEB_IMPORT_RE.search(code_part):
            report.findings.append(
                Finding(
                    severity="ERROR",
                    code="FLUTTER_LEGACY_WEB_LIB",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Import legado Web proibido (dart:html/dart:js). "
                        "Use package:web atrás de conditional import em lib/core/."
                    ),
                )
            )

        # 2. Acoplamento a dart:io ou package:web fora de lib/core/
        if not is_in_core and "FLUTTER_PLATFORM_COUPLING" not in suppressed:
            plat_match = PLATFORM_IMPORT_RE.search(code_part)
            if plat_match:
                report.findings.append(
                    Finding(
                        severity="ERROR",
                        code="FLUTTER_PLATFORM_COUPLING",
                        path=display_path,
                        line=line_no,
                        message=(
                            f"Import específico de plataforma '{plat_match.group(1)}' fora de lib/core/. "
                            "Isole adaptadores Web/IO atrás de interface + conditional import em lib/core/."
                        ),
                    )
                )

        # 3. Import cross-feature em lib/features/<A>/ -> lib/features/<B>/
        if is_in_features and "FLUTTER_CROSS_FEATURE_IMPORT" not in suppressed:
            uri_match = IMPORT_URI_RE.search(code_part)
            if uri_match:
                target_feat = check_cross_feature_import(
                    uri_match.group(1),
                    current_feature,
                    package_name,
                    rel_inside,
                )
                if target_feat:
                    report.findings.append(
                        Finding(
                            severity="ERROR",
                            code="FLUTTER_CROSS_FEATURE_IMPORT",
                            path=display_path,
                            line=line_no,
                            message=(
                                f"Feature '{current_feature}' importa diretamente '{target_feat}'. "
                                "Integrações opcionais entre módulos devem passar por lib/core/ (RN-MOD-001)."
                            ),
                        )
                    )

        # 4. print() proibido em produção (LGPD)
        if "FLUTTER_PRINT_FORBIDDEN" not in suppressed and PRINT_CALL_RE.search(code_no_strings):
            report.findings.append(
                Finding(
                    severity="ERROR",
                    code="FLUTTER_PRINT_FORBIDDEN",
                    path=display_path,
                    line=line_no,
                    message="Uso de print() proibido em código de produção (risco LGPD / console).",
                )
            )

        # 5. Hardcode de R$ ou BRL fora de localization/l10n
        if (
            not is_in_localization
            and "FLUTTER_HARDCODED_COUNTRY_CURRENCY" not in suppressed
            and HARDCODED_CURRENCY_LITERAL_RE.search(code_part)
        ):
            report.findings.append(
                Finding(
                    severity="ERROR",
                    code="FLUTTER_HARDCODED_COUNTRY_CURRENCY",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Literal de moeda brasileira ('R$' ou 'BRL') hardcoded fora de módulo de localização. "
                        "Use intl + metadados do CountryPack/catálogo de países (ADR-0008)."
                    ),
                )
            )

        # 6. File(path) fora de lib/core/ (incompatível com Web; usar file_selector + XFile)
        if not is_in_core and "FLUTTER_RAW_FILE_IO" not in suppressed and RAW_FILE_CALL_RE.search(code_no_strings):
            report.findings.append(
                Finding(
                    severity="ERROR",
                    code="FLUTTER_RAW_FILE_IO",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Uso direto de File(...) fora de lib/core/. "
                        "Use file_selector + XFile (readAsBytes/openRead) para portabilidade Web/Desktop/Mobile."
                    ),
                )
            )

        # 7. Cor literal fora de lib/app/theme/ (em features ou shell)
        if (
            (is_in_features or is_in_shell)
            and not is_in_theme
            and "FLUTTER_RAW_COLOR_IN_UI" not in suppressed
            and RAW_COLOR_RE.search(code_no_strings)
        ):
            report.findings.append(
                Finding(
                    severity="WARNING",
                    code="FLUTTER_RAW_COLOR_IN_UI",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Cor literal (Color(0x...) ou Colors.*) em UI de feature/shell. "
                        "Use Theme.of(context).colorScheme ou ThemeExtension em lib/app/theme/."
                    ),
                )
            )

        # 8. debugPrint em lib/ (aviso de privacidade)
        if "FLUTTER_DEBUG_PRINT" not in suppressed and DEBUG_PRINT_CALL_RE.search(code_no_strings):
            report.findings.append(
                Finding(
                    severity="WARNING",
                    code="FLUTTER_DEBUG_PRINT",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Uso de debugPrint() em lib/. Garanta que nenhum dado pessoal/clínico ou token "
                        "seja exposto no console do navegador."
                    ),
                )
            )

        # 9. double em variável claramente monetária
        if "FLUTTER_DOUBLE_MONEY" not in suppressed and DOUBLE_MONEY_RE.search(code_no_strings):
            report.findings.append(
                Finding(
                    severity="WARNING",
                    code="FLUTTER_DOUBLE_MONEY",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Campo/variável monetária tipada como double. "
                        "Use inteiros em minor units (int) para valores financeiros (AGENTS.md §4)."
                    ),
                )
            )

        # 10. .toLocal() em lib/features/ (lembrete de fuso IANA / ClinicClock)
        if is_in_features and "FLUTTER_LOCAL_TIME_IN_FEATURE" not in suppressed and LOCAL_TIME_RE.search(code_no_strings):
            report.findings.append(
                Finding(
                    severity="WARNING",
                    code="FLUTTER_LOCAL_TIME_IN_FEATURE",
                    path=display_path,
                    line=line_no,
                    message=(
                        "Uso de .toLocal() em lib/features/. Para datas/horários da clínica, "
                        "use ClinicClock / fuso IANA do tenant (ADR-0006)."
                    ),
                )
            )


def audit_test_file(
    file_path: Path,
    app_dir: Path,
    rel_app: str,
    report: AppAuditReport,
) -> None:
    rel_inside = file_path.relative_to(app_dir)
    display_path = f"{rel_app}/{rel_inside.as_posix()}"
    report.test_files_checked += 1

    raw_text = file_path.read_text(encoding="utf-8", errors="replace")
    cleaned = strip_block_comments_preserve_lines(raw_text)
    lines = cleaned.splitlines()

    for line_no, raw_line in enumerate(lines, start=1):
        code_part, comment_part = split_code_and_comment(raw_line)
        if not code_part.strip():
            continue
        suppressed = extract_suppressions(comment_part)
        if "FLUTTER_SKIP_TEST" in suppressed:
            continue
        code_no_strings = strip_string_literals(code_part)
        if SKIP_ARG_RE.search(code_no_strings):
            # Verifica se há declaração de teste na linha atual ou nas 4 linhas anteriores
            window_start = max(0, line_no - 5)
            window = "\n".join(lines[window_start:line_no])
            if TEST_DECL_RE.search(window):
                report.findings.append(
                    Finding(
                        severity="ERROR",
                        code="FLUTTER_SKIP_TEST",
                        path=display_path,
                        line=line_no,
                        message=(
                            "Teste pulado com 'skip:' detectado. Proibido pular testes "
                            "para mascarar falhas (regra anti-regressão ADR-0007)."
                        ),
                    )
                )


def audit_flutter_app(app_dir: Path, repo_root: Path) -> AppAuditReport:
    try:
        rel_app = app_dir.resolve().relative_to(repo_root.resolve()).as_posix()
    except ValueError:
        rel_app = app_dir.as_posix()

    package_name = read_package_name(app_dir)
    report = AppAuditReport(app_path=rel_app, package_name=package_name)

    audit_analysis_options(app_dir, rel_app, report)

    lib_dir = app_dir / "lib"
    if lib_dir.is_dir():
        for dart_file in sorted(lib_dir.rglob("*.dart")):
            if any(part in IGNORED_DIR_NAMES for part in dart_file.relative_to(app_dir).parts):
                continue
            audit_lib_file(dart_file, app_dir, rel_app, package_name, report)

    test_dir = app_dir / "test"
    if test_dir.is_dir():
        for test_file in sorted(test_dir.rglob("*_test.dart")):
            if any(part in IGNORED_DIR_NAMES for part in test_file.relative_to(app_dir).parts):
                continue
            audit_test_file(test_file, app_dir, rel_app, report)

    return report


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Audita guardrails Flutter em apps/* do monorepo OdontoBit."
    )
    parser.add_argument(
        "--app",
        action="append",
        dest="apps",
        help="Caminho relativo/absoluto de um app Flutter específico (pode repetir).",
    )
    parser.add_argument(
        "--all",
        action="store_true",
        help="Descobre e audita todos os apps Flutter presentes em apps/*.",
    )
    parser.add_argument(
        "--repo-root",
        default=".",
        help="Raiz do monorepo (padrão: diretório atual).",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Trata avisos (WARNING) como falha (exit code 1).",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        dest="as_json",
        help="Emite resultado estruturado em JSON.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    repo_root = Path(args.repo_root).resolve()

    target_dirs: list[Path] = []
    if args.apps:
        for raw_app in args.apps:
            candidate = Path(raw_app)
            if not candidate.is_absolute():
                candidate = (repo_root / candidate).resolve()
            if not candidate.is_dir() or not is_flutter_app_dir(candidate):
                msg = f"[FAIL] '{raw_app}' não é um diretório de app Flutter válido (pubspec.yaml com sdk: flutter ausente)."
                if args.as_json:
                    print(json.dumps({"ok": False, "error": msg}, ensure_ascii=False, indent=2))
                else:
                    print(msg, file=sys.stderr)
                return 1
            target_dirs.append(candidate)
    else:
        target_dirs = discover_flutter_apps(repo_root)

    if not target_dirs:
        msg = "[WARN] Nenhum app Flutter encontrado em apps/*."
        if args.as_json:
            print(json.dumps({"ok": not args.strict, "apps": [], "message": msg}, ensure_ascii=False, indent=2))
        else:
            print(msg)
        return 1 if args.strict else 0

    reports = [audit_flutter_app(app_dir, repo_root) for app_dir in target_dirs]
    total_errors = sum(len(r.errors) for r in reports)
    total_warnings = sum(len(r.warnings) for r in reports)
    ok = total_errors == 0 and (not args.strict or total_warnings == 0)

    if args.as_json:
        payload = {
            "ok": ok,
            "strict": args.strict,
            "total_errors": total_errors,
            "total_warnings": total_warnings,
            "apps": [r.to_dict() for r in reports],
        }
        print(json.dumps(payload, ensure_ascii=False, indent=2))
    else:
        for report in reports:
            status = "OK" if (not report.errors and (not args.strict or not report.warnings)) else "FAIL"
            print(
                f"[{status}] {report.app_path} (pkg: {report.package_name}) — "
                f"{report.dart_files_checked} arquivos lib/, {report.test_files_checked} testes, "
                f"{len(report.errors)} erro(s), {len(report.warnings)} aviso(s)"
            )
            for finding in report.findings:
                print(
                    f"  - [{finding.severity}] {finding.code} {finding.path}:{finding.line} — {finding.message}"
                )

    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
