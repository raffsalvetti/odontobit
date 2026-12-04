#!/usr/bin/env python3
"""Validador estrutural da especificação funcional e do backlog MVP do OdontoBit.

Verifica:
1. Definições duplicadas de IDs (RF-*, RN-*, RNF-*) na especificação funcional.
2. Lacunas na numeração sequencial por prefixo em docs/especificacao-funcional/ (aviso).
3. Códigos MOD-* não cadastrados no catálogo oficial (doc 01) em docs/especificacao-funcional/ e docs/mvp/.
4. Prioridades fora do padrão MoSCoW (Essencial, Importante, Desejável) em tabelas RF-*.
5. Sincronia entre docs/README.md e os arquivos em docs/especificacao-funcional/ e docs/mvp/.
6. Validação cruzada de docs/mvp/:
   - Definições duplicadas ou lacunas de Épicos (EP-NN) e Histórias de Usuário (US-NN-MM).
   - Consistência entre prefixo do épico em US-NN-MM e EP-NN definido.
   - Referências inválidas/órfãs a RF-*, RN-*, RNF-*, MOD-*, EP-* ou US-* em docs/mvp/.
   - Cobertura completa dos IDs da especificação (RF-*, RN-*, RNF-*) pelo backlog em docs/mvp/ (aviso).
   - Sincronia de links em docs/mvp/README.md.
"""

from __future__ import annotations

import argparse
from collections import defaultdict
from pathlib import Path
import re
import sys

VALID_PRIORITIES = {"Essencial", "Importante", "Desejável"}

# Especificação funcional
TABLE_DEF_RE = re.compile(
    r"^\|\s*`((?:RF|RN|RNF)-[A-Z]+-\d{3})`\s*\|(.*)\|\s*$"
)
BULLET_DEF_RE = re.compile(
    r"^\s*[-*]\s+\*\*`((?:RF|RN|RNF)-[A-Z]+-\d{3})`"
)
MOD_CATALOG_RE = re.compile(r"^\|\s*`(MOD-[A-Z]+)`\s*\|")
MOD_MENTION_RE = re.compile(r"\bMOD-[A-Z]+\b")
REQ_MENTION_RE = re.compile(r"\b(?:RF|RN|RNF)-[A-Z]+-\d{3}\b")
REQ_RANGE_RE = re.compile(
    r"`((?:RF|RN|RNF)-[A-Z]+)-(\d{3})`\s+a\s+`\1-(\d{3})`"
)

# Backlog MVP
EP_DEF_RE = re.compile(r"^##+\s+`(EP-\d{2})`")
US_HEADING_DEF_RE = re.compile(r"^###\s+`(US-\d{2}-\d{2})`")
US_TABLE_DEF_RE = re.compile(r"^\|\s*`(US-\d{2}-\d{2})`\s*\|")
EP_MENTION_RE = re.compile(r"\bEP-\d{2}\b")
US_MENTION_RE = re.compile(r"\bUS-\d{2}-\d{2}\b")

# Links em READMEs
README_SPEC_LINK_RE = re.compile(r"\((especificacao-funcional/[^)]+\.md)\)")
README_MVP_LINK_RE = re.compile(r"\((mvp/[^)]+\.md)\)")
MVP_README_LOCAL_LINK_RE = re.compile(r"\((\d{2}-[^)]+\.md)\)")


def find_repo_root(start: Path) -> Path:
    for candidate in [start, *start.parents]:
        if (candidate / "docs" / "especificacao-funcional").is_dir():
            return candidate
    raise FileNotFoundError(
        "Diretório 'docs/especificacao-funcional' não encontrado a partir de "
        f"{start}"
    )


def load_canonical_modules(doc01: Path) -> set[str]:
    modules: set[str] = set()
    if not doc01.exists():
        return modules
    for line in doc01.read_text(encoding="utf-8").splitlines():
        match = MOD_CATALOG_RE.match(line)
        if match:
            modules.add(match.group(1))
    return modules


def expand_req_ranges(line: str) -> set[str]:
    expanded: set[str] = set()
    for match in REQ_RANGE_RE.finditer(line):
        prefix, start_str, end_str = match.group(1), match.group(2), match.group(3)
        start_num, end_num = int(start_str), int(end_str)
        if start_num <= end_num:
            for num in range(start_num, end_num + 1):
                expanded.add(f"{prefix}-{num:03d}")
    return expanded


def validate_mvp(
    repo_root: Path,
    mvp_dir: Path,
    canonical_req_ids: set[str],
    canonical_modules: set[str],
    errors: list[str],
    warnings: list[str],
) -> dict[str, int]:
    mvp_files = sorted(mvp_dir.glob("*.md"))
    if not mvp_files:
        warnings.append(f"Nenhum arquivo .md encontrado em {mvp_dir}")
        return {"mvp_files": 0, "EP": 0, "US": 0, "covered_reqs": 0}

    ep_defs: dict[str, list[tuple[str, int]]] = defaultdict(list)
    us_defs: dict[str, list[tuple[str, int]]] = defaultdict(list)
    referenced_reqs: set[str] = set()
    ep_mentions: list[tuple[str, str, int]] = []
    us_mentions: list[tuple[str, str, int]] = []

    for path in mvp_files:
        rel_name = path.relative_to(repo_root).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()

        for lineno, line in enumerate(lines, start=1):
            # Definições de EP e US
            ep_match = EP_DEF_RE.match(line)
            if ep_match:
                ep_defs[ep_match.group(1)].append((rel_name, lineno))

            us_h_match = US_HEADING_DEF_RE.match(line)
            if us_h_match:
                us_defs[us_h_match.group(1)].append((rel_name, lineno))

            us_t_match = US_TABLE_DEF_RE.match(line)
            if us_t_match:
                us_defs[us_t_match.group(1)].append((rel_name, lineno))

            # Valida referências a MOD-*
            if canonical_modules:
                for mod in MOD_MENTION_RE.findall(line):
                    if mod not in canonical_modules:
                        errors.append(
                            f"{rel_name}:{lineno}: módulo desconhecido '{mod}' "
                            "(não listado no catálogo do doc 01)"
                        )

            # Valida referências a RF-*, RN-*, RNF-* (diretas e intervalos)
            line_reqs = set(REQ_MENTION_RE.findall(line)) | expand_req_ranges(line)
            for req_id in sorted(line_reqs):
                if req_id not in canonical_req_ids:
                    errors.append(
                        f"{rel_name}:{lineno}: requisito desconhecido '{req_id}' "
                        "(não definido em docs/especificacao-funcional/)"
                    )
                else:
                    referenced_reqs.add(req_id)

            # Coleta menções a EP-* e US-* para validar após mapear todas as definições
            for ep_id in EP_MENTION_RE.findall(line):
                ep_mentions.append((ep_id, rel_name, lineno))
            for us_id in US_MENTION_RE.findall(line):
                us_mentions.append((us_id, rel_name, lineno))

    # Duplicidades de EP e US
    for ep_id, locations in sorted(ep_defs.items()):
        if len(locations) > 1:
            loc_str = ", ".join(f"{f}:{ln}" for f, ln in locations)
            errors.append(f"Épico duplicado '{ep_id}' definido em: {loc_str}")

    for us_id, locations in sorted(us_defs.items()):
        if len(locations) > 1:
            loc_str = ", ".join(f"{f}:{ln}" for f, ln in locations)
            errors.append(f"História duplicada '{us_id}' definida em: {loc_str}")

    # Consistência US-NN-MM -> EP-NN existente e lacunas de numeração
    us_by_ep: dict[str, set[int]] = defaultdict(set)
    for us_id, locations in sorted(us_defs.items()):
        _, ep_num, us_num = us_id.split("-")
        parent_ep = f"EP-{ep_num}"
        if parent_ep not in ep_defs:
            rel_name, lineno = locations[0]
            errors.append(
                f"{rel_name}:{lineno}: história '{us_id}' referencia épico "
                f"inexistente '{parent_ep}'"
            )
        us_by_ep[ep_num].add(int(us_num))

    if ep_defs:
        ep_nums = {int(ep.split("-")[1]) for ep in ep_defs}
        missing_eps = sorted(set(range(1, max(ep_nums) + 1)) - ep_nums)
        if missing_eps:
            fmt = ", ".join(f"EP-{n:02d}" for n in missing_eps)
            warnings.append(f"Lacuna de numeração em docs/mvp/ (EP): faltando {fmt}")

    for ep_num, nums in sorted(us_by_ep.items()):
        missing_us = sorted(set(range(1, max(nums) + 1)) - nums)
        if missing_us:
            fmt = ", ".join(f"US-{ep_num}-{n:02d}" for n in missing_us)
            warnings.append(
                f"Lacuna de numeração em docs/mvp/ (EP-{ep_num}): faltando {fmt}"
            )

    # Referências órfãs a EP-* e US-*
    for ep_id, rel_name, lineno in ep_mentions:
        if ep_id not in ep_defs:
            errors.append(
                f"{rel_name}:{lineno}: épico desconhecido '{ep_id}' "
                "(não definido em docs/mvp/)"
            )

    for us_id, rel_name, lineno in us_mentions:
        if us_id not in us_defs:
            errors.append(
                f"{rel_name}:{lineno}: história desconhecida '{us_id}' "
                "(não definida em docs/mvp/)"
            )

    # Cobertura completa da especificação funcional pelo backlog
    uncovered = sorted(canonical_req_ids - referenced_reqs)
    if uncovered:
        warnings.append(
            f"Requisitos da especificação não cobertos em docs/mvp/ "
            f"({len(uncovered)}): {', '.join(uncovered)}"
        )

    # Sincronia de docs/mvp/README.md
    mvp_readme = mvp_dir / "README.md"
    if mvp_readme.exists():
        mvp_readme_text = mvp_readme.read_text(encoding="utf-8")
        linked_local = set(MVP_README_LOCAL_LINK_RE.findall(mvp_readme_text))
        actual_local = {p.name for p in mvp_files if p.name != "README.md"}

        for missing_doc in sorted(actual_local - linked_local):
            warnings.append(
                f"Arquivo 'mvp/{missing_doc}' não está listado em docs/mvp/README.md"
            )
        for broken_doc in sorted(linked_local - actual_local):
            errors.append(
                f"Link quebrado em docs/mvp/README.md: '{broken_doc}' não existe"
            )
    else:
        warnings.append("Arquivo docs/mvp/README.md não encontrado")

    return {
        "mvp_files": len(mvp_files),
        "EP": len(ep_defs),
        "US": len(us_defs),
        "covered_reqs": len(referenced_reqs),
    }


def validate(repo_root: Path) -> tuple[list[str], list[str], dict[str, int]]:
    errors: list[str] = []
    warnings: list[str] = []

    docs_dir = repo_root / "docs"
    spec_dir = docs_dir / "especificacao-funcional"
    mvp_dir = docs_dir / "mvp"
    readme_path = docs_dir / "README.md"

    spec_files = sorted(spec_dir.glob("*.md"))
    if not spec_files:
        errors.append(f"Nenhum arquivo .md encontrado em {spec_dir}")
        return errors, warnings, {}

    canonical_modules = load_canonical_modules(
        spec_dir / "01-visao-geral-e-arquitetura-modular.md"
    )
    if not canonical_modules:
        warnings.append(
            "Não foi possível extrair códigos MOD-* de "
            "01-visao-geral-e-arquitetura-modular.md"
        )

    definitions: dict[str, list[tuple[str, int]]] = defaultdict(list)
    numbers_by_prefix: dict[str, set[int]] = defaultdict(set)
    counts = {"files": len(spec_files), "RF": 0, "RN": 0, "RNF": 0}

    for path in spec_files:
        rel_name = path.relative_to(repo_root).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()

        for lineno, line in enumerate(lines, start=1):
            # 1. Definições em tabela (RF-* / RNF-*)
            table_match = TABLE_DEF_RE.match(line)
            if table_match:
                req_id = table_match.group(1)
                definitions[req_id].append((rel_name, lineno))
                kind, prefix_mod, num_str = req_id.split("-")
                counts[kind] += 1
                numbers_by_prefix[f"{kind}-{prefix_mod}"].add(int(num_str))

                # Valida prioridade MoSCoW apenas para tabelas RF-*
                if kind == "RF":
                    cells = [c.strip() for c in line.strip().strip("|").split("|")]
                    if len(cells) >= 3:
                        priority = cells[-1]
                        if priority not in VALID_PRIORITIES:
                            errors.append(
                                f"{rel_name}:{lineno}: prioridade inválida "
                                f"'{priority}' em {req_id} "
                                f"(esperado: {', '.join(sorted(VALID_PRIORITIES))})"
                            )

            # 2. Definições em lista (RN-*)
            bullet_match = BULLET_DEF_RE.match(line)
            if bullet_match:
                req_id = bullet_match.group(1)
                definitions[req_id].append((rel_name, lineno))
                kind, prefix_mod, num_str = req_id.split("-")
                counts[kind] += 1
                numbers_by_prefix[f"{kind}-{prefix_mod}"].add(int(num_str))

            # 3. Referências a módulos MOD-*
            if canonical_modules:
                for mod in MOD_MENTION_RE.findall(line):
                    if mod not in canonical_modules:
                        errors.append(
                            f"{rel_name}:{lineno}: módulo desconhecido '{mod}' "
                            "(não listado no catálogo do doc 01)"
                        )

    # Checa IDs duplicados
    for req_id, locations in sorted(definitions.items()):
        if len(locations) > 1:
            loc_str = ", ".join(f"{f}:{ln}" for f, ln in locations)
            errors.append(f"ID duplicado '{req_id}' definido em: {loc_str}")

    # Checa lacunas na numeração sequencial por prefixo
    for prefix, nums in sorted(numbers_by_prefix.items()):
        expected = set(range(1, max(nums) + 1))
        missing = sorted(expected - nums)
        if missing:
            missing_fmt = ", ".join(f"{prefix}-{n:03d}" for n in missing)
            warnings.append(f"Lacuna de numeração em {prefix}: faltando {missing_fmt}")

    # Checa validação cruzada do backlog em docs/mvp/ (quando presente)
    canonical_req_ids = set(definitions.keys())
    counts["total_reqs"] = len(canonical_req_ids)
    if mvp_dir.is_dir():
        mvp_counts = validate_mvp(
            repo_root,
            mvp_dir,
            canonical_req_ids,
            canonical_modules,
            errors,
            warnings,
        )
        counts.update(mvp_counts)

    # Checa sincronia com docs/README.md (especificacao-funcional/ e mvp/)
    if readme_path.exists():
        readme_text = readme_path.read_text(encoding="utf-8")

        linked_spec = set(README_SPEC_LINK_RE.findall(readme_text))
        actual_spec = {f"especificacao-funcional/{p.name}" for p in spec_files}
        for missing_in_readme in sorted(actual_spec - linked_spec):
            warnings.append(
                f"Arquivo '{missing_in_readme}' não está listado em docs/README.md"
            )
        for broken_link in sorted(linked_spec - actual_spec):
            errors.append(
                f"Link quebrado em docs/README.md: '{broken_link}' não existe"
            )

        linked_mvp = set(README_MVP_LINK_RE.findall(readme_text))
        actual_mvp = (
            {f"mvp/{p.name}" for p in sorted(mvp_dir.glob("*.md"))}
            if mvp_dir.is_dir()
            else set()
        )
        for missing_mvp in sorted(actual_mvp - linked_mvp):
            warnings.append(
                f"Arquivo '{missing_mvp}' não está listado em docs/README.md"
            )
        for broken_mvp in sorted(linked_mvp - actual_mvp):
            errors.append(
                f"Link quebrado em docs/README.md: '{broken_mvp}' não existe"
            )
    else:
        warnings.append("Arquivo docs/README.md não encontrado")

    return errors, warnings, counts


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Valida consistência estrutural da especificação funcional e "
            "rastreabilidade cruzada do backlog MVP do OdontoBit."
        )
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path.cwd(),
        help="Raiz do repositório (padrão: diretório atual).",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Retorna código de erro também quando houver avisos.",
    )
    args = parser.parse_args()

    try:
        repo_root = find_repo_root(args.root.resolve())
    except FileNotFoundError as exc:
        print(f"[ERRO] {exc}", file=sys.stderr)
        return 1

    errors, warnings, counts = validate(repo_root)

    print(
        f"Especificação: {counts.get('files', 0)} arquivos | "
        f"RF: {counts.get('RF', 0)} | "
        f"RN: {counts.get('RN', 0)} | "
        f"RNF: {counts.get('RNF', 0)}"
    )
    if "mvp_files" in counts:
        total_reqs = counts.get("total_reqs", 0)
        covered = counts.get("covered_reqs", 0)
        pct = (covered / total_reqs * 100.0) if total_reqs else 0.0
        print(
            f"Backlog MVP:   {counts.get('mvp_files', 0)} arquivos | "
            f"EP: {counts.get('EP', 0)} | "
            f"US: {counts.get('US', 0)} | "
            f"Cobertura: {covered}/{total_reqs} ({pct:.1f}%)"
        )

    if warnings:
        print(f"\nAvisos ({len(warnings)}):")
        for item in warnings:
            print(f"  [AVISO] {item}")

    if errors:
        print(f"\nErros ({len(errors)}):")
        for item in errors:
            print(f"  [ERRO]  {item}")

    if not errors and not warnings:
        print("\n[OK] Especificação e backlog MVP íntegros e consistentes.")

    if errors or (args.strict and warnings):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
