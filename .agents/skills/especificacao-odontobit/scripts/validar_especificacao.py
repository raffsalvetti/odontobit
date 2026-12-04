#!/usr/bin/env python3
"""Validador estrutural completo da documentação do OdontoBit em docs/.

Verifica:
1. Especificação funcional (docs/especificacao-funcional/):
   - Definições duplicadas de IDs (RF-*, RN-*, RNF-*).
   - Lacunas na numeração sequencial por prefixo (aviso).
   - Códigos MOD-* não cadastrados no catálogo oficial (doc 01).
   - Prioridades fora do padrão MoSCoW (Essencial, Importante, Desejável) em tabelas RF-*.
   - Referências inválidas/órfãs a ADR-* e links relativos .md quebrados.
2. Backlog MVP (docs/mvp/):
   - Definições duplicadas ou lacunas de Épicos (EP-NN) e Histórias de Usuário (US-NN-MM).
   - Consistência entre prefixo do épico em US-NN-MM e EP-NN definido.
   - Referências inválidas/órfãs a RF-*, RN-*, RNF-*, MOD-*, EP-*, US-* ou ADR-*
     (incluindo intervalos 'X a Y' e compactos 'X..Y', rejeitando intervalos invertidos).
   - Cobertura completa dos IDs da especificação (RF-*, RN-*, RNF-*) pelo backlog (aviso).
   - Links relativos .md quebrados e sincronia de links em docs/mvp/README.md.
3. ADRs (docs/adr/):
   - Padrão de nome de arquivo (NNNN-slug.md), correspondência com o primeiro H1
     (# ADR-NNNN — ...), duplicidades (erro) e lacunas sequenciais (aviso).
   - Metadados obrigatórios (Status válido — incluindo 'Substituído por ADR-XXXX'
     em texto puro, backticks ou link Markdown —, Data AAAA-MM-DD válida e
     Requisitos Relacionados contendo ao menos um ID) e seções obrigatórias
     (Contexto, Decisão, Alternativas Consideradas, Consequências).
   - Referências cruzadas (RF-*, RN-*, RNF-*, MOD-*, EP-*, US-*, ADR-*) e links
     relativos .md em todos os arquivos (inclusive docs/adr/README.md, se existir).
4. Arquitetura técnica (docs/arquitetura/):
   - Referências cruzadas (RF-*, RN-*, RNF-*, MOD-*, EP-*, US-*, ADR-*) e links relativos .md.
5. Sincronia de docs/README.md:
   - Todos os arquivos em especificacao-funcional/, mvp/, arquitetura/ e adr/ listados
     (aviso se faltando) e sem links quebrados (erro).
   - Consistência entre rótulo ADR-NNNN / coluna # (com ou sem backticks) e arquivo
     linkado na tabela de ADRs.
"""

from __future__ import annotations

import argparse
from collections import defaultdict
from collections.abc import Iterator
from datetime import date
from pathlib import Path
import re
import sys

VALID_PRIORITIES = {"Essencial", "Importante", "Desejável"}
VALID_ADR_STATUSES = {"Proposto", "Aceito"}
REQUIRED_ADR_SECTIONS = (
    "Contexto",
    "Decisão",
    "Alternativas Consideradas",
    "Consequências",
)

# Blocos de código cercados (``` ou ~~~)
FENCE_OPEN_RE = re.compile(r"^\s*(`{3,}|~{3,})")

# Especificação funcional
TABLE_DEF_RE = re.compile(
    r"^\|\s*`((?:RF|RN|RNF)-[A-Z]+-\d{3})`\s*\|(.*)\|\s*$"
)
BULLET_DEF_RE = re.compile(
    r"^\s*[-*]\s+\*\*`((?:RF|RN|RNF)-[A-Z]+-\d{3})`"
)
MOD_CATALOG_RE = re.compile(r"^\|\s*`(MOD-[A-Z]+(?:-[A-Z]{2})?)`\s*\|")
MOD_MENTION_RE = re.compile(r"\bMOD-[A-Z]+(?:-[A-Z0-9]+)*\b(?!-[<*])")
REQ_MENTION_RE = re.compile(r"\b(?:RF|RN|RNF)-[A-Z]+-\d{3}\b")
REQ_RANGE_RE = re.compile(
    r"`((?:RF|RN|RNF)-[A-Z]+)-(\d{3})`\s+a\s+`\1-(\d{3})`"
)
REQ_COMPACT_RANGE_RE = re.compile(
    r"\b((?:RF|RN|RNF)-[A-Z]+)-(\d{3})\.\.(\d{3})\b"
)

# Backlog MVP
EP_DEF_RE = re.compile(r"^##+\s+`(EP-\d{2})`")
US_HEADING_DEF_RE = re.compile(r"^###\s+`(US-\d{2}-\d{2})`")
US_TABLE_DEF_RE = re.compile(r"^\|\s*`(US-\d{2}-\d{2})`\s*\|")
EP_MENTION_RE = re.compile(r"\bEP-\d{2}\b")
US_MENTION_RE = re.compile(r"\bUS-\d{2}-\d{2}\b")

# ADRs
ADR_FILENAME_RE = re.compile(r"^(\d{4})-[a-z0-9]+(?:-[a-z0-9]+)*\.md$")
ADR_H1_RE = re.compile(r"^#\s+(ADR-(\d{4}))\s+(?:—|-|:)\s+.+")
ADR_STATUS_RE = re.compile(r"^\s*[-*]\s+\*\*Status:\*\*\s*(.+?)\s*$")
ADR_SUPERSEDED_RE = re.compile(
    r"^Substituído por (?:`?(ADR-\d{4})`?|\[(ADR-\d{4})(?:[:\s—-][^\]]*)?\]\([^)]+\))$"
)
ADR_DATE_RE = re.compile(r"^\s*[-*]\s+\*\*Data:\*\*\s*(.+?)\s*$")
ADR_REQS_RE = re.compile(
    r"^\s*[-*]\s+\*\*Requisitos Relacionados:\*\*\s*(.+?)\s*$"
)
ADR_RELATED_ID_RE = re.compile(
    r"\b(?:(?:RF|RN|RNF)-[A-Z]+-\d{3}|MOD-[A-Z]+(?:-[A-Z]{2})?|EP-\d{2}|US-\d{2}-\d{2})\b"
)
ADR_MENTION_RE = re.compile(r"\bADR-\d{4}\b")
H2_RE = re.compile(r"^##\s+(.+?)\s*$")

# Links em Markdown e READMEs
MD_LINK_RE = re.compile(r"\]\(([^)]+\.md(?:#[^)]*)?)\)")
MVP_README_LOCAL_LINK_RE = re.compile(r"\((\d{2}-[^)]+\.md)\)")
README_ADR_LINK_LINE_RE = re.compile(
    r"\[([^\]]+)\]\((adr/(\d{4})-[^)]+\.md)\)"
)
README_ADR_COL_RE = re.compile(r"^\|\s*`?(\d{4})`?\s*\|")


def iter_non_code_lines(lines: list[str]) -> Iterator[tuple[int, str]]:
    """Itera sobre (lineno, line) ignorando linhas dentro de blocos ``` ou ~~~."""
    fence_char: str | None = None
    fence_len = 0
    for lineno, line in enumerate(lines, start=1):
        if fence_char is None:
            match = FENCE_OPEN_RE.match(line)
            if match:
                marker = match.group(1)
                info_string = line[match.end() :]
                # CommonMark: info string de backtick fence não pode conter '`'
                if marker[0] != "`" or "`" not in info_string:
                    fence_char = marker[0]
                    fence_len = len(marker)
                    continue
            yield lineno, line
        else:
            stripped = line.strip()
            if (
                stripped
                and all(ch == fence_char for ch in stripped)
                and len(stripped) >= fence_len
            ):
                fence_char = None
                fence_len = 0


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
    for _, line in iter_non_code_lines(doc01.read_text(encoding="utf-8").splitlines()):
        match = MOD_CATALOG_RE.match(line)
        if match:
            modules.add(match.group(1))
    return modules


def expand_req_ranges(line: str) -> tuple[set[str], list[str]]:
    """Expande intervalos '`RF-XXX-001` a `RF-XXX-010`' e 'RF-XXX-001..010'.

    Retorna (ids_expandidos, intervalos_invertidos).
    """
    expanded: set[str] = set()
    inverted: list[str] = []
    for regex in (REQ_RANGE_RE, REQ_COMPACT_RANGE_RE):
        for match in regex.finditer(line):
            prefix, start_str, end_str = (
                match.group(1),
                match.group(2),
                match.group(3),
            )
            start_num, end_num = int(start_str), int(end_str)
            if start_num <= end_num:
                for num in range(start_num, end_num + 1):
                    expanded.add(f"{prefix}-{num:03d}")
            else:
                inverted.append(match.group(0))
    return expanded, inverted


def validate_relative_md_links(
    path: Path,
    lines: list[str],
    repo_root: Path,
    errors: list[str],
) -> None:
    rel_name = path.relative_to(repo_root).as_posix()
    for lineno, line in iter_non_code_lines(lines):
        for raw_target in MD_LINK_RE.findall(line):
            if raw_target.startswith(("http://", "https://", "mailto:")):
                continue
            target_file = raw_target.split("#", 1)[0]
            if not target_file:
                continue
            resolved = (path.parent / target_file).resolve()
            if not resolved.exists():
                errors.append(
                    f"{rel_name}:{lineno}: link relativo quebrado '{raw_target}' "
                    "(arquivo de destino não existe)"
                )


def validate_cross_references(
    path: Path,
    lines: list[str],
    repo_root: Path,
    canonical_req_ids: set[str],
    canonical_modules: set[str],
    canonical_eps: set[str] | None,
    canonical_uss: set[str] | None,
    canonical_adrs: set[str] | None,
    errors: list[str],
) -> None:
    rel_name = path.relative_to(repo_root).as_posix()
    for lineno, line in iter_non_code_lines(lines):
        if canonical_modules:
            for mod in MOD_MENTION_RE.findall(line):
                if mod not in canonical_modules:
                    errors.append(
                        f"{rel_name}:{lineno}: módulo desconhecido '{mod}' "
                        "(não listado no catálogo do doc 01)"
                    )

        expanded_reqs, inverted_ranges = expand_req_ranges(line)
        for bad_range in inverted_ranges:
            errors.append(
                f"{rel_name}:{lineno}: intervalo de requisitos invertido '{bad_range}'"
            )

        line_reqs = set(REQ_MENTION_RE.findall(line)) | expanded_reqs
        for req_id in sorted(line_reqs):
            if req_id not in canonical_req_ids:
                errors.append(
                    f"{rel_name}:{lineno}: requisito desconhecido '{req_id}' "
                    "(não definido em docs/especificacao-funcional/)"
                )

        if canonical_eps is not None:
            for ep_id in EP_MENTION_RE.findall(line):
                if ep_id not in canonical_eps:
                    errors.append(
                        f"{rel_name}:{lineno}: épico desconhecido '{ep_id}' "
                        "(não definido em docs/mvp/)"
                    )

        if canonical_uss is not None:
            for us_id in US_MENTION_RE.findall(line):
                if us_id not in canonical_uss:
                    errors.append(
                        f"{rel_name}:{lineno}: história desconhecida '{us_id}' "
                        "(não definida em docs/mvp/)"
                    )

        if canonical_adrs is not None:
            for adr_id in ADR_MENTION_RE.findall(line):
                if adr_id not in canonical_adrs:
                    errors.append(
                        f"{rel_name}:{lineno}: ADR desconhecido '{adr_id}' "
                        "(não definido em docs/adr/)"
                    )

    validate_relative_md_links(path, lines, repo_root, errors)


def validate_adr_mentions(
    files: list[Path],
    repo_root: Path,
    canonical_adrs: set[str],
    errors: list[str],
) -> None:
    for path in files:
        rel_name = path.relative_to(repo_root).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()
        for lineno, line in iter_non_code_lines(lines):
            for adr_id in ADR_MENTION_RE.findall(line):
                if adr_id not in canonical_adrs:
                    errors.append(
                        f"{rel_name}:{lineno}: ADR desconhecido '{adr_id}' "
                        "(não definido em docs/adr/)"
                    )


def validate_mvp(
    repo_root: Path,
    mvp_dir: Path,
    canonical_req_ids: set[str],
    canonical_modules: set[str],
    errors: list[str],
    warnings: list[str],
) -> tuple[dict[str, int], set[str], set[str]]:
    mvp_files = sorted(mvp_dir.glob("*.md"))
    if not mvp_files:
        warnings.append(f"Nenhum arquivo .md encontrado em {mvp_dir}")
        return {"mvp_files": 0, "EP": 0, "US": 0, "covered_reqs": 0}, set(), set()

    ep_defs: dict[str, list[tuple[str, int]]] = defaultdict(list)
    us_defs: dict[str, list[tuple[str, int]]] = defaultdict(list)
    referenced_reqs: set[str] = set()
    ep_mentions: list[tuple[str, str, int]] = []
    us_mentions: list[tuple[str, str, int]] = []

    for path in mvp_files:
        rel_name = path.relative_to(repo_root).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()

        for lineno, line in iter_non_code_lines(lines):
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
            expanded_reqs, inverted_ranges = expand_req_ranges(line)
            for bad_range in inverted_ranges:
                errors.append(
                    f"{rel_name}:{lineno}: intervalo de requisitos invertido '{bad_range}'"
                )

            line_reqs = set(REQ_MENTION_RE.findall(line)) | expanded_reqs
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

        validate_relative_md_links(path, lines, repo_root, errors)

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

    counts = {
        "mvp_files": len(mvp_files),
        "EP": len(ep_defs),
        "US": len(us_defs),
        "covered_reqs": len(referenced_reqs),
    }
    return counts, set(ep_defs.keys()), set(us_defs.keys())


def validate_adrs(
    repo_root: Path,
    adr_dir: Path,
    canonical_req_ids: set[str],
    canonical_modules: set[str],
    canonical_eps: set[str] | None,
    canonical_uss: set[str] | None,
    errors: list[str],
    warnings: list[str],
) -> tuple[dict[str, int], set[str]]:
    all_md_files = sorted(adr_dir.glob("*.md"))
    adr_files = [p for p in all_md_files if p.name != "README.md"]
    adr_readme = adr_dir / "README.md"

    if not adr_files:
        warnings.append(f"Nenhum ADR .md encontrado em {adr_dir}")
        if adr_readme.exists():
            validate_cross_references(
                adr_readme,
                adr_readme.read_text(encoding="utf-8").splitlines(),
                repo_root,
                canonical_req_ids,
                canonical_modules,
                canonical_eps,
                canonical_uss,
                set(),
                errors,
            )
        return {"adr_files": 0}, set()

    adr_defs: dict[str, list[tuple[str, int]]] = defaultdict(list)
    parsed_files: list[tuple[Path, list[str], str | None]] = []
    superseded_refs: list[tuple[str, int, str | None, str]] = []

    for path in adr_files:
        rel_name = path.relative_to(repo_root).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()

        fn_match = ADR_FILENAME_RE.match(path.name)
        file_num: str | None = fn_match.group(1) if fn_match else None
        if not fn_match:
            errors.append(
                f"{rel_name}: nome de arquivo fora do padrão 'NNNN-slug.md'"
            )

        seen_h1 = False
        h1_id: str | None = None
        h1_num: str | None = None
        h1_line: int | None = None
        status_val: str | None = None
        status_line: int | None = None
        date_val: str | None = None
        date_line: int | None = None
        reqs_val: str | None = None
        reqs_line: int | None = None
        sections: set[str] = set()

        for lineno, line in iter_non_code_lines(lines):
            if not seen_h1 and line.startswith("# "):
                seen_h1 = True
                h1_match = ADR_H1_RE.match(line)
                if h1_match:
                    h1_id = h1_match.group(1)
                    h1_num = h1_match.group(2)
                    h1_line = lineno

            if status_val is None:
                st_match = ADR_STATUS_RE.match(line)
                if st_match:
                    status_val = st_match.group(1)
                    status_line = lineno

            if date_val is None:
                dt_match = ADR_DATE_RE.match(line)
                if dt_match:
                    date_val = dt_match.group(1)
                    date_line = lineno

            if reqs_val is None:
                rq_match = ADR_REQS_RE.match(line)
                if rq_match:
                    reqs_val = rq_match.group(1)
                    reqs_line = lineno

            h2_match = H2_RE.match(line)
            if h2_match:
                sections.add(h2_match.group(1))

        if h1_id is None:
            errors.append(
                f"{rel_name}: cabeçalho H1 ausente ou fora do padrão "
                "'# ADR-NNNN — Título'"
            )
        else:
            assert h1_line is not None
            adr_defs[h1_id].append((rel_name, h1_line))
            if file_num is not None and h1_num != file_num:
                errors.append(
                    f"{rel_name}:{h1_line}: divergência entre número do arquivo "
                    f"'{file_num}' e título '{h1_id}'"
                )

        if file_num is not None and h1_id is None:
            adr_defs[f"ADR-{file_num}"].append((rel_name, 1))

        # Metadados obrigatórios (erro bloqueante)
        if status_val is None:
            errors.append(f"{rel_name}: metadado obrigatório 'Status' ausente")
        else:
            assert status_line is not None
            sup_match = ADR_SUPERSEDED_RE.match(status_val)
            if status_val not in VALID_ADR_STATUSES and not sup_match:
                errors.append(
                    f"{rel_name}:{status_line}: Status inválido '{status_val}' "
                    "(esperado: Proposto, Aceito ou 'Substituído por ADR-XXXX')"
                )
            elif sup_match:
                target_adr = sup_match.group(1) or sup_match.group(2)
                assert target_adr is not None
                superseded_refs.append(
                    (rel_name, status_line, h1_id, target_adr)
                )

        if date_val is None:
            errors.append(f"{rel_name}: metadado obrigatório 'Data' ausente")
        else:
            assert date_line is not None
            try:
                if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", date_val):
                    raise ValueError("formato inválido")
                date.fromisoformat(date_val)
            except ValueError:
                errors.append(
                    f"{rel_name}:{date_line}: Data inválida '{date_val}' "
                    "(esperado: AAAA-MM-DD)"
                )

        if reqs_val is None or not reqs_val.strip():
            errors.append(
                f"{rel_name}: metadado obrigatório 'Requisitos Relacionados' ausente"
            )
        elif not ADR_RELATED_ID_RE.search(reqs_val):
            assert reqs_line is not None
            errors.append(
                f"{rel_name}:{reqs_line}: metadado 'Requisitos Relacionados' "
                "deve referenciar ao menos um ID (RF-*, RN-*, RNF-*, MOD-*, EP-* ou US-*)"
            )

        # Seções obrigatórias (erro bloqueante)
        missing_sections = [s for s in REQUIRED_ADR_SECTIONS if s not in sections]
        if missing_sections:
            errors.append(
                f"{rel_name}: seção(ões) obrigatória(s) ausente(s): "
                f"{', '.join(missing_sections)}"
            )

        parsed_files.append((path, lines, h1_id))

    # Duplicidades de ADR-NNNN
    for adr_id, locations in sorted(adr_defs.items()):
        if len(locations) > 1:
            loc_str = ", ".join(f"{f}:{ln}" for f, ln in locations)
            errors.append(f"ADR duplicado '{adr_id}' definido em: {loc_str}")

    canonical_adrs = set(adr_defs.keys())

    # Lacunas sequenciais em docs/adr/ (aviso)
    if canonical_adrs:
        adr_nums = {int(adr.split("-")[1]) for adr in canonical_adrs}
        missing_adrs = sorted(set(range(1, max(adr_nums) + 1)) - adr_nums)
        if missing_adrs:
            fmt = ", ".join(f"ADR-{n:04d}" for n in missing_adrs)
            warnings.append(f"Lacuna de numeração em docs/adr/: faltando {fmt}")

    # Valida referências de substituição (Substituído por ADR-XXXX)
    for rel_name, lineno, self_id, target_adr in superseded_refs:
        if target_adr == self_id:
            errors.append(
                f"{rel_name}:{lineno}: ADR '{self_id}' não pode substituir a si mesmo"
            )
        elif target_adr not in canonical_adrs:
            errors.append(
                f"{rel_name}:{lineno}: Status referencia ADR substituto "
                f"inexistente '{target_adr}'"
            )

    # Valida referências cruzadas e links internos em todos os ADRs
    for path, lines, _ in parsed_files:
        validate_cross_references(
            path,
            lines,
            repo_root,
            canonical_req_ids,
            canonical_modules,
            canonical_eps,
            canonical_uss,
            canonical_adrs,
            errors,
        )

    # Se existir docs/adr/README.md, valida também suas referências e links internos
    if adr_readme.exists():
        validate_cross_references(
            adr_readme,
            adr_readme.read_text(encoding="utf-8").splitlines(),
            repo_root,
            canonical_req_ids,
            canonical_modules,
            canonical_eps,
            canonical_uss,
            canonical_adrs,
            errors,
        )

    return {"adr_files": len(adr_files)}, canonical_adrs


def validate_architecture(
    repo_root: Path,
    arch_dir: Path,
    canonical_req_ids: set[str],
    canonical_modules: set[str],
    canonical_eps: set[str] | None,
    canonical_uss: set[str] | None,
    canonical_adrs: set[str] | None,
    errors: list[str],
    warnings: list[str],
) -> dict[str, int]:
    arch_files = sorted(arch_dir.glob("*.md"))
    if not arch_files:
        warnings.append(f"Nenhum arquivo .md encontrado em {arch_dir}")
        return {"arch_files": 0}

    for path in arch_files:
        lines = path.read_text(encoding="utf-8").splitlines()
        validate_cross_references(
            path,
            lines,
            repo_root,
            canonical_req_ids,
            canonical_modules,
            canonical_eps,
            canonical_uss,
            canonical_adrs,
            errors,
        )

    return {"arch_files": len(arch_files)}


def check_readme_subdir_sync(
    readme_text: str,
    subdir: str,
    actual_files: set[str],
    errors: list[str],
    warnings: list[str],
) -> None:
    pattern = re.compile(rf"\(({re.escape(subdir)}/[^)#]+\.md)(?:#[^)]*)?\)")
    linked_files = set(pattern.findall(readme_text))

    for missing in sorted(actual_files - linked_files):
        warnings.append(
            f"Arquivo '{missing}' não está listado em docs/README.md"
        )
    for broken in sorted(linked_files - actual_files):
        errors.append(
            f"Link quebrado em docs/README.md: '{broken}' não existe"
        )


def validate_readme_adr_rows(
    readme_lines: list[str],
    errors: list[str],
) -> None:
    for lineno, line in iter_non_code_lines(readme_lines):
        matches = list(README_ADR_LINK_LINE_RE.finditer(line))
        if not matches:
            continue

        col_match = README_ADR_COL_RE.match(line)
        if col_match:
            first_link_path = matches[0].group(2)
            first_file_num = matches[0].group(3)
            if col_match.group(1) != first_file_num:
                errors.append(
                    f"docs/README.md:{lineno}: coluna '#`{col_match.group(1)}`' "
                    f"diverge do arquivo linkado '{first_link_path}' "
                    f"(esperado '{first_file_num}')"
                )

        for link_match in matches:
            link_label, link_path, file_num = (
                link_match.group(1),
                link_match.group(2),
                link_match.group(3),
            )
            for label_adr in ADR_MENTION_RE.findall(link_label):
                if label_adr != f"ADR-{file_num}":
                    errors.append(
                        f"docs/README.md:{lineno}: rótulo '{label_adr}' "
                        f"diverge do arquivo linkado '{link_path}' "
                        f"(esperado 'ADR-{file_num}')"
                    )


def validate(repo_root: Path) -> tuple[list[str], list[str], dict[str, int]]:
    errors: list[str] = []
    warnings: list[str] = []

    docs_dir = repo_root / "docs"
    spec_dir = docs_dir / "especificacao-funcional"
    mvp_dir = docs_dir / "mvp"
    adr_dir = docs_dir / "adr"
    arch_dir = docs_dir / "arquitetura"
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

        for lineno, line in iter_non_code_lines(lines):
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

        validate_relative_md_links(path, lines, repo_root, errors)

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
    canonical_eps: set[str] | None = None
    canonical_uss: set[str] | None = None
    mvp_files: list[Path] = []

    if mvp_dir.is_dir():
        mvp_files = sorted(mvp_dir.glob("*.md"))
        mvp_counts, canonical_eps, canonical_uss = validate_mvp(
            repo_root,
            mvp_dir,
            canonical_req_ids,
            canonical_modules,
            errors,
            warnings,
        )
        counts.update(mvp_counts)

    # Checa ADRs em docs/adr/ (quando presente)
    canonical_adrs: set[str] | None = None
    if adr_dir.is_dir():
        adr_counts, canonical_adrs = validate_adrs(
            repo_root,
            adr_dir,
            canonical_req_ids,
            canonical_modules,
            canonical_eps,
            canonical_uss,
            errors,
            warnings,
        )
        counts.update(adr_counts)
        # Valida menções a ADR-* também em especificacao-funcional/ e mvp/
        validate_adr_mentions(spec_files + mvp_files, repo_root, canonical_adrs, errors)

    # Checa documentação de arquitetura técnica em docs/arquitetura/ (quando presente)
    if arch_dir.is_dir():
        arch_counts = validate_architecture(
            repo_root,
            arch_dir,
            canonical_req_ids,
            canonical_modules,
            canonical_eps,
            canonical_uss,
            canonical_adrs,
            errors,
            warnings,
        )
        counts.update(arch_counts)

    # Checa sincronia com docs/README.md (especificacao-funcional/, mvp/, arquitetura/, adr/)
    if readme_path.exists():
        readme_text = readme_path.read_text(encoding="utf-8")
        readme_lines = readme_text.splitlines()
        readme_non_code = "\n".join(
            line for _, line in iter_non_code_lines(readme_lines)
        )

        actual_spec = {f"especificacao-funcional/{p.name}" for p in spec_files}
        actual_mvp = (
            {f"mvp/{p.name}" for p in mvp_files}
            if mvp_dir.is_dir()
            else set()
        )
        actual_arch = (
            {f"arquitetura/{p.name}" for p in sorted(arch_dir.glob("*.md"))}
            if arch_dir.is_dir()
            else set()
        )
        actual_adr = (
            {f"adr/{p.name}" for p in sorted(adr_dir.glob("*.md"))}
            if adr_dir.is_dir()
            else set()
        )

        check_readme_subdir_sync(
            readme_non_code, "especificacao-funcional", actual_spec, errors, warnings
        )
        check_readme_subdir_sync(
            readme_non_code, "mvp", actual_mvp, errors, warnings
        )
        check_readme_subdir_sync(
            readme_non_code, "arquitetura", actual_arch, errors, warnings
        )
        check_readme_subdir_sync(
            readme_non_code, "adr", actual_adr, errors, warnings
        )
        validate_readme_adr_rows(readme_lines, errors)
        validate_relative_md_links(readme_path, readme_lines, repo_root, errors)

        if canonical_adrs is not None:
            validate_adr_mentions([readme_path], repo_root, canonical_adrs, errors)
    else:
        warnings.append("Arquivo docs/README.md não encontrado")

    return errors, warnings, counts


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Valida consistência estrutural e rastreabilidade cruzada da "
            "documentação do OdontoBit (especificação, MVP, arquitetura e ADRs)."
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
    if "arch_files" in counts or "adr_files" in counts:
        print(
            f"Arquitetura:   {counts.get('arch_files', 0)} arquivos | "
            f"ADRs: {counts.get('adr_files', 0)}"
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
        print(
            "\n[OK] Documentação (especificação, backlog MVP, arquitetura e ADRs) "
            "íntegra e consistente."
        )

    if errors or (args.strict and warnings):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
