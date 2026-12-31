#!/usr/bin/env python3
"""Shared read-only contract for the authoritative V2 runtime playability ledger.

The compact fixture establishes conditional owner-backed classifications, not
natural-source availability. Exact stock provenance and construction stage vs
commissioning gaps require the optional independently generated full report.
"""
from __future__ import annotations

import hashlib
import json
import re
from collections import Counter
from pathlib import Path
from typing import Any

LEDGER = "world_generation/tests/fixtures/city_playability_manifest.json"
CATALOG = "world_generation/data/production_catalog.json"
CONNECTIONS = "world_generation/game/data/asset_connections.json"
DOMAINS = ("buildings", "recipes", "research", "resources", "technology_tokens")
STATUSES = ("playable", "reference_only")
CONSTRUCTION_PREFIXES = {"BLD", "PBL", "INF", "LGT", "WTR", "HUT"}
HEX = re.compile(r"[0-9a-f]{64}\Z")


class EvidenceError(ValueError):
    """Missing, malformed or stale evidence rather than an inferred result."""


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _pairs(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    out: dict[str, Any] = {}
    for key, value in pairs:
        if key in out:
            raise EvidenceError(f"Duplicate JSON key: {key}")
        out[key] = value
    return out


def _constant(value: str) -> None:
    raise EvidenceError(f"Non-finite JSON value: {value}")


def read_json(path: Path) -> tuple[dict[str, Any], bytes]:
    try:
        raw = path.read_bytes()
        doc = json.loads(raw, object_pairs_hook=_pairs, parse_constant=_constant)
    except (OSError, UnicodeError, json.JSONDecodeError, EvidenceError) as exc:
        raise EvidenceError(f"Cannot verify {path.name}: {exc}") from exc
    if not isinstance(doc, dict):
        raise EvidenceError(f"Expected JSON object: {path.name}")
    return doc, raw


def _require(condition: bool, message: str) -> None:
    if not condition:
        raise EvidenceError(message)


def _whole(value: Any, low: int = 0) -> bool:
    return type(value) is int and value >= low


def _digest(value: Any) -> bool:
    return isinstance(value, str) and HEX.fullmatch(value) is not None


def _ids(value: Any) -> bool:
    return isinstance(value, list) and all(isinstance(x, str) and bool(x) for x in value) and len(value) == len(set(value))


def _canonical(value: Any) -> bytes:
    # Godot compiler uses sorted keys, compact JSON and a precisely declared
    # full report newline. Its domain rows contain no floating values.
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"), allow_nan=False).encode("utf-8")


def runtime_source_digest(root: Path) -> dict[str, Any]:
    """Identify audit inputs, independently of the optional report file.

    This fingerprint detects drift when comparing two audit outputs; it does
    not prove that a supplied report was freshly generated from these inputs.
    CI must execute the real Godot compiler to establish that relation.
    """
    project = root / "world_generation"
    paths = set(project.glob("*.gd"))
    for relative, pattern in (("game/scripts", "*.gd"), ("game/ui", "*.gd"), ("game/data", "*.json"), ("data", "*.json")):
        paths.update((project / relative).rglob(pattern))
    for relative in ("game/tests/verify_city_playability.gd", "tests/fixtures/city_playability_manifest.json"):
        path = project / relative
        if path.is_file():
            paths.add(path)
    entries = [[p.relative_to(root).as_posix(), sha(p.read_bytes())] for p in sorted(paths)]
    return {"scope": "runtime GDScript and game/data JSON plus compiler and fixture; excludes assets and generated audit outputs", "file_count": len(entries), "sha256": sha(_canonical(entries))}


class RuntimeEvidence:
    def __init__(self, repo_root: Path, full_report: Path | None = None, *, require_full: bool = False):
        self.root = repo_root
        ledger, raw = read_json(repo_root / LEDGER)
        catalog, catalog_raw = read_json(repo_root / CATALOG)
        connections, connections_raw = read_json(repo_root / CONNECTIONS)
        _require(type(ledger.get("schema")) is int and ledger["schema"] == 1 and isinstance(ledger.get("scope"), str), "Unsupported runtime compact ledger schema")
        _require(_digest(ledger.get("full_report_sha256")), "Missing full runtime report digest")
        for key in ("construction_definitions", "exterior_only_definitions", "flora_revision", "source_chain_witness_count"):
            _require(_whole(ledger.get(key)), f"Invalid runtime summary: {key}")
        _require(isinstance(ledger.get("domains"), dict) and set(ledger["domains"]) == set(DOMAINS), "Runtime ledger domain set differs")
        _require(isinstance(ledger.get("counts"), dict) and set(ledger["counts"]) == set(DOMAINS), "Runtime ledger count domain set differs")
        self.statuses: dict[str, dict[str, str]] = {}
        for domain in DOMAINS:
            spec = ledger["domains"][domain]
            counts = ledger["counts"][domain]
            _require(isinstance(spec, dict) and _digest(spec.get("evidence_sha256")), f"Invalid {domain} evidence digest")
            _require(isinstance(counts, dict) and set(counts) == set(STATUSES), f"Invalid {domain} count shape")
            statuses: dict[str, str] = {}
            for status in STATUSES:
                ids = spec.get(f"{status}_ids")
                _require(_ids(ids) and ids == sorted(ids), f"Unsorted or duplicate {domain} {status} IDs")
                _require(_whole(counts.get(status)) and counts[status] == len(ids), f"{domain} {status} count mismatch")
                _require(not set(statuses).intersection(ids), f"Overlapping {domain} classifications")
                statuses.update(dict.fromkeys(ids, status))
            self.statuses[domain] = statuses
        _require(ledger["construction_definitions"] <= len(self.statuses["buildings"]), "Construction definition count exceeds ledger")
        _require(ledger["exterior_only_definitions"] <= ledger["counts"]["buildings"]["reference_only"], "Exterior-only count exceeds reference domain")
        _require(ledger["source_chain_witness_count"] <= ledger["counts"]["resources"]["playable"], "Source-chain count exceeds playable resources")
        recs = catalog.get("recipes")
        _require(isinstance(recs, list) and all(isinstance(r, dict) and isinstance(r.get("id"), str) and r["id"] for r in recs), "Invalid live catalog recipe IDs")
        live_recipes = [r["id"] for r in recs]
        _require(len(live_recipes) == len(set(live_recipes)), "Duplicate live catalog recipe IDs")
        live_sets = {"recipes": set(live_recipes)}
        for catalog_key, domain in (("resources", "resources"), ("technologies", "technology_tokens")):
            _require(isinstance(catalog.get(catalog_key), dict), f"Invalid live catalog {catalog_key}")
            live_sets[domain] = set(catalog[catalog_key])
        for domain, expected in live_sets.items():
            actual = set(self.statuses[domain])
            _require(actual == expected, f"Stale runtime {domain} IDs: missing={sorted(expected-actual)[:5]}, extra={sorted(actual-expected)[:5]}")
        _require(isinstance(connections.get("rows"), dict), "Missing asset connection rows")
        registered_buildings = {id for id in connections["rows"] if id.split("-", 1)[0] in CONSTRUCTION_PREFIXES}
        _require(registered_buildings <= set(self.statuses["buildings"]), "Stale runtime building IDs: registered asset absent from ledger")
        self.gameplay_only_building_ids = sorted(set(self.statuses["buildings"]) - registered_buildings)
        self.ledger = ledger
        self.catalog = catalog
        self.connections = connections
        self.full: dict[str, Any] | None = None
        self.metadata: dict[str, Any] = {
            "ledger_path": LEDGER,
            "ledger_sha256": sha(raw),
            "production_catalog_sha256": sha(catalog_raw),
            "asset_connections_sha256": sha(connections_raw),
            "expected_full_report_sha256": ledger["full_report_sha256"],
            "domain_evidence_sha256": {d: ledger["domains"][d]["evidence_sha256"] for d in DOMAINS},
            "verification": "checked_in_manifest_ID_sets_and_counts_only",
            "full_report_verified": False,
            "fresh_runtime_execution_proven_by_audit": False,
            "runtime_source_fingerprint": runtime_source_digest(repo_root),
        }
        if full_report is None:
            _require(not require_full, "A matching full runtime report is required for material/source evidence")
        else:
            self._verify_full(full_report)

    def _verify_full(self, path: Path) -> None:
        full, raw = read_json(path)
        _require(sha(raw) == self.ledger["full_report_sha256"], "Full runtime report digest mismatch (stale or tampered evidence)")
        for key in ("schema", "scope", "flora_revision", "construction_definitions", "exterior_only_definitions", "counts"):
            _require(full.get(key) == self.ledger.get(key), f"Full report {key} differs from ledger")
        for domain in DOMAINS:
            rows = full.get(domain)
            _require(isinstance(rows, dict) and set(rows) == set(self.statuses[domain]), f"Full {domain} IDs differ from ledger")
            _require(sha(_canonical(rows)) == self.ledger["domains"][domain]["evidence_sha256"], f"Full {domain} per-domain digest mismatch")
            for id, row in rows.items():
                _require(isinstance(row, dict) and row.get("status") == self.statuses[domain][id], f"Full {domain}/{id} classification differs")
        buildings, resources, recipes = (full[d] for d in ("buildings", "resources", "recipes"))
        _require(sum(row.get("definition") is True for row in buildings.values()) == self.ledger["construction_definitions"], "Full construction definition count mismatch")
        _require(sum(row.get("source_chain_witness") is True for row in resources.values()) == self.ledger["source_chain_witness_count"], "Full source-chain count mismatch")
        for id, row in buildings.items():
            _require(type(row.get("definition")) is bool and _ids(row.get("effects")), f"Invalid building effect evidence: {id}")
            _require((row["status"] == "playable") == bool(row["effects"]), f"Missing or invented building effect: {id}")
            _require(not row["effects"] or row["definition"], f"Effects on art-only building: {id}")
            if row["definition"]:
                missing = row.get("unwitnessed_material_routes")
                _require(_ids(missing) and set(missing) <= resources.keys(), f"Invalid construction material witness: {id}")
                for resource in missing:
                    _require(resources[resource].get("source_chain_witness") is False, f"Contradictory material witness: {id}/{resource}")
            for key in ("finite_external_material_requirements", "finite_external_commissioning_requirements"):
                requirements = row.get(key, {})
                _require(isinstance(requirements, dict) and all(res in resources and _whole(units, 1) and "finite_external_trade" in resources[res].get("source_kinds", []) for res, units in requirements.items()), f"Unverified finite external requirements: {id}/{key}")
        for id, row in resources.items():
            _require(_ids(row.get("source_kinds")) and _ids(row.get("producers")) and type(row.get("source_chain_witness")) is bool, f"Invalid resource evidence: {id}")
            _require(all(r in recipes and recipes[r]["status"] == "playable" for r in row["producers"]), f"Unverified producer: {id}")
            _require((row["status"] == "playable") == bool(row["source_kinds"] or row["producers"]), f"Resource status/source contradiction: {id}")
            offers = row.get("finite_external_trade", [])
            _require(isinstance(offers, list) and bool(offers) == ("finite_external_trade" in row["source_kinds"]), f"Missing finite trade evidence: {id}")
            for offer in offers:
                _require(isinstance(offer, dict) and _whole(offer.get("finite_initial_units"), 1) and isinstance(offer.get("era"), str) and offer.get("research_id") in full["research"] and _ids(offer.get("building_ids")) and bool(offer["building_ids"]) and all(b in buildings and buildings[b]["status"] == "playable" for b in offer["building_ids"]), f"Incomplete finite import gate: {id}")
                if "additional_research_id" in offer:
                    _require(offer["additional_research_id"] in full["research"], f"Invalid additional import gate: {id}")
        for id, row in recipes.items():
            _require(_ids(row.get("stations")) and type(row.get("input_chain_witness")) is bool, f"Invalid recipe evidence: {id}")
            _require((row["status"] == "playable") == bool(row["stations"]) and all(b in buildings and buildings[b]["status"] == "playable" for b in row["stations"]), f"Unverified recipe station: {id}")
        self.full = full
        self.metadata["full_report_verified"] = True
        self.metadata["verification"] = "compact_and_full_report_SHA256_verified"

    def status(self, domain: str, id: str) -> str:
        return self.statuses[domain].get(id, "not_in_runtime_domain")

    def row(self, domain: str, id: str) -> dict[str, Any] | None:
        return self.full[domain].get(id) if self.full is not None else None

    def resource_provenance(self, id: str) -> str:
        row = self.row("resources", id)
        if row is None:
            return "unverified_without_matching_full_report" if self.full is None else "not_in_runtime_resource_domain"
        kinds = set(row["source_kinds"])
        if kinds == {"finite_external_trade"} and not row["producers"]:
            return "finite_import_only_no_domestic_producer"
        if not kinds and not row["producers"]:
            return "no_executable_source_or_producer"
        if not row["source_chain_witness"]:
            return "conditional_route_without_abstract_source_chain"
        if kinds == {"opening_stock"} and not row["producers"]:
            return "finite_opening_stock_only"
        return "route_or_recipe_witness_not_proof_of_domestic_self_sufficiency"

    def material_summary(self) -> dict[str, Any] | None:
        if self.full is None:
            return None
        buildings, resources, recipes = (self.full[d] for d in ("buildings", "resources", "recipes"))
        gaps = {status: {id: r["unwitnessed_material_routes"] for id, r in buildings.items() if r["status"] == status and r.get("unwitnessed_material_routes")} for status in STATUSES}
        finite: dict[str, Any] = {}
        for id, row in resources.items():
            if not row.get("finite_external_trade"):
                continue
            stages: dict[str, int] = {}
            commission: dict[str, int] = {}
            for plan, b in buildings.items():
                if b["status"] != "playable":
                    continue
                units = b.get("finite_external_material_requirements", {}).get(id, 0)
                if units:
                    stages[plan] = units
                units = b.get("finite_external_commissioning_requirements", {}).get(id, 0)
                if units:
                    commission[plan] = units
            demand = sum(stages.values()) + sum(commission.values())
            offers = row["finite_external_trade"]
            # Multiple merchant routes might share ownership. Do not sum offers.
            margin = offers[0]["finite_initial_units"] - demand if len(offers) == 1 else None
            finite[id] = {"offers": offers, "provenance": self.resource_provenance(id), "runtime_producers": row["producers"], "stage_requirements_by_playable_plan": stages, "stage_total_one_each": sum(stages.values()), "commissioning_requirements_by_playable_plan": commission, "commissioning_total_one_each": sum(commission.values()), "combined_one_each_requirements": demand, "single_offer_remaining_after_one_each": margin}
        return {"construction_stage_missing_routes_by_status": gaps, "construction_stage_missing_plan_counts": {s: len(gaps[s]) for s in STATUSES}, "construction_stage_missing_resource_counts": {s: dict(sorted(Counter(res for ids in gaps[s].values() for res in ids).items())) for s in STATUSES}, "playable_resources_without_abstract_source_chain": sorted(id for id, r in resources.items() if r["status"] == "playable" and not r["source_chain_witness"]), "playable_recipes_without_abstract_input_chain": sorted(id for id, r in recipes.items() if r["status"] == "playable" and not r["input_chain_witness"]), "finite_external_requirements": finite, "commissioning_caveats": {id: r["commissioned_cable_scope"] for id, r in buildings.items() if "commissioned_cable_scope" in r}}
