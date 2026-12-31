#!/usr/bin/env python3
"""AG-A03 / A04 / A06 — Reference-plan triage & Batch 1 conversion proposal.

Reads the live compiler ledger:
  world_generation/tests/fixtures/city_playability_manifest.json
and enriches every reference-only construction plan from:
  world_generation/game/data/asset_profiles/*.json

Classifies each of the 1,507 reference-only plans into:
- ready_for_Dot_review (reuses an existing proven housing/storage/water/livestock/shelter owner)
- blocked_missing_mechanism (requires an unimplemented system: fishery, irrigation, power, bridge, etc.)
- visual_only (decorative/lighting/wall/non-functional or insufficient evidence)

Emits Batch 1 (top 40 high-value early-era candidates) with concise AG-A04 profile-card
metadata for Dot review/integration. Does NOT edit any live runtime or registry file.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from collections import Counter
from pathlib import Path
from typing import Any

BATCH1_SIZE = 40

# (triage_class, proposed_owner_effect, keywords) — checked in priority order
# Blocked specialized mechanisms MUST be checked before generic terms like "shelter" or "hut".
CLASSIFICATION_RULES: tuple[tuple[str, str, tuple[str, ...]], ...] = (
    # Blocked on unimplemented mechanisms
    ("blocked_missing_mechanism", "fishery_aquaculture", (
        "fishing", "fish pond", "fish weir", "shellfish", "canoe landing",
        "net-drying", "jetty", "wharf", "hatchery", "oyster", "crab",
    )),
    ("blocked_missing_mechanism", "irrigation_hydrology", (
        "irrigation", "canal", "aqueduct", "water-lifting", "sluice", "dam",
        "drainage", "ditch", "weir", "lock ", "reservoir",
    )),
    ("blocked_missing_mechanism", "butchery_animal_processing", (
        "butcher", "slaughter", "meat drying", "smokehouse", "tannery",
        "rendering", "carcass", "abattoir",
    )),
    ("blocked_missing_mechanism", "energy_power_grid", (
        "power plant", "generator", "turbine", "substation", "transformer",
        "solar", "battery", "reactor", "boiler", "steam engine", "dynamo",
        "generation house",
    )),
    ("blocked_missing_mechanism", "transport_bridge_rail", (
        "bridge", "rail", "station", "airport", "runway", "harbor", "port",
        "dock", "tunnel", "highway", "tram", "metro",
    )),
    ("blocked_missing_mechanism", "defense_security", (
        "palisade", "watchtower", "fort", "wall", "gatehouse", "citadel",
        "bastion", "bunker", "garrison", "guardhouse", "police", "prison",
    )),
    ("blocked_missing_mechanism", "sewer_wastewater_sanitation", (
        "sewer", "wastewater", "septic", "treatment plant", "incinerator",
        "landfill", "compost", "latrine", "bathhouse",
    )),
    ("blocked_missing_mechanism", "advanced_extraction_metallurgy", (
        "smelt", "foundry", "refin", "mine", "quarry", "blast furnace",
        "steel mill", "kiln", "forge", "aluminum", "bauxite", "copper",
    )),
    ("blocked_missing_mechanism", "gathering_harvest_station", (
        "harvest shelter", "gathering shelter", "collection shelter", "scraping shelter",
        "processing hut", "milking shelter", "butter-churning", "cheesemaking",
        "milk collection", "creamery", "care shelter", "field shelter", "workshop",
        "transit terminal", "off-world", "interplanetary",
        "processing", "preservation", "fermentation", "baking", "preparation",
        "logging shelter", "survey hut", "harvesting shelter", "woodworking",
        "collection hut", "fish processing", "dyeing", "drying", "seed selection",
        "product collection", "treatment works",
    )),
    ("blocked_missing_mechanism", "healthcare_education_service", (
        "hospital", "clinic", "apothecary", "school", "university", "academy",
        "laboratory", "research", "fire station", "firehouse",
    )),
    # Ready for Dot review: proven existing city-builder owners
    ("ready_for_Dot_review", "livestock_pen_shelter", (
        "animal pen", "goat shelter", "sheep fold", "cattle byre", "pig enclosure",
        "poultry coop", "breeding shelter", "stable", "coop", "byre", "kennel", "paddock", "barn",
    )),
    ("ready_for_Dot_review", "water_well_cistern", (
        "hand-dug well", "cistern", "water tank", "water tower", "spring box",
        "rainwater", "drinking well", "covered well",
    )),
    ("ready_for_Dot_review", "storage_specialized_stock", (
        "storehouse", "warehouse", "granary", "cellar", "ice house", "salted-food",
        "tool shed", "storage", "depot", "barn", "stockpile", "silo", "vault",
    )),
    ("ready_for_Dot_review", "civic_info_records", (
        "records hall", "archive", "notice board", "community office", "registry",
        "library", "council hall", "town hall",
    )),
    ("ready_for_Dot_review", "housing_household_shelter", (
        "farmhouse", "cottage", "house", "dwelling", "hut", "shelter", "dormitory",
        "quarters", "barrack", "tenement", "apartment", "roundhouse", "longhouse", "rowhouse",
    )),
)

# Priority era rank (lower = earlier / higher priority for Batch 1)
def era_rank(era_text: str) -> int:
    e = era_text.lower()
    if any(k in e for k in ("paleolithic", "stone age", "early settlement", "prehistoric")):
        return 0
    if "neolithic" in e:
        return 1
    if "copper" in e:
        return 2
    if "bronze" in e:
        return 3
    if any(k in e for k in ("iron", "classical", "ancient")):
        return 4
    if any(k in e for k in ("medieval", "renaissance")):
        return 5
    if "industrial" in e:
        return 6
    if any(k in e for k in ("modern", "electric", "information")):
        return 7
    if any(k in e for k in ("future", "space", "quantum")):
        return 9
    return 8


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def load_profiles(profiles_dir: Path) -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    if not profiles_dir.exists():
        return out
    for shard in sorted(profiles_dir.glob("*.json")):
        if shard.name in {"index.json", "search_index.json"}:
            continue
        data = json.loads(shard.read_text(encoding="utf-8"))
        for k, v in (data.get("records") or {}).items():
            if isinstance(v, dict):
                rec = dict(v)
                rec["_shard"] = shard.name
                out[k] = rec
    return out


def extract_footprint_hint(text: str) -> str | None:
    m = re.search(r"(\d+(?:\.\d+)?)\s*[×x]\s*(\d+(?:\.\d+)?)\s*m", text)
    if m:
        return f"{m.group(1)}×{m.group(2)} m"
    m2 = re.search(r"(\d+(?:\.\d+)?)\s*m\s+segment", text, re.I)
    if m2:
        return f"{m2.group(1)} m segment"
    return None


def classify_plan(plan_id: str, profile: dict[str, Any] | None) -> tuple[str, str, str]:
    if not profile:
        return "visual_only", "missing_profile", "No record found in asset_profiles shards"
    name = str(profile.get("name", "")).lower()
    desc = str(profile.get("description", "")).lower()
    cat = str(profile.get("category", "")).lower()
    hay = f"{name} {desc}"

    if plan_id.startswith("LGT-") or "lighting" in cat:
        return "visual_only", "outdoor_lighting_visual", "Appearance/lighting asset; requires fuel/grid illumination runtime"
    if plan_id.startswith("HUT-"):
        return "visual_only", "household_item_prop", "Household prop/appliance asset, not a building"

    # Match blocked rules against name first, then description
    for triage_class, effect, kws in CLASSIFICATION_RULES:
        if triage_class == "blocked_missing_mechanism" and any(kw in name for kw in kws):
            return triage_class, effect, f"Matched name keyword in {effect}"

    # Ready for Dot review: strict NAME-only match to avoid misclassifying workshops/terminals
    for triage_class, effect, kws in CLASSIFICATION_RULES:
        if triage_class == "ready_for_Dot_review" and any(kw in name for kw in kws):
            return triage_class, effect, f"Matched name keyword in {effect}"

    # Remaining blocked checks against description
    for triage_class, effect, kws in CLASSIFICATION_RULES:
        if triage_class == "blocked_missing_mechanism" and any(kw in hay for kw in kws):
            return triage_class, effect, f"Matched description keyword in {effect}"

    return "visual_only", "unclassified_exterior", "No strict proven owner match from name"


def build_triage_and_batch1(repo_root: Path, batch_size: int = BATCH1_SIZE) -> tuple[dict[str, Any], dict[str, Any]]:
    mf_path = repo_root / "world_generation/tests/fixtures/city_playability_manifest.json"
    profiles_dir = repo_root / "world_generation/game/data/asset_profiles"

    mf = json.loads(mf_path.read_text(encoding="utf-8"))
    ref_ids: list[str] = list(mf["domains"]["buildings"]["reference_only_ids"])
    profiles = load_profiles(profiles_dir)

    class_counts = Counter()
    effect_counts = Counter()
    prefix_counts = Counter()
    era_counts = Counter()

    all_entries: list[dict[str, Any]] = []
    ready_candidates: list[dict[str, Any]] = []

    for pid in ref_ids:
        prof = profiles.get(pid)
        t_class, effect, reason = classify_plan(pid, prof)
        era = str((prof or {}).get("era", "unspecified"))
        name = str((prof or {}).get("name", pid))
        desc = str((prof or {}).get("description", ""))
        use = str((prof or {}).get("use", ""))
        find = str((prof or {}).get("find", ""))
        src = str((prof or {}).get("verified_visual_path") or (prof or {}).get("source") or "")
        footprint = extract_footprint_hint(f"{desc} {use} {find}")

        class_counts[t_class] += 1
        effect_counts[f"{t_class}:{effect}"] += 1
        prefix_counts[pid.split("-", 1)[0]] += 1
        era_counts[era_rank(era)] += 1

        entry = {
            "id": pid,
            "name": name,
            "era": era,
            "era_rank": era_rank(era),
            "category": str((prof or {}).get("category", "unknown")),
            "triage_class": t_class,
            "proposed_owner_effect": effect,
            "triage_reason": reason,
            "footprint_hint": footprint,
            "profile_card": {
                "description": desc[:260],
                "use": use[:220],
                "find": find[:200],
            },
            "asset_source_ref": src,
            "profile_shard": (prof or {}).get("_shard"),
            "runtime_status": "reference_only_not_integrated",
        }
        all_entries.append(entry)
        if t_class == "ready_for_Dot_review":
            ready_candidates.append(entry)

    # Sort ready candidates deterministically: earliest era, then ID
    ready_candidates.sort(key=lambda e: (e["era_rank"], e["id"]))
    batch1 = ready_candidates[:batch_size]

    summary = {
        "schema": 1,
        "task_id": "AG-A03/A04/A06",
        "scope": "read_only_reference_plan_triage",
        "source_manifest": "world_generation/tests/fixtures/city_playability_manifest.json",
        "source_manifest_sha256": sha256_file(mf_path),
        "live_full_report_sha256": mf.get("full_report_sha256"),
        "total_reference_only_plans": len(ref_ids),
        "counts_by_triage_class": dict(sorted(class_counts.items())),
        "counts_by_prefix": dict(sorted(prefix_counts.items())),
        "counts_by_owner_effect": dict(sorted(effect_counts.items())),
        "counts_by_era_rank": {str(k): v for k, v in sorted(era_counts.items())},
        "ready_pool_size": len(ready_candidates),
        "batch1_size": len(batch1),
    }

    batch1_doc = {
        "schema": 1,
        "task_id": "AG-A03/A04/A06-B1",
        "scope": "proposal_only_not_integrated",
        "integration_state": "ready_for_Dot_review",
        "source_manifest_sha256": summary["source_manifest_sha256"],
        "live_full_report_sha256": summary["live_full_report_sha256"],
        "batch_size": len(batch1),
        "effect_counts": dict(sorted(Counter(e["proposed_owner_effect"] for e in batch1).items())),
        "proposed_plans": batch1,
    }
    return summary, batch1_doc


def render_summary_md(summary: dict[str, Any]) -> str:
    lines = [
        "# AG-A03 / A04 / A06 — Full Reference-Only Plan Triage Summary",
        "",
        f"- **Source manifest:** `{summary['source_manifest']}`",
        f"- **Manifest SHA-256:** `{summary['source_manifest_sha256']}`",
        f"- **Live compiler report SHA-256:** `{summary['live_full_report_sha256']}`",
        f"- **Total reference-only plans:** **`{summary['total_reference_only_plans']}`**",
        f"- **Batch 1 emitted:** `{summary['batch1_size']}` (from `{summary['ready_pool_size']}` `ready_for_Dot_review` candidates)",
        "",
        "## Counts by Triage Class",
        "",
        "| Triage Class | Count |",
        "|---|---:|",
    ]
    for k, v in summary["counts_by_triage_class"].items():
        lines.append(f"| `{k}` | {v} |")

    lines.extend(["", "## Counts by Proposed Owner Effect", "", "| Class : Effect | Count |", "|---|---:|"])
    for k, v in summary["counts_by_owner_effect"].items():
        lines.append(f"| `{k}` | {v} |")
    return "\n".join(lines) + "\n"


def render_batch1_md(batch1: dict[str, Any]) -> str:
    lines = [
        "# AG-A03 / A04 / A06 — Batch 1 Conversion Proposal (40 Early-Era Candidates)",
        "",
        "- **State:** `ready_for_Dot_review` (standalone data proposal; **NOT integrated into live game**)",
        f"- **Batch size:** `{batch1['batch_size']}` · **Effect counts:** `{batch1['effect_counts']}`",
        f"- **Source manifest SHA-256:** `{batch1['source_manifest_sha256']}`",
        "",
        "| # | Plan ID | Name | Proposed Reusable Owner/Effect | Era | Footprint | Source Ref |",
        "|---:|---|---|---|---|---|---|",
    ]
    for idx, e in enumerate(batch1["proposed_plans"], 1):
        fp = e["footprint_hint"] or "unspecified"
        lines.append(
            f"| {idx} | `{e['id']}` | {e['name']} | `{e['proposed_owner_effect']}` | {e['era']} | {fp} | `{e['asset_source_ref']}` |"
        )
    lines.extend([
        "",
        "## Notes for Dot Review",
        "",
        "- Every ID comes verbatim from `city_playability_manifest.json`'s `domains.buildings.reference_only_ids`.",
        "- No materials, labor, research costs, or live recipes were fabricated; Dot binds each accepted plan to its existing validated owner table (`city_housing_expansion.json`, `city_specialized_storage.json`, water/livestock owners, etc.) and runs Godot playability + CI checks.",
    ])
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AG-A03/A04/A06 reference-plan triage & Batch 1 generator")
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--out-dir", type=Path, default=Path("antigravity/integration_proposals/AG-A03-batch1"))
    parser.add_argument("--batch-size", type=int, default=BATCH1_SIZE)
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    out_dir = args.out_dir if args.out_dir.is_absolute() else (repo_root / args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    summary, batch1 = build_triage_and_batch1(repo_root, batch_size=args.batch_size)
    (out_dir / "full_triage_counts.json").write_text(
        json.dumps(summary, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "full_triage_summary.md").write_text(render_summary_md(summary), encoding="utf-8")
    (out_dir / "batch1_proposals.json").write_text(
        json.dumps(batch1, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (out_dir / "batch1_proposals.md").write_text(render_batch1_md(batch1), encoding="utf-8")

    c = summary["counts_by_triage_class"]
    print(
        f"AG-A03-B1 total={summary['total_reference_only_plans']} "
        f"ready={c.get('ready_for_Dot_review', 0)} "
        f"blocked={c.get('blocked_missing_mechanism', 0)} "
        f"visual_only={c.get('visual_only', 0)} "
        f"batch1={summary['batch1_size']}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
