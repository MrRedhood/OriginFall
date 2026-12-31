"""Small internally coherent runtime ledger fixtures for read-only audit tests."""
from __future__ import annotations
import hashlib
import json
from pathlib import Path
from typing import Any

DOMAINS = ("buildings", "recipes", "research", "resources", "technology_tokens")


def write_json(path: Path, data: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, sort_keys=True), encoding="utf-8")


def encode(value: Any) -> bytes:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def digest(value: bytes) -> str:
    return hashlib.sha256(value).hexdigest()


def make_runtime(root: Path) -> tuple[Path, Path]:
    """Static registration misleading by intent; only finite import is proven."""
    game = root / "world_generation/game/data"
    data = root / "world_generation/data"
    write_json(game / "asset_connections.json", {"rows": {
        "BLD-000001": [[], 0, ""],
        "BLD-000928": [[], -1, ""],
        "BLD-000929": [[], -1, ""],
        "BLD-999999": [[], -1, ""],
        "LGT-000011": [[], -1, ""],
        "LGT-000019": [[], -1, ""],
        "LGT-000022": [[], -1, ""],
        "FAU-000001": [[], -1, ""],
        "PFD-000001": [["bread"], -1, ""],
        "PRS-000001": [["bauxite"], -1, ""],
        "APE-000001": [["aluminum_ingot"], -1, ""],
    }})
    write_json(game / "building_definitions.json", {"records": [{"id": "BLD-000001"}]})
    write_json(game / "animal_species.json", {"records": [{"id": "FAU-000001"}]})
    profiles = {id: {"name": id} for id in ("BLD-000928", "BLD-000929", "LGT-000011", "LGT-000019", "LGT-000022")}
    write_json(game / "asset_profiles/LGT.json", {"records": profiles})
    write_json(data / "production_catalog.json", {
        "resources": {id: {} for id in ("bread", "bauxite", "wheat_flour", "aluminum_ingot", "cast_bronze", "bronze_ingot", "electric_motor")},
        "workstations": {"BLD-000001": {}, "BLD-000223": {}},
        "technologies": {"t1": {}},
        "recipes": [
            {"id": "bake_bread", "workstation": "BLD-000001", "inputs": {"wheat_flour": 1}, "outputs": {"bread": 1}},
            {"id": "cast_bronze_stock", "workstation": "BLD-000223", "inputs": {"bronze_ingot": 10}, "outputs": {"cast_bronze": 9}},
        ],
    })
    def b(status: str, *, definition: bool = True, effects: list[str] | None = None, missing: list[str] | None = None, stages: dict[str, int] | None = None, commission: dict[str, int] | None = None) -> dict[str, Any]:
        row = {"status": status, "definition": definition, "effects": effects or []}
        if definition:
            row["unwitnessed_material_routes"] = missing or []
        if stages:
            row["finite_external_material_requirements"] = stages
        if commission:
            row["finite_external_commissioning_requirements"] = commission
        return row
    def r(status: str, *, kinds: list[str] | None = None, witness: bool = False, offer: int = 0) -> dict[str, Any]:
        row: dict[str, Any] = {"status": status, "source_kinds": kinds or [], "producers": [], "source_chain_witness": witness}
        if offer:
            row["finite_external_trade"] = [{"finite_initial_units": offer, "era": "Modern", "research_id": "currency_digital", "building_ids": ["BLD-930001"]}]
        return row
    domains = {
        "buildings": {
            "BLD-000001": b("reference_only", missing=["bauxite"]),
            "BLD-000928": b("playable", effects=["research_speed_bonus"], stages={"aluminum_ingot": 3}),
            "BLD-000929": b("playable", effects=["research_speed_bonus"], stages={"aluminum_ingot": 4}),
            "BLD-999999": b("reference_only", definition=False),
            "LGT-000011": b("playable", effects=["fuelled_outdoor_lighting"], stages={"cast_bronze": 2}),
            "LGT-000019": b("playable", effects=["fuelled_outdoor_lighting"], stages={"cast_bronze": 1}),
            "LGT-000022": b("playable", effects=["fuelled_outdoor_lighting"], stages={"cast_bronze": 2}),
            "BLD-930001": b("playable", effects=["finite_player_material_trade"], commission={"electric_motor": 1}),
        },
        "resources": {
            "bread": r("reference_only"), "bauxite": r("reference_only"), "bronze_ingot": r("reference_only"),
            "wheat_flour": r("playable", kinds=["opening_stock"], witness=True),
            "aluminum_ingot": r("playable", kinds=["finite_external_trade"], witness=True, offer=10),
            "cast_bronze": r("playable", kinds=["finite_external_trade"], witness=True, offer=12),
            "electric_motor": r("playable", kinds=["finite_external_trade"], witness=True, offer=1),
        },
        "recipes": {"bake_bread": {"status": "reference_only", "stations": [], "input_chain_witness": True}, "cast_bronze_stock": {"status": "reference_only", "stations": [], "input_chain_witness": False}},
        "research": {"currency_digital": {"status": "playable"}},
        "technology_tokens": {"t1": {"status": "reference_only"}},
    }
    counts = {d: {s: sum(row["status"] == s for row in domains[d].values()) for s in ("playable", "reference_only")} for d in DOMAINS}
    full = {"schema": 1, "scope": "synthetic conditional effects", "flora_revision": 1, "construction_definitions": 7, "exterior_only_definitions": 1, "counts": counts, **domains}
    report = root / "full_report.json"
    report.write_bytes(encode(full) + b"\n")
    manifest = {k: full[k] for k in ("schema", "scope", "flora_revision", "construction_definitions", "exterior_only_definitions", "counts")}
    manifest["source_chain_witness_count"] = 4
    manifest["full_report_sha256"] = digest(report.read_bytes())
    manifest["domains"] = {d: {"evidence_sha256": digest(encode(domains[d])), "playable_ids": sorted(id for id, row in domains[d].items() if row["status"] == "playable"), "reference_only_ids": sorted(id for id, row in domains[d].items() if row["status"] == "reference_only")} for d in DOMAINS}
    ledger = root / "world_generation/tests/fixtures/city_playability_manifest.json"
    write_json(ledger, manifest)
    return ledger, report
