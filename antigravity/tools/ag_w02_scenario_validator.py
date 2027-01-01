#!/usr/bin/env python3
"""AG-W02: Strict validator for data-only seeded natural scenario descriptors.

Enforces strict allowlist schema and explicitly rejects runtime gameplay concerns
owned by Astra (incident choices, citizen immigration, currency, disasters, objectives).
"""

from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w01_climate_scenarios as cs  # noqa: E402

SCHEMA_VERSION = 1
ALLOWED_TOP_KEYS = {"schema", "task_id", "scope", "scenarios"}
ALLOWED_SCENARIO_KEYS = {
    "scenario_id", "name", "description", "world_seed", "world_size_m",
    "climate_id", "terrain_bias_id", "preferred_biome", "constraints",
}
ALLOWED_CONSTRAINT_KEYS = {"max_slope_deg", "min_moisture", "min_elevation_m", "max_elevation_m"}
ID_RE = re.compile(r"\A[a-z][a-z0-9_]{2,47}\Z")
MAX_SCENARIOS = 32


def _check_finite_num(val: Any, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def validate_scenarios_doc(doc: dict[str, Any]) -> list[str]:
    """Validate a natural scenarios JSON document and return sorted scenario IDs."""
    if not isinstance(doc, dict):
        raise ValueError("Document must be a JSON object")
    extra_top = set(doc.keys()) - ALLOWED_TOP_KEYS
    if extra_top:
        raise ValueError(f"Unknown top-level keys: {sorted(extra_top)}")
    if type(doc.get("schema")) is not int or doc.get("schema") != SCHEMA_VERSION:
        raise ValueError(f"Invalid schema: {doc.get('schema')!r}")

    scenarios = doc.get("scenarios")
    if not isinstance(scenarios, list) or not scenarios:
        raise ValueError("scenarios must be a non-empty list")
    if len(scenarios) > MAX_SCENARIOS:
        raise ValueError(f"scenarios exceeds MAX_SCENARIOS ({MAX_SCENARIOS})")

    seen: set[str] = set()
    for sc in scenarios:
        if not isinstance(sc, dict):
            raise ValueError("Each scenario must be a dict")
        extra_sc = set(sc.keys()) - ALLOWED_SCENARIO_KEYS
        if extra_sc:
            raise ValueError(f"Unknown/forbidden scenario keys: {sorted(extra_sc)}")
        sid = sc.get("scenario_id")
        if not isinstance(sid, str) or not ID_RE.match(sid):
            raise ValueError(f"Invalid scenario_id: {sid!r}")
        if sid in seen:
            raise ValueError(f"Duplicate scenario_id: {sid!r}")
        seen.add(sid)

        for tf in ("name", "description", "preferred_biome"):
            v = sc.get(tf)
            if not isinstance(v, str) or not v.strip():
                raise ValueError(f"{sid}.{tf} must be a non-empty string")
        if type(sc.get("world_seed")) is not int:
            raise ValueError(f"{sid}.world_seed must be an int")
        ws = sc.get("world_size_m")
        if type(ws) is not int or ws not in cs.SUPPORTED_WORLD_SIZES_M:
            raise ValueError(f"{sid}.world_size_m {ws!r} unsupported")
        if sc.get("climate_id") not in cs.CLIMATE_PROFILES:
            raise ValueError(f"{sid}.climate_id {sc.get('climate_id')!r} unknown")
        if sc.get("terrain_bias_id") not in cs.TERRAIN_BIAS_PROFILES:
            raise ValueError(f"{sid}.terrain_bias_id {sc.get('terrain_bias_id')!r} unknown")

        con = sc.get("constraints")
        if not isinstance(con, dict):
            raise ValueError(f"{sid}.constraints must be a dict")
        extra_con = set(con.keys()) - ALLOWED_CONSTRAINT_KEYS
        if extra_con:
            raise ValueError(f"Unknown constraint keys in {sid}: {sorted(extra_con)}")
        slope = _check_finite_num(con.get("max_slope_deg"), f"{sid}.max_slope_deg")
        moist = _check_finite_num(con.get("min_moisture"), f"{sid}.min_moisture")
        e_min = _check_finite_num(con.get("min_elevation_m"), f"{sid}.min_elevation_m")
        e_max = _check_finite_num(con.get("max_elevation_m"), f"{sid}.max_elevation_m")
        if not (0.0 < slope <= 60.0):
            raise ValueError(f"{sid}.max_slope_deg out of (0, 60]: {slope}")
        if not (0.0 <= moist <= 1.0):
            raise ValueError(f"{sid}.min_moisture out of [0, 1]: {moist}")
        if not (0.0 <= e_min < e_max <= cs.MAX_ELEVATION_M):
            raise ValueError(f"{sid} invalid elevation bounds [{e_min}, {e_max}]")

    return sorted(seen)


def main() -> int:
    path = REPO_ROOT / "antigravity/modules/AG-W02/natural_scenarios.json"
    doc = json.loads(path.read_text(encoding="utf-8"))
    ids = validate_scenarios_doc(doc)
    print(f"AG-W02 valid scenarios={len(ids)} ids={ids}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
