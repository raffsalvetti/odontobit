#!/usr/bin/env python3
"""Validador estrutural de skills do projeto OdontoBit (.agents/skills/).

Executa checagens determinísticas (Python 3.8+ stdlib puro, sem dependências
externas) para garantir aderência ao sistema de customizações do Antigravity e
às boas práticas de Progressive Disclosure, fronteiras sem colisão e higiene.

Uso:
    python3 .agents/skills/criador-skills-odontobit/scripts/validar_skill.py .agents/skills/<nome>
    python3 .agents/skills/criador-skills-odontobit/scripts/validar_skill.py --all --strict
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass, field
import json
from pathlib import Path
import re
import sys
import unicodedata

ALLOWED_FRONTMATTER_KEYS = {
    "name",
    "description",
    "license",
    "allowed-tools",
    "metadata",
    "compatibility",
}

NAME_RE = re.compile(r"^[a-z0-9-]+$")
FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
MD_LINK_RE = re.compile(r"(?<!!)\[([^\]]+)\]\(([^)]+)\)")
H1_RE = re.compile(r"^#\s+\S+")
TOC_HEADING_RE = re.compile(
    r"^##+\s+(?:sum[aá]rio|[ií]ndice|table of contents|conte[uú]do)\b",
    re.IGNORECASE,
)

TRIGGER_CUES = (
    "use sempre que",
    "use quando",
    "acione quando",
    "ative quando",
    "utilize quando",
    "utilize sempre que",
    "quando o usu",
    "use this skill",
    "use when",
)

CLAUDE_SPECIFIC_PATTERNS = (
    (re.compile(r"\.claude/commands\b"), "referência a '.claude/commands' (específico do Claude Code)"),
    (re.compile(r"\bclaude\s+-p\b"), "referência a 'claude -p' (CLI específico do Claude Code)"),
    (re.compile(r"\bpresent_files\b"), "referência a 'present_files' (ferramenta específica do Claude.ai)"),
)

STOPWORDS_PT_EN = {
    "a", "ao", "aos", "as", "com", "como", "da", "das", "de", "do", "dos",
    "e", "em", "entre", "esta", "este", "na", "nas", "no", "nos", "o", "os",
    "ou", "para", "pela", "pelo", "por", "quando", "que", "se", "sem",
    "sempre", "sobre", "um", "uma", "usar", "use", "usuario", "usuário",
    "skill", "skills", "odontobit", "pedir", "the", "and", "for", "with",
    "when", "this", "that", "from", "into", "your",
}

MAX_NAME_LEN = 64
MAX_DESC_LEN = 1024
MIN_DESC_LEN = 60
MAX_COMPAT_LEN = 500
WARN_SKILL_LINES = 300
MAX_SKILL_LINES = 500
WARN_REF_LINES = 300
TRIGGER_OVERLAP_THRESHOLD = 0.50


@dataclass
class SkillReport:
    skill_dir: Path
    name: str = ""
    description: str = ""
    line_count: int = 0
    ref_count: int = 0
    script_count: int = 0
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    def to_dict(self) -> dict[str, object]:
        return {
            "skill_dir": str(self.skill_dir),
            "name": self.name,
            "description_length": len(self.description),
            "line_count": self.line_count,
            "ref_count": self.ref_count,
            "script_count": self.script_count,
            "errors": list(self.errors),
            "warnings": list(self.warnings),
            "ok": len(self.errors) == 0,
        }


def _strip_quotes(value: str) -> str:
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
        return value[1:-1]
    return value


def parse_frontmatter(content: str) -> tuple[dict[str, object] | None, str, str | None]:
    """Extrai e faz parse do frontmatter YAML em stdlib puro.

    Retorna (dict_ou_None, corpo_markdown, erro_ou_None).
    """
    normalized = content.replace("\r\n", "\n")
    if not normalized.startswith("---\n"):
        return None, normalized, "SKILL.md não inicia com frontmatter YAML ('---')."

    lines = normalized.split("\n")
    end_idx = None
    for idx in range(1, len(lines)):
        if lines[idx].strip() == "---":
            end_idx = idx
            break

    if end_idx is None:
        return None, normalized, "Frontmatter YAML não fechado com '---'."

    fm_lines = lines[1:end_idx]
    body = "\n".join(lines[end_idx + 1 :])

    data: dict[str, object] = {}
    i = 0
    while i < len(fm_lines):
        raw_line = fm_lines[i]
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            i += 1
            continue

        if raw_line[0].isspace():
            return (
                None,
                body,
                f"Linha {i + 2} do frontmatter com indentação inesperada: {raw_line!r}",
            )

        if ":" not in raw_line:
            return (
                None,
                body,
                f"Linha {i + 2} do frontmatter inválida (esperado 'chave: valor'): {raw_line!r}",
            )

        key, raw_val = raw_line.split(":", 1)
        key = key.strip()
        if not key:
            return None, body, f"Linha {i + 2} do frontmatter contém chave vazia."

        val = raw_val.strip()

        # Bloco escalar YAML (>, >-, >+, |, |-, |+)
        if val in (">", ">-", ">+", "|", "|-", "|+"):
            is_folded = val.startswith(">")
            block_lines: list[str] = []
            i += 1
            block_indent: int | None = None
            while i < len(fm_lines):
                sub = fm_lines[i]
                if not sub.strip():
                    block_lines.append("")
                    i += 1
                    continue
                indent = len(sub) - len(sub.lstrip(" "))
                if indent == 0:
                    break
                if block_indent is None:
                    block_indent = indent
                block_lines.append(sub[min(indent, block_indent) :])
                i += 1

            if is_folded:
                paragraphs: list[str] = []
                current: list[str] = []
                for bl in block_lines:
                    if bl == "":
                        if current:
                            paragraphs.append(" ".join(current))
                            current = []
                    else:
                        current.append(bl.strip())
                if current:
                    paragraphs.append(" ".join(current))
                data[key] = "\n\n".join(paragraphs).strip()
            else:
                data[key] = "\n".join(block_lines).strip()
            continue

        # Mapa aninhado simples (ex.: metadata:) ou lista simples
        if val == "":
            nested_lines: list[str] = []
            i += 1
            while i < len(fm_lines):
                sub = fm_lines[i]
                if not sub.strip() or sub.strip().startswith("#"):
                    i += 1
                    continue
                if not sub[0].isspace():
                    break
                nested_lines.append(sub.strip())
                i += 1

            if not nested_lines:
                data[key] = ""
            elif all(nl.startswith("- ") for nl in nested_lines):
                data[key] = [_strip_quotes(nl[2:]) for nl in nested_lines]
            else:
                nested_dict: dict[str, str] = {}
                for nl in nested_lines:
                    if ":" not in nl:
                        return (
                            None,
                            body,
                            f"Bloco aninhado inválido sob '{key}': {nl!r}",
                        )
                    nk, nv = nl.split(":", 1)
                    nested_dict[nk.strip()] = _strip_quotes(nv)
                data[key] = nested_dict
            continue

        # Valor inline (pode ter continuação indentada)
        if val.startswith("[") and val.endswith("]"):
            inner = val[1:-1].strip()
            items = [_strip_quotes(part) for part in inner.split(",") if part.strip()]
            data[key] = items
            i += 1
            continue

        parts = [_strip_quotes(val)]
        i += 1
        while i < len(fm_lines):
            sub = fm_lines[i]
            if not sub.strip():
                i += 1
                continue
            if not sub[0].isspace():
                break
            parts.append(sub.strip())
            i += 1

        data[key] = " ".join(parts).strip()

    return data, body, None


def iter_non_code_lines(text: str) -> list[tuple[int, str]]:
    """Retorna (numero_linha_1based, texto) ignorando blocos de código cercados."""
    result: list[tuple[int, str]] = []
    in_fence = False
    fence_char = ""
    fence_len = 0

    for lineno, line in enumerate(text.splitlines(), start=1):
        match = FENCE_RE.match(line)
        if match:
            token = match.group(1)
            if not in_fence:
                in_fence = True
                fence_char = token[0]
                fence_len = len(token)
                continue
            if token[0] == fence_char and len(token) >= fence_len and line.strip() == token:
                in_fence = False
                fence_char = ""
                fence_len = 0
                continue
        if not in_fence:
            result.append((lineno, line))
    return result


def extract_relative_links(md_text: str) -> list[tuple[int, str]]:
    """Extrai links Markdown relativos ignorando URLs externas, âncoras e code fences."""
    links: list[tuple[int, str]] = []
    for lineno, line in iter_non_code_lines(md_text):
        for _, raw_target in MD_LINK_RE.findall(line):
            target = raw_target.strip().split()[0]
            if not target or target.startswith("#"):
                continue
            if re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*:", target):
                continue
            clean_target = target.split("#", 1)[0].split("?", 1)[0]
            if clean_target:
                links.append((lineno, clean_target))
    return links


def normalize_tokens(text: str) -> set[str]:
    """Tokeniza texto em palavras normalizadas (sem acentos e stopwords)."""
    decomposed = unicodedata.normalize("NFKD", text.lower())
    ascii_text = "".join(ch for ch in decomposed if not unicodedata.combining(ch))
    tokens = re.findall(r"[a-z0-9_-]{3,}", ascii_text)
    return {tok for tok in tokens if tok not in STOPWORDS_PT_EN}


def jaccard_similarity(a: set[str], b: set[str]) -> float:
    if not a or not b:
        return 0.0
    union = a | b
    if not union:
        return 0.0
    return len(a & b) / len(union)


def validate_skill_dir(skill_dir: Path) -> SkillReport:
    """Executa todas as validações determinísticas em uma pasta de skill."""
    skill_dir = skill_dir.resolve()
    report = SkillReport(skill_dir=skill_dir)

    if not skill_dir.exists() or not skill_dir.is_dir():
        report.errors.append(f"Diretório de skill não encontrado: {skill_dir}")
        return report

    skill_md = skill_dir / "SKILL.md"
    if not skill_md.is_file():
        report.errors.append(f"Arquivo obrigatório SKILL.md ausente em {skill_dir}")
        return report

    raw_content = skill_md.read_text(encoding="utf-8")
    report.line_count = len(raw_content.splitlines())

    frontmatter, body, fm_error = parse_frontmatter(raw_content)
    if fm_error or frontmatter is None:
        report.errors.append(fm_error or "Falha desconhecida ao ler frontmatter YAML.")
        return report

    # 1. Chaves permitidas no frontmatter
    unexpected = sorted(set(frontmatter.keys()) - ALLOWED_FRONTMATTER_KEYS)
    if unexpected:
        allowed_str = ", ".join(sorted(ALLOWED_FRONTMATTER_KEYS))
        report.errors.append(
            f"Chave(s) não permitida(s) no frontmatter: {', '.join(unexpected)} "
            f"(permitidas: {allowed_str})."
        )

    # 2. Campo 'name'
    raw_name = frontmatter.get("name")
    if not isinstance(raw_name, str) or not raw_name.strip():
        report.errors.append("Campo obrigatório 'name' ausente ou vazio no frontmatter.")
    else:
        name = raw_name.strip()
        report.name = name
        if not NAME_RE.match(name) or name.startswith("-") or name.endswith("-") or "--" in name:
            report.errors.append(
                f"Campo 'name' ('{name}') deve estar em kebab-case válido "
                "(apenas a-z, 0-9 e hífen simples)."
            )
        if len(name) > MAX_NAME_LEN:
            report.errors.append(
                f"Campo 'name' excede {MAX_NAME_LEN} caracteres ({len(name)})."
            )
        if name != skill_dir.name:
            report.errors.append(
                f"Divergência entre frontmatter name ('{name}') e nome da pasta ('{skill_dir.name}')."
            )

    # 3. Campo 'description'
    raw_desc = frontmatter.get("description")
    if not isinstance(raw_desc, str) or not raw_desc.strip():
        report.errors.append("Campo obrigatório 'description' ausente ou vazio no frontmatter.")
    else:
        desc = raw_desc.strip()
        report.description = desc
        if "<" in desc or ">" in desc:
            report.errors.append("Campo 'description' não pode conter '<' ou '>'.")
        if len(desc) > MAX_DESC_LEN:
            report.errors.append(
                f"Campo 'description' excede {MAX_DESC_LEN} caracteres ({len(desc)})."
            )
        if len(desc) < MIN_DESC_LEN:
            report.warnings.append(
                f"Campo 'description' muito curto ({len(desc)} chars); "
                "inclua o que a skill faz e quando deve ser acionada."
            )
        lower_desc = desc.lower()
        if not any(cue in lower_desc for cue in TRIGGER_CUES):
            report.warnings.append(
                "Campo 'description' não explicita gatilho de ativação "
                "(ex.: 'Use sempre que...' ou 'Use quando...')."
            )

    # 4. Campo opcional 'compatibility'
    if "compatibility" in frontmatter:
        compat = frontmatter["compatibility"]
        if not isinstance(compat, str):
            report.errors.append("Campo 'compatibility' deve ser string.")
        elif len(compat) > MAX_COMPAT_LEN:
            report.errors.append(
                f"Campo 'compatibility' excede {MAX_COMPAT_LEN} caracteres ({len(compat)})."
            )

    # 5. Corpo e Progressive Disclosure
    if not body.strip():
        report.errors.append("Corpo de instruções em SKILL.md está vazio.")
    else:
        non_code = iter_non_code_lines(body)
        if not any(H1_RE.match(line) for _, line in non_code):
            report.warnings.append("SKILL.md não possui título principal H1 ('# ...').")

        if report.line_count > MAX_SKILL_LINES:
            report.errors.append(
                f"SKILL.md tem {report.line_count} linhas (limite máximo: {MAX_SKILL_LINES}); "
                "mova detalhes extensos para references/."
            )
        elif report.line_count > WARN_SKILL_LINES:
            report.warnings.append(
                f"SKILL.md tem {report.line_count} linhas (recomendado <= {WARN_SKILL_LINES}); "
                "avalie extrair detalhes para references/."
            )

        # Checar vazamento de instruções exclusivas do Claude Code no SKILL.md
        for lineno, line in non_code:
            for pattern, reason in CLAUDE_SPECIFIC_PATTERNS:
                if pattern.search(line):
                    report.warnings.append(
                        f"SKILL.md (corpo linha ~{lineno}): {reason}; adapte para Antigravity."
                    )

    # 6. Links relativos em SKILL.md e rastreio de referências usadas
    referenced_paths: set[Path] = set()
    for lineno, target in extract_relative_links(raw_content):
        resolved = (skill_dir / target).resolve()
        if not resolved.exists():
            report.errors.append(
                f"SKILL.md:{lineno}: link relativo quebrado para '{target}'."
            )
        else:
            referenced_paths.add(resolved)

    # 7. Auditoria de references/
    refs_dir = skill_dir / "references"
    if refs_dir.is_dir():
        ref_files = sorted(p for p in refs_dir.rglob("*.md") if p.is_file())
        report.ref_count = len(ref_files)
        for ref_file in ref_files:
            rel_ref = ref_file.relative_to(refs_dir)
            if len(rel_ref.parts) > 1:
                report.warnings.append(
                    f"references/{rel_ref.as_posix()}: aninhamento > 1 nível em references/ "
                    "(prefira arquivos diretos sob references/)."
                )
            if ref_file.resolve() not in referenced_paths:
                report.warnings.append(
                    f"references/{rel_ref.as_posix()}: arquivo órfão não linkado a partir de SKILL.md."
                )

            ref_text = ref_file.read_text(encoding="utf-8")
            ref_lines = ref_text.splitlines()
            if len(ref_lines) > WARN_REF_LINES:
                has_toc = any(
                    TOC_HEADING_RE.match(line) for _, line in iter_non_code_lines(ref_text)
                )
                if not has_toc:
                    report.warnings.append(
                        f"references/{rel_ref.as_posix()}: arquivo extenso ({len(ref_lines)} linhas) "
                        "sem seção de Sumário/Índice."
                    )

            for lineno, target in extract_relative_links(ref_text):
                resolved = (ref_file.parent / target).resolve()
                if not resolved.exists():
                    report.errors.append(
                        f"references/{rel_ref.as_posix()}:{lineno}: link relativo quebrado para '{target}'."
                    )

    # 8. Auditoria de scripts/*.py (sintaxe válida)
    scripts_dir = skill_dir / "scripts"
    if scripts_dir.is_dir():
        py_scripts = sorted(p for p in scripts_dir.glob("*.py") if p.is_file())
        report.script_count = len(py_scripts)
        for script_path in py_scripts:
            source = script_path.read_text(encoding="utf-8")
            try:
                compile(source, str(script_path), "exec")
            except SyntaxError as exc:
                report.errors.append(
                    f"scripts/{script_path.name}:{exc.lineno}: erro de sintaxe Python ({exc.msg})."
                )

    return report


def validate_cross_skill_conflicts(reports: list[SkillReport]) -> tuple[list[str], list[str]]:
    """Audita colisões de nome e sobreposição alta de gatilhos entre skills irmãs."""
    errors: list[str] = []
    warnings: list[str] = []

    seen_names: dict[str, Path] = {}
    for rep in reports:
        if not rep.name:
            continue
        if rep.name in seen_names:
            errors.append(
                f"Nome de skill duplicado '{rep.name}' em {seen_names[rep.name]} e {rep.skill_dir}."
            )
        else:
            seen_names[rep.name] = rep.skill_dir

    valid_descs = [rep for rep in reports if rep.name and rep.description]
    tokens_by_skill = {rep.name: normalize_tokens(rep.description) for rep in valid_descs}

    for i in range(len(valid_descs)):
        for j in range(i + 1, len(valid_descs)):
            rep_a = valid_descs[i]
            rep_b = valid_descs[j]
            sim = jaccard_similarity(tokens_by_skill[rep_a.name], tokens_by_skill[rep_b.name])
            if sim >= TRIGGER_OVERLAP_THRESHOLD:
                warnings.append(
                    f"Sobreposição alta de gatilhos ({sim:.0%}) entre '{rep_a.name}' e '{rep_b.name}'; "
                    "torne as fronteiras em 'description' mais distintas para evitar ambiguidade de disparo."
                )

    return errors, warnings


def discover_skill_dirs(skills_root: Path) -> list[Path]:
    """Lista todas as pastas de skills sob .agents/skills/."""
    if not skills_root.is_dir():
        return []
    return sorted(
        child
        for child in skills_root.iterdir()
        if child.is_dir() and not child.name.startswith(".") and child.name != "__pycache__"
    )


def find_default_skills_root() -> Path:
    """Encontra .agents/skills a partir do CWD ou do diretório do próprio script."""
    cwd_candidate = Path.cwd() / ".agents" / "skills"
    if cwd_candidate.is_dir():
        return cwd_candidate
    return Path(__file__).resolve().parents[2]


def print_human_report(
    reports: list[SkillReport],
    cross_errors: list[str],
    cross_warnings: list[str],
    strict: bool,
) -> int:
    total_errors = len(cross_errors) + sum(len(r.errors) for r in reports)
    total_warnings = len(cross_warnings) + sum(len(r.warnings) for r in reports)

    print("Validação de Skills — OdontoBit")
    print("=" * 72)
    for rep in reports:
        status = "OK" if not rep.errors else "ERRO"
        if not rep.errors and rep.warnings and strict:
            status = "AVISO (strict)"
        label = rep.name or rep.skill_dir.name
        print(
            f"[{status}] {label} | SKILL.md: {rep.line_count} linhas | "
            f"desc: {len(rep.description)} chars | refs: {rep.ref_count} | scripts: {rep.script_count}"
        )
        for err in rep.errors:
            print(f"  - ERRO: {err}")
        for warn in rep.warnings:
            print(f"  - AVISO: {warn}")

    if cross_errors or cross_warnings:
        print("-" * 72)
        print("Auditoria Cruzada (.agents/skills/):")
        for err in cross_errors:
            print(f"  - ERRO: {err}")
        for warn in cross_warnings:
            print(f"  - AVISO: {warn}")

    print("=" * 72)
    failed = total_errors > 0 or (strict and total_warnings > 0)
    verdict = "[FALHA]" if failed else "[OK]"
    print(
        f"{verdict} {len(reports)} skill(s) analisada(s) | "
        f"{total_errors} erro(s) | {total_warnings} aviso(s)"
        + (" | modo: --strict" if strict else "")
    )
    return 1 if failed else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Valida estrutura, frontmatter, links e fronteiras de skills do OdontoBit."
    )
    parser.add_argument(
        "skill_path",
        nargs="?",
        help="Caminho da pasta da skill (ex.: .agents/skills/minha-skill). Omita se usar --all.",
    )
    parser.add_argument(
        "--all",
        action="store_true",
        help="Valida todas as skills em .agents/skills/ e executa auditoria cruzada de colisão.",
    )
    parser.add_argument(
        "--skills-root",
        default=None,
        help="Diretório raiz de skills ao usar --all (padrão: .agents/skills).",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Trata avisos também como falha (exit code 1).",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        dest="as_json",
        help="Emite resultado estruturado em JSON.",
    )
    args = parser.parse_args(argv)

    if not args.all and not args.skill_path:
        parser.error("Informe <skill_path> ou use --all.")

    reports: list[SkillReport] = []
    cross_errors: list[str] = []
    cross_warnings: list[str] = []

    if args.all:
        skills_root = Path(args.skills_root).resolve() if args.skills_root else find_default_skills_root()
        skill_dirs = discover_skill_dirs(skills_root)
        if not skill_dirs:
            print(f"[FALHA] Nenhuma pasta de skill encontrada em {skills_root}", file=sys.stderr)
            return 1
        reports = [validate_skill_dir(d) for d in skill_dirs]
        cross_errors, cross_warnings = validate_cross_skill_conflicts(reports)
    else:
        target_dir = Path(args.skill_path).resolve()
        target_report = validate_skill_dir(target_dir)
        reports = [target_report]

        # Se a skill estiver dentro de uma pasta de skills com irmãs, checa colisão apenas envolvendo a skill alvo
        parent_dir = target_dir.parent
        sibling_dirs = [d for d in discover_skill_dirs(parent_dir) if d.resolve() != target_dir]
        if sibling_dirs and target_report.name:
            sibling_reports = [validate_skill_dir(d) for d in sibling_dirs]
            all_ce, all_cw = validate_cross_skill_conflicts([target_report] + sibling_reports)
            cross_errors = [msg for msg in all_ce if f"'{target_report.name}'" in msg]
            cross_warnings = [msg for msg in all_cw if f"'{target_report.name}'" in msg]

    total_errors = len(cross_errors) + sum(len(r.errors) for r in reports)
    total_warnings = len(cross_warnings) + sum(len(r.warnings) for r in reports)
    failed = total_errors > 0 or (args.strict and total_warnings > 0)

    if args.as_json:
        payload = {
            "ok": not failed,
            "strict": args.strict,
            "skills": [r.to_dict() for r in reports],
            "cross_errors": cross_errors,
            "cross_warnings": cross_warnings,
        }
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return 1 if failed else 0

    return print_human_report(reports, cross_errors, cross_warnings, args.strict)


if __name__ == "__main__":
    sys.exit(main())
