#!/usr/bin/env python3
"""Testes unitários para auditar_flutter.py (engenharia-flutter-odontobit)."""

from __future__ import annotations

import importlib.util
import io
import json
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
import tempfile
import unittest

SCRIPT_PATH = Path(__file__).resolve().parents[1] / "scripts" / "auditar_flutter.py"
SPEC = importlib.util.spec_from_file_location("auditar_flutter", SCRIPT_PATH)
assert SPEC is not None and SPEC.loader is not None
auditar_flutter = importlib.util.module_from_spec(SPEC)
import sys
sys.modules[SPEC.name] = auditar_flutter
SPEC.loader.exec_module(auditar_flutter)

VALID_PUBSPEC_TEMPLATE = """name: {pkg}
environment:
  sdk: ^3.9.2
dependencies:
  flutter:
    sdk: flutter
"""

VALID_ANALYSIS_OPTIONS = """include: package:flutter_lints/flutter.yaml
analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    avoid_print: error
linter:
  rules:
    avoid_web_libraries_in_flutter: true
"""


def create_flutter_app(root: Path, app_name: str, pkg_name: str | None = None) -> Path:
    app_dir = root / "apps" / app_name
    (app_dir / "lib" / "app" / "theme").mkdir(parents=True, exist_ok=True)
    (app_dir / "lib" / "core" / "storage").mkdir(parents=True, exist_ok=True)
    (app_dir / "lib" / "features" / "patients").mkdir(parents=True, exist_ok=True)
    (app_dir / "test").mkdir(parents=True, exist_ok=True)
    (app_dir / "pubspec.yaml").write_text(
        VALID_PUBSPEC_TEMPLATE.format(pkg=pkg_name or app_name.replace("-", "_")),
        encoding="utf-8",
    )
    (app_dir / "analysis_options.yaml").write_text(VALID_ANALYSIS_OPTIONS, encoding="utf-8")
    return app_dir


class AuditarFlutterTest(unittest.TestCase):
    def test_discovers_multiple_flutter_apps_and_ignores_non_flutter_dirs(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            create_flutter_app(root, "manager", "odontobit")
            create_flutter_app(root, "landingpage", "odontobit_landing")
            # Diretório não-Flutter (ex.: apenas AGENTS.md / Node functions)
            (root / "apps" / "functions-only").mkdir(parents=True, exist_ok=True)
            (root / "apps" / "functions-only" / "AGENTS.md").write_text("# docs\n", encoding="utf-8")

            apps = auditar_flutter.discover_flutter_apps(root)
            names = [p.name for p in apps]
            self.assertEqual(names, ["landingpage", "manager"])

    def test_clean_app_passes_strict_including_web_adapter_in_core_and_theme_colors(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "manager", "odontobit")
            (app / "lib" / "app" / "theme" / "app_theme.dart").write_text(
                "import 'package:flutter/material.dart';\n"
                "const seed = Color(0xFF0B6E99);\n",
                encoding="utf-8",
            )
            (app / "lib" / "core" / "storage" / "storage_web.dart").write_text(
                "import 'package:web/web.dart' as web;\n"
                "String? getItem(String k) => web.window.sessionStorage.getItem(k);\n",
                encoding="utf-8",
            )
            (app / "lib" / "features" / "patients" / "patient_page.dart").write_text(
                "import 'package:flutter/material.dart';\n"
                "import 'package:odontobit/core/storage/storage_web.dart';\n"
                "const int amountMinorUnits = 15000;\n"
                "const bg = Colors.transparent;\n",
                encoding="utf-8",
            )
            (app / "test" / "patient_page_test.dart").write_text(
                "void main() {\n"
                "  testWidgets('CA-01 renders', (tester) async {});\n"
                "}\n",
                encoding="utf-8",
            )

            buf = io.StringIO()
            with redirect_stdout(buf):
                rc = auditar_flutter.main(["--repo-root", str(root), "--all", "--strict", "--json"])
            self.assertEqual(rc, 0, buf.getvalue())
            data = json.loads(buf.getvalue())
            self.assertTrue(data["ok"])
            self.assertEqual(data["total_errors"], 0)
            self.assertEqual(data["total_warnings"], 0)

    def test_detects_platform_coupling_and_legacy_web_libs(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "landingpage", "odontobit_landing")
            (app / "lib" / "features" / "patients" / "bad_platform.dart").write_text(
                "import 'dart:html';\n"
                "import 'dart:io';\n"
                "import 'package:web/web.dart';\n"
                "final f = File('/tmp/a');\n",
                encoding="utf-8",
            )

            report = auditar_flutter.audit_flutter_app(app, root)
            codes = {f.code for f in report.errors}
            self.assertIn("FLUTTER_LEGACY_WEB_LIB", codes)
            self.assertIn("FLUTTER_PLATFORM_COUPLING", codes)
            self.assertIn("FLUTTER_RAW_FILE_IO", codes)

    def test_detects_cross_feature_import(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "manager", "odontobit")
            (app / "lib" / "features" / "financial").mkdir(parents=True, exist_ok=True)
            (app / "lib" / "features" / "patients" / "screen.dart").write_text(
                "import 'package:odontobit/features/financial/invoice.dart';\n"
                "import '../financial/other.dart';\n",
                encoding="utf-8",
            )

            report = auditar_flutter.audit_flutter_app(app, root)
            cross = [f for f in report.errors if f.code == "FLUTTER_CROSS_FEATURE_IMPORT"]
            self.assertEqual(len(cross), 2)

    def test_detects_print_currency_hardcode_and_skip_test(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "manager", "odontobit")
            (app / "lib" / "features" / "patients" / "bad.dart").write_text(
                "void f() {\n"
                "  print('paciente');\n"
                "  final label = 'R$ 100,00';\n"
                "  final code = 'BRL';\n"
                "}\n",
                encoding="utf-8",
            )
            (app / "test" / "bad_test.dart").write_text(
                "void main() {\n"
                "  testWidgets(\n"
                "    'CA-01 skipped',\n"
                "    (tester) async {},\n"
                "    skip: true,\n"
                "  );\n"
                "}\n",
                encoding="utf-8",
            )

            report = auditar_flutter.audit_flutter_app(app, root)
            codes = {f.code for f in report.errors}
            self.assertIn("FLUTTER_PRINT_FORBIDDEN", codes)
            self.assertIn("FLUTTER_HARDCODED_COUNTRY_CURRENCY", codes)
            self.assertIn("FLUTTER_SKIP_TEST", codes)

    def test_detects_warnings_and_honors_justified_suppression(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "manager", "odontobit")
            (app / "lib" / "features" / "patients" / "warn.dart").write_text(
                "import 'package:flutter/material.dart';\n"
                "const c1 = Color(0xFFFF0000);\n"
                "const c2 = Colors.red; // auditar-flutter: ignore FLUTTER_RAW_COLOR_IN_UI — amostra de teste\n"
                "double totalAmount = 10.5;\n"
                "void logIt() { debugPrint('ok'); }\n"
                "DateTime localNow() => DateTime.now().toLocal();\n",
                encoding="utf-8",
            )

            report = auditar_flutter.audit_flutter_app(app, root)
            warn_codes = [f.code for f in report.warnings]
            self.assertEqual(warn_codes.count("FLUTTER_RAW_COLOR_IN_UI"), 1)
            self.assertIn("FLUTTER_DOUBLE_MONEY", warn_codes)
            self.assertIn("FLUTTER_DEBUG_PRINT", warn_codes)
            self.assertIn("FLUTTER_LOCAL_TIME_IN_FEATURE", warn_codes)

    def test_ignores_generated_directory_and_comments(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "manager", "odontobit")
            (app / "lib" / "generated" / "api").mkdir(parents=True, exist_ok=True)
            (app / "lib" / "generated" / "api" / "dto.dart").write_text(
                "double price = 1.0;\nconst cur = 'BRL';\n",
                encoding="utf-8",
            )
            (app / "lib" / "features" / "patients" / "ok.dart").write_text(
                "// Nunca use print('x') nem 'R$' ou Color(0xFF000000) aqui\n"
                "/* print('bloco'); import 'dart:html'; */\n"
                "const info = 'sem print real';\n",
                encoding="utf-8",
            )

            report = auditar_flutter.audit_flutter_app(app, root)
            self.assertEqual(report.findings, [])

    def test_requires_strict_analysis_options(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            app = create_flutter_app(root, "landingpage", "odontobit_landing")
            (app / "analysis_options.yaml").write_text("include: package:flutter_lints/flutter.yaml\n", encoding="utf-8")

            report = auditar_flutter.audit_flutter_app(app, root)
            codes = {f.code for f in report.errors}
            self.assertIn("FLUTTER_STRICT_ANALYZER_MISSING", codes)

    def test_invalid_app_path_returns_nonzero(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            err = io.StringIO()
            with redirect_stderr(err):
                rc = auditar_flutter.main(["--repo-root", tmp, "--app", "apps/nao-existe"])
            self.assertEqual(rc, 1)


if __name__ == "__main__":
    unittest.main()
