#!/usr/bin/env python3
"""PHASE-01 requirement checks (read-only).

Verifies the PRD v1.2 deliverable set:
  - FR / AC numbering uniqueness and 1:1 coverage
  - every FR row has priority, platform, stage, acceptance case
  - every traceability row is complete and points at an existing case
  - S1..S18 scenario coverage
  - PRD section 6 vs PROJECT_PLAN section 8 boundary equality
  - E-01..E-32 presence, AC-SY / AC-PLAT / AC-NUM sets
  - markdown table column consistency, fence balance, no U+FFFD, no TBD

Run from the repository root:
    python scripts/check_phase01_requirements.py
Exit code 0 = all checks passed.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRD = ROOT / "docs" / "PRD.md"
PLAN = ROOT / "docs" / "PROJECT_PLAN.md"
GLOSSARY = ROOT / "docs" / "GLOSSARY.md"
UI_SPEC = ROOT / "docs" / "UI_UX_SPEC.md"

FR_RE = re.compile(r"^FR-(\d{2})-(\d{1,2})$")
AC_FR_RE = re.compile(r"^AC-FR(\d{2})-(\d{1,2})$")
STAGE_RE = re.compile(r"^(?:\d{2}(?:/\d{2})?|P1)$")
PRIORITIES = {"P0", "P1", "P2", "P3"}
PLATFORMS = {"双端", "Android", "Windows", "双端-UI差异", "—"}

results: list[tuple[str, str, bool, str]] = []


def check(group: str, item: str, ok: bool, detail: str = "") -> None:
    results.append((group, item, ok, detail))


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def cells(line: str) -> list[str]:
    return [c.strip() for c in line.strip().strip("|").split("|")]


def table_blocks(text: str) -> list[list[str]]:
    """Consecutive markdown table lines (header + separator + rows)."""
    blocks: list[list[str]] = []
    current: list[str] = []
    for line in text.splitlines():
        if line.lstrip().startswith("|"):
            current.append(line)
        else:
            if current:
                blocks.append(current)
                current = []
    if current:
        blocks.append(current)
    return blocks


def main() -> int:
    if not PRD.exists() or not PLAN.exists():
        print("missing docs/PRD.md or docs/PROJECT_PLAN.md")
        return 2

    prd = read(PRD)
    plan = read(PLAN)
    glossary = read(GLOSSARY) if GLOSSARY.exists() else ""
    ui_spec = read(UI_SPEC) if UI_SPEC.exists() else ""

    # ---------- 1. table integrity ----------
    bad_tables: list[str] = []
    for block in table_blocks(prd):
        width = len(cells(block[0]))
        for idx, line in enumerate(block[1:], start=2):
            if set(line.replace("|", "").strip()) <= {"-", ":", " "}:
                continue
            if len(cells(line)) != width:
                bad_tables.append(f"line+{idx} width {len(cells(line))} != {width}")
    check("1.tables", "PRD table column counts consistent", not bad_tables, "; ".join(bad_tables[:6]))

    fences = prd.count("```")
    check("1.tables", "PRD code fences balanced", fences % 2 == 0, f"count={fences}")
    check("1.tables", "PRD has no U+FFFD", "\ufffd" not in prd, "replacement char found")
    check("1.tables", "PRD has no TBD marker", "TBD" not in prd.upper(), "TBD present")

    # ---------- 2. FR inventory ----------
    fr_rows: dict[str, list[str]] = {}
    dup: list[str] = []
    for line in prd.splitlines():
        if not line.lstrip().startswith("| FR-"):
            continue
        c = cells(line)
        if len(c) != 7:  # section 3 requirement table
            continue
        rid = c[0]
        if FR_RE.match(rid) is None:
            continue
        if rid in fr_rows:
            dup.append(rid)
        fr_rows[rid] = c

    check("2.fr", "FR rows are unique", not dup, "dups=" + ",".join(sorted(set(dup))))
    check("2.fr", "FR inventory count == 96", len(fr_rows) == 96, f"count={len(fr_rows)}")

    # ---------- 3. AC inventory ----------
    ac_rows: dict[str, list[str]] = {}
    for line in prd.splitlines():
        if not line.lstrip().startswith("| AC-FR"):
            continue
        c = cells(line)
        if len(c) != 4:
            continue
        ac_rows[c[0]] = c

    check("3.ac", "AC-FR rows count == 96", len(ac_rows) == 96, f"count={len(ac_rows)}")

    missing_ac: list[str] = []
    extra_ac: list[str] = []
    for rid in fr_rows:
        ac_id = "AC-" + rid.replace("FR-", "FR")
        if ac_id not in ac_rows:
            missing_ac.append(rid)
    for ac_id in ac_rows:
        rid = "FR-" + ac_id[len("AC-FR"):]
        if rid not in fr_rows:
            extra_ac.append(ac_id)
    check("3.ac", "every FR has AC-FRxx-y", not missing_ac, "missing=" + ",".join(sorted(missing_ac)))
    check("3.ac", "no orphan AC", not extra_ac, "orphans=" + ",".join(sorted(extra_ac)))

    # ---------- 4. per-row field validity ----------
    bad_prio: list[str] = []
    bad_plat: list[str] = []
    bad_stage: list[str] = []
    empty_case: list[str] = []
    empty_rule: list[str] = []
    for rid, c in fr_rows.items():
        _, name, rule, case_text, prio, plat, stage = c
        if prio not in PRIORITIES:
            bad_prio.append(f"{rid}:{prio}")
        if plat not in PLATFORMS:
            bad_plat.append(f"{rid}:{plat}")
        if not STAGE_RE.match(stage):
            bad_stage.append(f"{rid}:{stage}")
        if len(case_text) < 8 or case_text == "—":
            empty_case.append(f"{rid}:{case_text}")
        if not rule or rule == "—":
            empty_rule.append(rid)
    check("4.fields", "priority tokens valid", not bad_prio, ",".join(bad_prio))
    check("4.fields", "platform tokens valid", not bad_plat, ",".join(bad_plat))
    check("4.fields", "stage tokens valid", not bad_stage, ",".join(bad_stage))
    check("4.fields", "acceptance criteria written", not empty_case, ",".join(empty_case))
    check("4.fields", "business rule present", not empty_rule, ",".join(empty_rule))

    # ---------- 5. traceability matrix ----------
    matrix: dict[str, list[str]] = {}
    matrix_dup: list[str] = []
    for line in prd.splitlines():
        if not line.lstrip().startswith("| FR-"):
            continue
        c = cells(line)
        if len(c) != 8:
            continue
        rid = c[0]
        if FR_RE.match(rid) is None:
            continue
        if rid in matrix:
            matrix_dup.append(rid)
        matrix[rid] = c

    check("5.matrix", "matrix rows unique", not matrix_dup, ",".join(sorted(set(matrix_dup))))
    check("5.matrix", "matrix covers every FR", set(matrix) == set(fr_rows),
          "missing=" + ",".join(sorted(set(fr_rows) - set(matrix))))

    scenarios = {f"S{i}" for i in range(1, 19)}
    bad_scn: list[str] = []
    bad_stage2: list[str] = []
    bad_case2: list[str] = []
    for rid, c in matrix.items():
        _, scn, module, plat, prio, rule, stage, case = c
        tokens = {t.strip() for t in re.split(r"[,，、\s]+", scn) if t.strip()}
        if tokens != {"—"} and (not tokens or not tokens <= scenarios):
            bad_scn.append(f"{rid}:{scn}")
        if not STAGE_RE.match(stage):
            bad_stage2.append(f"{rid}:{stage}")
        if case not in ac_rows:
            bad_case2.append(f"{rid}:{case}")
        if not module or module == "—":
            bad_scn.append(f"{rid}:module")
    check("5.matrix", "scenario tokens within S1..S18", not bad_scn, ",".join(bad_scn[:8]))
    check("5.matrix", "matrix stages valid", not bad_stage2, ",".join(bad_stage2))
    check("5.matrix", "matrix cases resolve", not bad_case2, ",".join(bad_case2))

    # ---------- 6. scenario table coverage ----------
    scn_rows = 0
    scn_missing_cov: list[str] = []
    for line in prd.splitlines():
        m = re.match(r"^\|\s*(S\d{1,2})\s*\|", line)
        if not m:
            continue
        c = cells(line)
        if len(c) != 5:
            continue
        scn_rows += 1
        if not c[4] or c[4] == "—":
            scn_missing_cov.append(c[0])
    check("6.scenario", "scenario table has 18 rows", scn_rows == 18, f"count={scn_rows}")
    check("6.scenario", "every scenario has coverage", not scn_missing_cov, ",".join(scn_missing_cov))

    # ---------- 7. exception scenarios ----------
    e_ids = sorted({m.group(1) for m in re.finditer(r"^\|\s*(E-\d{2})\s*\|", prd, re.M)})
    expected_e = {f"E-{i:02d}" for i in range(1, 33)}
    check("7.exceptions", "E-01..E-32 present", set(e_ids) == expected_e,
          "missing=" + ",".join(sorted(expected_e - set(e_ids))))

    # ---------- 8. aux case sets ----------
    for prefix, total in (("AC-SY", 14), ("AC-PLAT", 10), ("AC-NUM", 6)):
        found = {m.group(0) for m in re.finditer(rf"{prefix}-\d{{2}}", prd)}
        expected = {f"{prefix}-{i:02d}" for i in range(1, total + 1)}
        check("8.cases", f"{prefix}-01..{total:02d} present", expected <= found,
              "missing=" + ",".join(sorted(expected - found)))

    # ---------- 9. boundary equality PRD 6 vs PLAN 8 ----------
    def priority_sets(text: str, heading: str) -> dict[str, set[str]]:
        out: dict[str, set[str]] = {}
        current = None
        for line in text.splitlines():
            m = re.match(r"^###\s+(P[0-3])\s*——", line)
            if m:
                current = m.group(1)
                out[current] = set()
                continue
            if line.startswith("#"):
                current = None
                continue
            if current and line.strip() and not line.startswith(">") and not line.startswith("|"):
                normalized = re.sub(r"[*`\s。]", "", line)
                items = {i for i in normalized.split("、") if i}
                out[current] |= items
        return out

    prd_sets = priority_sets(prd, "prd")
    plan_sets = priority_sets(plan, "plan")
    diffs: list[str] = []
    for p in ("P0", "P1", "P2", "P3"):
        a, b = prd_sets.get(p, set()), plan_sets.get(p, set())
        if a != b:
            diffs.append(f"{p} prd-only={sorted(a - b)} plan-only={sorted(b - a)}")
    check("9.boundary", "PRD section 6 == PLAN section 8", not diffs, " | ".join(diffs)[:400])

    # ---------- 10. glossary / page count ----------
    bad_net = "Σ(资产账户余额) −" in glossary or "Σ(资产余额) −" in glossary
    check("10.terms", "GLOSSARY net worth matches INV-08", not bad_net, "legacy formula found")
    page_rows = len(re.findall(r"^\|\s*P\d{2}\s*\|", ui_spec, re.M))
    check("10.terms", "UI_UX_SPEC page rows == 21", page_rows == 21, f"count={page_rows}")
    check("10.terms", "UI_UX_SPEC no '19 个页面'", "19 个页面" not in ui_spec, "stale count found")

    # ---------- output ----------
    total = len(results)
    passed = sum(1 for r in results if r[2])
    print("=" * 60)
    print(f" PHASE-01 requirement checks: {passed} / {total} passed")
    print("=" * 60)
    for group in dict.fromkeys(r[0] for r in results):
        rows = [r for r in results if r[0] == group]
        gp = sum(1 for r in rows if r[2])
        print(f"[{group}] {gp}/{len(rows)}")
        for _, item, ok, detail in rows:
            if not ok:
                print(f"   FAIL: {item}")
                if detail:
                    print(f"         {detail}")
    failed = total - passed
    print()
    print("RESULT: ALL CHECKS PASSED" if failed == 0 else f"RESULT: {failed} CHECK(S) FAILED")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
