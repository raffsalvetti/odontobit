#!/usr/bin/env python3
"""Validador determinístico de cobertura de Sprint (RTM Anti-Limbo) — OdontoBit.

Garante a Lei da Conservação de Escopo (Regra dos 100%) entre:
  docs/mvp/01-escopo-e-roadmap-mvp.md (alocação por Sprint)
  -> docs/mvp/02..03-*.md (US-*, critérios numerados AC-1..AC-K e Rastreabilidade RF/RN/RNF)
  -> docs/sprints/sprint-NN/README.md (Matriz de Cobertura de Critérios + Diferimentos Formais)
  -> docs/sprints/sprint-NN/NN-US-*.md (fatias executáveis, CA-NN e Não entra nesta fatia)

Verifica:
1. Cobertura 100% das US-* alocadas à Sprint no roadmap (e ausência de fatias de US fora da Sprint).
2. Presença e integridade da Matriz RTM (## Matriz de Cobertura de Critérios) em sprint-NN/README.md:
   - 100% dos critérios AC-1..AC-K de todas as US-* da Sprint presentes, sem duplicidade nem lacuna;
   - Status válido (COBERTO, PARCIAL, DIFERIDO);
   - Fatias e CA-NN citados existem de fato nos blocos Gherkin das fatias;
   - Itens PARCIAL e DIFERIDO declaram destino explícito; cortes US-XX-YY[a-z] diferidos para
     Sprint M estão registrados na linha da Sprint M em docs/mvp/01-escopo-e-roadmap-mvp.md.
3. Conservação 100% dos requisitos (RF-*, RN-*, RNF-*) da Rastreabilidade de cada US-* da Sprint.
4. Auditoria de "Não entra nesta fatia" (zero itens órfãos, referências a fatias irmãs válidas e
   diferimentos formais sincronizados com README.md e roadmap).
5. Anticolisão estrutural entre fatias da mesma Sprint (ordem NN duplicada, cláusulas vagas de
   migration "se necessário" e criação duplicada do mesmo arquivo 0000N_*.sql).
"""

from __future__ import annotations

import argparse
from collections import defaultdict
from collections.abc import Iterator
from dataclasses import dataclass, field
from pathlib import Path
import re
import sys

VALID_RTM_STATUSES = {"COBERTO", "PARCIAL", "DIFERIDO"}

FENCE_OPEN_RE = re.compile(r"^\s*(`{3,}|~{3,})")
SPRINT_DIR_RE = re.compile(r"^sprint-(\d{2})$")
SLICE_FILENAME_RE = re.compile(
    r"^((\d{2})-(US-\d{2}-\d{2})([a-z])?)-[a-z0-9]+(?:-[a-z0-9]+)*\.md$"
)
SLICE_KEY_RE = re.compile(r"\b(\d{2}-US-\d{2}-\d{2}[a-z]?)\b")

ROADMAP_SPRINT_ROW_RE = re.compile(r"^\|\s*\*\*Sprint\s+(\d+)\*\*\s*\|(.*)\|\s*$")
US_RANGE_RE = re.compile(r"`(US-\d{2})-(\d{2})`\s+a\s+`\1-(\d{2})`")
US_ID_RE = re.compile(r"\b(US-\d{2}-\d{2})\b")
US_SPLIT_ID_RE = re.compile(r"(?<!\d-)\b(US-\d{2}-\d{2}[a-z])\b")
US_PART_EXPLICIT_RE = re.compile(r"`(US-\d{2}-\d{2})`[^,)]*?parte\s+`([a-z])`")
EP_ID_RE = re.compile(r"\b(EP-\d{2})\b")

REQ_ID_RE = re.compile(r"\b(?:RF|RN|RNF)-[A-Z]+-\d{3}\b")
REQ_RANGE_RE = re.compile(r"`((?:RF|RN|RNF)-[A-Z]+)-(\d{3})`\s+a\s+`\1-(\d{3})`")
REQ_COMPACT_RANGE_RE = re.compile(r"\b((?:RF|RN|RNF)-[A-Z]+)-(\d{3})\.\.(\d{3})\b")

US_HEADING_RE = re.compile(r"^###\s+`(US-\d{2}-\d{2})`")
CRITERION_ITEM_RE = re.compile(r"^\s{2}(\d+)\.\s+")
GHERKIN_SCENARIO_CA_RE = re.compile(
    r"^\s*(?:Esquema do Cenário|Cenário):\s*(CA-\d{2})\b"
)
CA_ID_RE = re.compile(r"\b(CA-\d{2})\b")
AC_ID_RE = re.compile(r"^`?AC-(\d+)`?$")

RTM_HEADER_RE = re.compile(r"^##\s+Matriz de Cobertura de Critérios\b", re.IGNORECASE)
H2_RE = re.compile(r"^##\s+")

SLICE_CA_SEGMENT_RE = re.compile(
    r"`?(\d{2}-US-\d{2}-\d{2}[a-z]?)`?\s*\(([^)]+)\)"
)
SPRINT_MENTION_RE = re.compile(r"\bSprints?\s+(\d+)(?:\s*[–-]\s*(\d+))?\b", re.IGNORECASE)
SPRINT_TARGET_DETAIL_RE = re.compile(
    r"\bSprint\s+(\d+)\s*\(([^)]+)\)", re.IGNORECASE
)
EXTERNAL_DEST_RE = re.compile(
    r"(?:apps/landing-page|release\s+futura|p[óo]s-mvp)", re.IGNORECASE
)
DEFERRED_VERB_RE = re.compile(r"\bdiferid[oa]s?\b", re.IGNORECASE)

VAGUE_MIGRATION_RE = re.compile(
    r"(?:migration[^\n.;]*se\s+necess[áa]ri[oa]|se\s+necess[áa]ri[oa][^\n.;]*migration)",
    re.IGNORECASE,
)
MIGRATION_FILE_RE = re.compile(r"\b(\d{5}_[a-z0-9_]+\.sql)\b")
MIGRATION_REUSE_RE = re.compile(
    r"(?:mantendo|j[áa]\s+entreg|reutiliz|criad[ao]s?\s+na|definid[ao]s?\s+na|estende|anterior|existente|da\s+`?\d{2}-US-)",
    re.IGNORECASE,
)


@dataclass
class RoadmapSprint:
    number: int
    epics: set[str] = field(default_factory=set)
    uss: set[str] = field(default_factory=set)
    split_parts: set[str] = field(default_factory=set)


@dataclass
class BacklogStory:
    us_id: str
    source_file: str
    reqs: set[str] = field(default_factory=set)
    criteria: list[int] = field(default_factory=list)


@dataclass
class SliceInfo:
    path: Path
    rel_path: str
    slice_key: str
    order_num: str
    filename_us: str
    header_uss: set[str] = field(default_factory=set)
    cas: set[str] = field(default_factory=set)
    reqs: set[str] = field(default_factory=set)
    entra_lines: list[tuple[int, str]] = field(default_factory=list)
    nao_entra_bullets: list[tuple[int, str]] = field(default_factory=list)


def iter_non_code_lines(lines: list[str]) -> Iterator[tuple[int, str]]:
    """Itera sobre linhas fora de blocos cercados (``` ou ~~~)."""
    fence_char: str | None = None
    fence_len = 0
    for idx, line in enumerate(lines, start=1):
        match = FENCE_OPEN_RE.match(line)
        if match:
            marker = match.group(1)
            if fence_char is None:
                fence_char = marker[0]
                fence_len = len(marker)
                continue
            if marker[0] == fence_char and len(marker) >= fence_len and line.strip() == marker:
                fence_char = None
                fence_len = 0
                continue
        if fence_char is None:
            yield idx, line


def find_repo_root(start: Path) -> Path:
    """Localiza a raiz do monorepo contendo docs/mvp/ e docs/sprints/."""
    for candidate in (start, *start.parents):
        if (candidate / "docs" / "mvp" / "01-escopo-e-roadmap-mvp.md").is_file() and (
            candidate / "docs" / "sprints"
        ).is_dir():
            return candidate
    raise FileNotFoundError(
        f"Não foi possível localizar docs/mvp/01-escopo-e-roadmap-mvp.md e docs/sprints/ a partir de {start}"
    )


def expand_reqs(text: str) -> set[str]:
    """Extrai RF/RN/RNF individuais e expande intervalos 'a' e '..'."""
    reqs = set(REQ_ID_RE.findall(text))
    for match in REQ_RANGE_RE.finditer(text):
        prefix, start_s, end_s = match.group(1), match.group(2), match.group(3)
        start_n, end_n = int(start_s), int(end_s)
        if start_n <= end_n:
            for num in range(start_n, end_n + 1):
                reqs.add(f"{prefix}-{num:03d}")
    for match in REQ_COMPACT_RANGE_RE.finditer(text):
        prefix, start_s, end_s = match.group(1), match.group(2), match.group(3)
        start_n, end_n = int(start_s), int(end_s)
        if start_n <= end_n:
            for num in range(start_n, end_n + 1):
                reqs.add(f"{prefix}-{num:03d}")
    return reqs


def parse_roadmap(roadmap_path: Path) -> dict[int, RoadmapSprint]:
    """Extrai o mapeamento Sprint N -> EP/US/partes de 01-escopo-e-roadmap-mvp.md."""
    sprints: dict[int, RoadmapSprint] = {}
    lines = roadmap_path.read_text(encoding="utf-8").splitlines()
    for _, line in iter_non_code_lines(lines):
        row_match = ROADMAP_SPRINT_ROW_RE.match(line)
        if not row_match:
            continue
        sprint_num = int(row_match.group(1))
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 3:
            continue
        stories_col = cells[2]

        entry = RoadmapSprint(number=sprint_num)
        entry.epics.update(EP_ID_RE.findall(stories_col))
        entry.uss.update(US_ID_RE.findall(stories_col))

        for rmatch in US_RANGE_RE.finditer(stories_col):
            prefix, start_s, end_s = rmatch.group(1), rmatch.group(2), rmatch.group(3)
            start_n, end_n = int(start_s), int(end_s)
            if start_n <= end_n:
                for num in range(start_n, end_n + 1):
                    entry.uss.add(f"{prefix}-{num:02d}")

        entry.split_parts.update(US_SPLIT_ID_RE.findall(stories_col))
        for pmatch in US_PART_EXPLICIT_RE.finditer(stories_col):
            entry.split_parts.add(f"{pmatch.group(1)}{pmatch.group(2)}")

        sprints[sprint_num] = entry
    return sprints


def parse_backlog(mvp_dir: Path, repo_root: Path) -> dict[str, BacklogStory]:
    """Extrai todas as US-*, seus requisitos e critérios numerados de docs/mvp/02..03-*.md."""
    stories: dict[str, BacklogStory] = {}
    for path in sorted(mvp_dir.glob("*.md")):
        if path.name in {"README.md", "01-escopo-e-roadmap-mvp.md"}:
            continue
        rel_path = path.relative_to(repo_root).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()

        current: BacklogStory | None = None
        in_criteria = False

        for _, line in iter_non_code_lines(lines):
            us_match = US_HEADING_RE.match(line)
            if us_match:
                us_id = us_match.group(1)
                current = BacklogStory(us_id=us_id, source_file=rel_path)
                stories[us_id] = current
                in_criteria = False
                continue

            if current is None:
                continue

            if line.startswith("## ") or line.strip() == "---":
                current = None
                in_criteria = False
                continue

            if line.startswith("- **Rastreabilidade:**"):
                current.reqs.update(expand_reqs(line))
                in_criteria = False
                continue

            if line.startswith("- **Critérios de Aceite:**"):
                in_criteria = True
                continue

            if line.startswith("- **"):
                in_criteria = False
                continue

            if in_criteria:
                cmatch = CRITERION_ITEM_RE.match(line)
                if cmatch:
                    current.criteria.append(int(cmatch.group(1)))

    return stories


def parse_slice(slice_path: Path, repo_root: Path) -> SliceInfo | None:
    """Extrai metadados, CA-NN, requisitos, Entra e Não entra de uma fatia."""
    fn_match = SLICE_FILENAME_RE.match(slice_path.name)
    if not fn_match:
        return None

    slice_key = fn_match.group(1)
    order_num = fn_match.group(2)
    filename_us = fn_match.group(3)
    rel_path = slice_path.relative_to(repo_root).as_posix()
    lines = slice_path.read_text(encoding="utf-8").splitlines()

    info = SliceInfo(
        path=slice_path,
        rel_path=rel_path,
        slice_key=slice_key,
        order_num=order_num,
        filename_us=filename_us,
    )
    info.header_uss.add(filename_us)

    # 1. Requisitos e cabeçalho (Entra / Não entra / História-mãe)
    in_header = True
    section_mode: str | None = None  # "entra" | "nao_entra" | None

    for lineno, line in iter_non_code_lines(lines):
        info.reqs.update(expand_reqs(line))

        if H2_RE.match(line):
            in_header = False
            section_mode = None
            continue

        if not in_header:
            continue

        if "História-mãe:" in line:
            part_after = line.split("História-mãe:", 1)[1].split("|", 1)[0]
            info.header_uss.update(US_ID_RE.findall(part_after))

        if re.match(r"^\s*-\s+\*\*Entra nesta fatia", line):
            section_mode = "entra"
            continue
        if re.match(r"^\s*-\s+\*\*Não entra nesta fatia", line):
            section_mode = "nao_entra"
            continue
        if line.startswith("- **") or line.strip() == "---":
            section_mode = None
            continue

        if section_mode == "entra":
            info.entra_lines.append((lineno, line))
        elif section_mode == "nao_entra":
            if re.match(r"^\s{2}-\s+", line):
                info.nao_entra_bullets.append((lineno, line.strip()[2:].strip()))

    # 2. Blocos Gherkin (extrair CA-NN)
    in_gherkin = False
    for line in lines:
        stripped = line.strip()
        if not in_gherkin:
            if stripped.startswith("```gherkin"):
                in_gherkin = True
            continue
        if stripped.startswith("```"):
            in_gherkin = False
            continue
        ca_match = GHERKIN_SCENARIO_CA_RE.match(line)
        if ca_match:
            info.cas.add(ca_match.group(1))

    return info


def parse_rtm_table(
    readme_lines: list[str],
) -> tuple[bool, list[tuple[int, list[str]]]]:
    """Localiza e extrai linhas da tabela em '## Matriz de Cobertura de Critérios'."""
    in_section = False
    found_section = False
    rows: list[tuple[int, list[str]]] = []

    for lineno, line in iter_non_code_lines(readme_lines):
        if RTM_HEADER_RE.match(line):
            in_section = True
            found_section = True
            continue
        if in_section and H2_RE.match(line):
            break
        if not in_section:
            continue
        if line.strip().startswith("|") and line.strip().endswith("|"):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            # Ignora cabeçalho e separador | :---: |
            if not cells:
                continue
            if all(re.fullmatch(r":?-{2,}:?", c.replace(" ", "")) for c in cells):
                continue
            if cells[0].lower().strip("`* ") == "história":
                continue
            rows.append((lineno, cells))

    return found_section, rows


def validate_destination_against_roadmap(
    dest_text: str,
    current_sprint: int,
    roadmap: dict[int, RoadmapSprint],
    location: str,
    errors: list[str],
    warnings: list[str],
    require_destination: bool = True,
) -> None:
    """Valida se destinos futuros (Sprint M / US-XX-YYb / EP-NN) existem no roadmap."""
    cleaned = dest_text.strip()
    if not cleaned or cleaned in {"—", "-", "N/A", "n/a"}:
        if require_destination:
            errors.append(
                f"{location}: coluna 'Destino / Observação' vazia para critério PARCIAL/DIFERIDO"
            )
        return

    sprint_matches = list(SPRINT_MENTION_RE.finditer(cleaned))
    has_external = bool(EXTERNAL_DEST_RE.search(cleaned))

    if not sprint_matches and not has_external:
        if require_destination:
            errors.append(
                f"{location}: destino '{cleaned}' não referencia Sprint destino ('Sprint M') "
                "nem escopo externo explícito ('apps/landing-page' / 'Pós-MVP')"
            )
        return

    # Valida sprints citadas
    referenced_sprints: list[int] = []
    for sm in sprint_matches:
        start_s = int(sm.group(1))
        end_s = int(sm.group(2)) if sm.group(2) else start_s
        for snum in range(start_s, end_s + 1):
            referenced_sprints.append(snum)
            if snum not in roadmap:
                errors.append(
                    f"{location}: destino referencia 'Sprint {snum}', que não existe em "
                    "docs/mvp/01-escopo-e-roadmap-mvp.md"
                )

    # Valida pares explícitos 'Sprint M (US-XX-YY[a-z], EP-NN)'
    for detail in SPRINT_TARGET_DETAIL_RE.finditer(cleaned):
        target_sprint = int(detail.group(1))
        inside = detail.group(2)
        if target_sprint not in roadmap:
            continue
        target_info = roadmap[target_sprint]

        for split_id in US_SPLIT_ID_RE.findall(inside):
            if split_id not in target_info.split_parts:
                errors.append(
                    f"{location}: fatia diferida '{split_id}' aponta para Sprint {target_sprint}, "
                    f"mas '{split_id}' não está registrada na linha da Sprint {target_sprint} em "
                    "docs/mvp/01-escopo-e-roadmap-mvp.md"
                )
        # US sem sufixo alfabético dentro do parêntese
        inside_no_splits = US_SPLIT_ID_RE.sub("", inside)
        for us_id in US_ID_RE.findall(inside_no_splits):
            if us_id not in target_info.uss:
                errors.append(
                    f"{location}: destino aponta '{us_id}' para Sprint {target_sprint}, "
                    f"mas '{us_id}' não consta na Sprint {target_sprint} em "
                    "docs/mvp/01-escopo-e-roadmap-mvp.md"
                )
        for ep_id in EP_ID_RE.findall(inside):
            if ep_id not in target_info.epics:
                errors.append(
                    f"{location}: destino aponta '{ep_id}' para Sprint {target_sprint}, "
                    f"mas '{ep_id}' não consta na Sprint {target_sprint} em "
                    "docs/mvp/01-escopo-e-roadmap-mvp.md"
                )

    # Valida padrão 'Diferido: US-XX-YYb (Sprint M ...)' onde o split está fora do parêntese
    for split_id in US_SPLIT_ID_RE.findall(cleaned):
        # Evita revalidar os já checados dentro de Sprint M (...) quando houver múltiplos sprints;
        # garante que o split exista em ao menos uma Sprint != current_sprint citada no texto.
        future_sprints = [s for s in referenced_sprints if s != current_sprint and s in roadmap]
        if not future_sprints:
            warnings.append(
                f"{location}: fatia diferida '{split_id}' não indica Sprint futura distinta da Sprint {current_sprint}"
            )
            continue
        if not any(split_id in roadmap[s].split_parts for s in future_sprints):
            sprints_fmt = ", ".join(f"Sprint {s}" for s in sorted(set(future_sprints)))
            errors.append(
                f"{location}: fatia diferida '{split_id}' não está registrada em {sprints_fmt} "
                "no roadmap docs/mvp/01-escopo-e-roadmap-mvp.md"
            )


def validate_sprint(
    repo_root: Path,
    sprint_dir: Path,
    roadmap: dict[int, RoadmapSprint],
    backlog: dict[str, BacklogStory],
    errors: list[str],
    warnings: list[str],
) -> dict[str, int]:
    """Executa todas as checagens anti-limbo para uma pasta docs/sprints/sprint-NN/."""
    dir_match = SPRINT_DIR_RE.match(sprint_dir.name)
    if not dir_match:
        errors.append(f"Diretório '{sprint_dir.name}' fora do padrão sprint-NN")
        return {}

    sprint_num = int(dir_match.group(1))
    rel_dir = sprint_dir.relative_to(repo_root).as_posix()

    if sprint_num not in roadmap:
        errors.append(
            f"{rel_dir}: Sprint {sprint_num} não encontrada na tabela de Sprints em "
            "docs/mvp/01-escopo-e-roadmap-mvp.md"
        )
        return {}

    roadmap_entry = roadmap[sprint_num]
    readme_path = sprint_dir / "README.md"
    if not readme_path.is_file():
        errors.append(f"{rel_dir}: arquivo README.md ausente")
        return {}

    readme_text = readme_path.read_text(encoding="utf-8")
    readme_lines = readme_text.splitlines()
    rel_readme = readme_path.relative_to(repo_root).as_posix()

    # Carrega todas as fatias da Sprint
    slice_files = sorted(
        p
        for p in sprint_dir.glob("*.md")
        if p.name != "README.md" and not p.name.startswith("_")
    )
    slices_by_key: dict[str, SliceInfo] = {}
    slices_by_order: dict[str, list[str]] = defaultdict(list)

    for sp in slice_files:
        info = parse_slice(sp, repo_root)
        if info is None:
            errors.append(
                f"{sp.relative_to(repo_root).as_posix()}: nome de fatia fora do padrão NN-US-XX-YY[a-z]-slug.md"
            )
            continue
        if info.slice_key in slices_by_key:
            errors.append(
                f"{rel_dir}: identificador de fatia duplicado '{info.slice_key}'"
            )
        slices_by_key[info.slice_key] = info
        slices_by_order[info.order_num].append(sp.name)

    # Check 5a — Ordem NN duplicada
    for order_num, names in sorted(slices_by_order.items()):
        if len(names) > 1:
            errors.append(
                f"{rel_dir}: prefixo de ordem '{order_num}' duplicado em fatias: {', '.join(names)}"
            )

    # Check 1 — Cobertura 100% das US-* alocadas à Sprint no roadmap
    covered_parent_uss: set[str] = set()
    for info in slices_by_key.values():
        covered_parent_uss.update(info.header_uss)
        if info.filename_us not in roadmap_entry.uss:
            errors.append(
                f"{info.rel_path}: fatia referencia história-mãe '{info.filename_us}', "
                f"que não está alocada à Sprint {sprint_num} em docs/mvp/01-escopo-e-roadmap-mvp.md"
            )

    missing_uss = sorted(roadmap_entry.uss - covered_parent_uss)
    for us_id in missing_uss:
        errors.append(
            f"{rel_dir}: história '{us_id}' alocada à Sprint {sprint_num} no roadmap "
            "não possui nenhuma fatia correspondente em docs/sprints/"
        )

    # Check 2 — Matriz de Cobertura de Critérios (RTM Anti-Limbo)
    found_rtm, rtm_rows = parse_rtm_table(readme_lines)
    rtm_seen: set[tuple[str, int]] = set()
    rtm_slices_by_us: dict[str, set[str]] = defaultdict(set)
    us_has_partial_or_deferred: set[str] = set()
    status_counts = {"COBERTO": 0, "PARCIAL": 0, "DIFERIDO": 0}

    if not found_rtm:
        errors.append(
            f"{rel_readme}: seção obrigatória '## Matriz de Cobertura de Critérios' ausente"
        )
    elif not rtm_rows:
        errors.append(
            f"{rel_readme}: tabela da '## Matriz de Cobertura de Critérios' está vazia"
        )
    else:
        for lineno, cells in rtm_rows:
            loc = f"{rel_readme}:{lineno}"
            if len(cells) < 5:
                errors.append(
                    f"{loc}: linha da Matriz RTM com menos de 5 colunas "
                    "(esperado: História | Critério | Status | Fatias / Cenários na Sprint | Destino / Observação)"
                )
                continue

            us_cell, crit_cell, status_cell, slices_cell, dest_cell = (
                cells[0].strip("` "),
                cells[1].strip("` "),
                cells[2].strip("` "),
                cells[3].strip(),
                cells[4].strip(),
            )

            if us_cell not in roadmap_entry.uss:
                errors.append(
                    f"{loc}: história '{us_cell}' na Matriz RTM não está alocada à Sprint {sprint_num} no roadmap"
                )
                continue

            ac_match = AC_ID_RE.match(crit_cell)
            if not ac_match:
                errors.append(
                    f"{loc}: critério '{crit_cell}' fora do padrão 'AC-N' (ex.: AC-1)"
                )
                continue
            ac_num = int(ac_match.group(1))

            story = backlog.get(us_cell)
            if story is None:
                errors.append(
                    f"{loc}: história '{us_cell}' não encontrada em docs/mvp/02..03-*.md"
                )
                continue

            if ac_num not in story.criteria:
                errors.append(
                    f"{loc}: critério '{us_cell} AC-{ac_num}' não existe em {story.source_file} "
                    f"(critérios válidos: 1..{max(story.criteria) if story.criteria else 0})"
                )
                continue

            key = (us_cell, ac_num)
            if key in rtm_seen:
                errors.append(
                    f"{loc}: critério duplicado '{us_cell} AC-{ac_num}' na Matriz RTM"
                )
                continue
            rtm_seen.add(key)

            if status_cell not in VALID_RTM_STATUSES:
                errors.append(
                    f"{loc}: status inválido '{status_cell}' para {us_cell} AC-{ac_num} "
                    f"(esperado: {', '.join(sorted(VALID_RTM_STATUSES))})"
                )
                continue
            status_counts[status_cell] += 1

            # Valida coluna Fatias / Cenários na Sprint
            segments = list(SLICE_CA_SEGMENT_RE.finditer(slices_cell))
            if status_cell in {"COBERTO", "PARCIAL"}:
                if not segments:
                    errors.append(
                        f"{loc}: {us_cell} AC-{ac_num} marcado como {status_cell}, "
                        "mas não referencia fatias e cenários no formato 'NN-US-XX-YYa (CA-01, CA-02)'"
                    )
                for seg in segments:
                    s_key = seg.group(1)
                    ca_block = seg.group(2)
                    if s_key not in slices_by_key:
                        errors.append(
                            f"{loc}: Matriz RTM referencia fatia inexistente '{s_key}' na Sprint {sprint_num}"
                        )
                        continue
                    rtm_slices_by_us[us_cell].add(s_key)
                    cited_cas = CA_ID_RE.findall(ca_block)
                    if not cited_cas and "DoD" not in ca_block:
                        errors.append(
                            f"{loc}: referência à fatia '{s_key}' não lista nenhum 'CA-NN' (nem 'DoD')"
                        )
                    for ca_id in cited_cas:
                        if ca_id not in slices_by_key[s_key].cas:
                            errors.append(
                                f"{loc}: cenário '{ca_id}' citado para '{s_key}' não existe "
                                f"nos blocos Gherkin de {slices_by_key[s_key].rel_path}"
                            )
            elif status_cell == "DIFERIDO":
                if segments:
                    warnings.append(
                        f"{loc}: {us_cell} AC-{ac_num} está marcado como DIFERIDO mas cita fatias "
                        "nesta Sprint — use status PARCIAL"
                    )

            # Valida coluna Destino / Observação
            if status_cell in {"PARCIAL", "DIFERIDO"}:
                us_has_partial_or_deferred.add(us_cell)
                validate_destination_against_roadmap(
                    dest_cell,
                    sprint_num,
                    roadmap,
                    f"{loc} ({us_cell} AC-{ac_num})",
                    errors,
                    warnings,
                    require_destination=True,
                )

    # Verifica conservação 100% dos critérios AC-1..AC-K de todas as US-* da Sprint
    total_expected_criteria = 0
    for us_id in sorted(roadmap_entry.uss):
        story = backlog.get(us_id)
        if story is None:
            errors.append(
                f"{rel_dir}: história '{us_id}' do roadmap não encontrada em docs/mvp/02..03-*.md"
            )
            continue
        total_expected_criteria += len(story.criteria)
        if found_rtm:
            for ac_num in story.criteria:
                if (us_id, ac_num) not in rtm_seen:
                    errors.append(
                        f"{rel_readme}: LIMBO DETECTADO — critério '{us_id} AC-{ac_num}' "
                        f"({story.source_file}) não está mapeado na Matriz de Cobertura da Sprint {sprint_num}"
                    )

    # Check 3 — Conservação 100% dos requisitos RF/RN/RNF da Rastreabilidade de cada US-*
    readme_reqs = expand_reqs(readme_text)
    total_us_reqs = 0
    covered_us_reqs = 0
    for us_id in sorted(roadmap_entry.uss):
        story = backlog.get(us_id)
        if story is None:
            continue
        related_slice_keys = set(rtm_slices_by_us.get(us_id, set()))
        for s_key, info in slices_by_key.items():
            if us_id in info.header_uss:
                related_slice_keys.add(s_key)

        covered_reqs: set[str] = set()
        for s_key in related_slice_keys:
            covered_reqs.update(slices_by_key[s_key].reqs)
        if us_id in us_has_partial_or_deferred:
            covered_reqs.update(readme_reqs)

        total_us_reqs += len(story.reqs)
        missing_reqs = sorted(story.reqs - covered_reqs)
        covered_us_reqs += len(story.reqs) - len(missing_reqs)
        if missing_reqs:
            errors.append(
                f"{rel_dir}: requisitos da rastreabilidade de '{us_id}' não cobertos nas fatias "
                f"(nem em diferimentos de README.md): {', '.join(missing_reqs)}"
            )

    # Check 4 — Auditoria de "Não entra nesta fatia" (Zero Órfãos)
    for info in slices_by_key.values():
        for lineno, bullet in info.nao_entra_bullets:
            loc = f"{info.rel_path}:{lineno}"
            same_sprint_refs = SLICE_KEY_RE.findall(bullet)
            has_sprint = bool(SPRINT_MENTION_RE.search(bullet))
            has_us_or_ep = bool(US_ID_RE.search(bullet) or EP_ID_RE.search(bullet))
            has_external = bool(EXTERNAL_DEST_RE.search(bullet))

            if not (same_sprint_refs or has_sprint or has_us_or_ep or has_external):
                warnings.append(
                    f"{loc}: item em 'Não entra nesta fatia' sem destino explícito "
                    "(informe fatia irmã, Sprint futura, US/EP ou release futura): "
                    f"'{bullet[:90]}'"
                )

            # Verifica se fatias da mesma sprint referenciadas existem
            for s_ref in same_sprint_refs:
                if s_ref not in slices_by_key:
                    errors.append(
                        f"{loc}: item em 'Não entra nesta fatia' referencia fatia inexistente "
                        f"'{s_ref}' na Sprint {sprint_num}"
                    )

            # Se mencionar diferimento formal com US-XX-YY[a-z], valida sincronia com roadmap e README
            if DEFERRED_VERB_RE.search(bullet):
                deferred_splits = US_SPLIT_ID_RE.findall(bullet)
                if deferred_splits:
                    validate_destination_against_roadmap(
                        bullet,
                        sprint_num,
                        roadmap,
                        loc,
                        errors,
                        warnings,
                        require_destination=True,
                    )
                    for sp_id in deferred_splits:
                        if sp_id not in readme_text:
                            errors.append(
                                f"{loc}: diferimento formal '{sp_id}' não está registrado em {rel_readme}"
                            )

    # Check 5b/5c — Anticolisão de migrations em "Entra nesta fatia"
    migration_owners: dict[str, list[str]] = defaultdict(list)
    for info in slices_by_key.values():
        for lineno, line in info.entra_lines:
            if VAGUE_MIGRATION_RE.search(line):
                errors.append(
                    f"{info.rel_path}:{lineno}: cláusula vaga de migration ('se necessário') "
                    "proibida em 'Entra nesta fatia'"
                )
            for m_match in MIGRATION_FILE_RE.finditer(line):
                mig = m_match.group(1)
                ctx_start = max(0, m_match.start() - 45)
                ctx_end = min(len(line), m_match.end() + 30)
                local_ctx = line[ctx_start:ctx_end]
                if not MIGRATION_REUSE_RE.search(local_ctx):
                    if info.slice_key not in migration_owners[mig]:
                        migration_owners[mig].append(info.slice_key)

    for mig, owners in sorted(migration_owners.items()):
        if len(owners) > 1:
            errors.append(
                f"{rel_dir}: colisão de propriedade da migration '{mig}' declarada em 'Entra' "
                f"de múltiplas fatias: {', '.join(owners)}"
            )

    return {
        "sprint": sprint_num,
        "uss": len(roadmap_entry.uss),
        "slices": len(slices_by_key),
        "criteria_total": total_expected_criteria,
        "criteria_mapped": len(rtm_seen),
        "coberto": status_counts["COBERTO"],
        "parcial": status_counts["PARCIAL"],
        "diferido": status_counts["DIFERIDO"],
        "reqs_total": total_us_reqs,
        "reqs_covered": covered_us_reqs,
    }


def validate_all(
    repo_root: Path, sprint_filter: int | None = None
) -> tuple[list[str], list[str], list[dict[str, int]]]:
    """Valida todas as sprints (ou apenas sprint_filter) em docs/sprints/."""
    errors: list[str] = []
    warnings: list[str] = []
    summaries: list[dict[str, int]] = []

    roadmap_path = repo_root / "docs" / "mvp" / "01-escopo-e-roadmap-mvp.md"
    mvp_dir = repo_root / "docs" / "mvp"
    sprints_dir = repo_root / "docs" / "sprints"

    roadmap = parse_roadmap(roadmap_path)
    if not roadmap:
        errors.append("Não foi possível extrair nenhuma Sprint de docs/mvp/01-escopo-e-roadmap-mvp.md")
        return errors, warnings, summaries

    backlog = parse_backlog(mvp_dir, repo_root)

    sprint_dirs = sorted(
        p for p in sprints_dir.iterdir() if p.is_dir() and SPRINT_DIR_RE.match(p.name)
    )
    if sprint_filter is not None:
        target_name = f"sprint-{sprint_filter:02d}"
        sprint_dirs = [p for p in sprint_dirs if p.name == target_name]
        if not sprint_dirs:
            errors.append(f"Diretório docs/sprints/{target_name} não encontrado")
            return errors, warnings, summaries

    for sdir in sprint_dirs:
        summary = validate_sprint(repo_root, sdir, roadmap, backlog, errors, warnings)
        if summary:
            summaries.append(summary)

    return errors, warnings, summaries


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Valida a cobertura de critérios (RTM Anti-Limbo), conservação de requisitos "
            "e fechamento de diferimentos entre Backlog MVP, Roadmap e Fatias de Sprint."
        )
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path.cwd(),
        help="Raiz do repositório (padrão: diretório atual).",
    )
    parser.add_argument(
        "--sprint",
        type=int,
        default=None,
        help="Valida apenas a Sprint N (ex.: --sprint 1). Se omitido, valida todas as sprints em docs/sprints/.",
    )
    parser.add_argument(
        "--all",
        action="store_true",
        help="Valida todas as sprints existentes em docs/sprints/ (comportamento padrão).",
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

    errors, warnings, summaries = validate_all(repo_root, sprint_filter=args.sprint)

    print("Validação de Cobertura de Sprint (RTM Anti-Limbo) — OdontoBit")
    print("=" * 72)
    for item in summaries:
        req_pct = (
            (item["reqs_covered"] / item["reqs_total"] * 100.0)
            if item["reqs_total"]
            else 100.0
        )
        print(
            f"Sprint {item['sprint']:02d}: "
            f"US={item['uss']} | Fatias={item['slices']} | "
            f"Critérios={item['criteria_mapped']}/{item['criteria_total']} "
            f"(COBERTO={item['coberto']}, PARCIAL={item['parcial']}, DIFERIDO={item['diferido']}) | "
            f"RF/RN/RNF={item['reqs_covered']}/{item['reqs_total']} ({req_pct:.1f}%)"
        )
    print("=" * 72)

    if warnings:
        print(f"\nAvisos ({len(warnings)}):")
        for item in warnings:
            print(f"  [AVISO] {item}")

    if errors:
        print(f"\nErros ({len(errors)}):")
        for item in errors:
            print(f"  [ERRO]  {item}")

    if not errors and not warnings:
        print("\n[OK] Cobertura de Sprint 100% íntegra — zero limbos detectados.")

    if errors or (args.strict and warnings):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
