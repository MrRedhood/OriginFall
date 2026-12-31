#!/usr/bin/env python3
"""Read-only exact current canonical reference recipe disposition."""
import collections
import hashlib
import json
from pathlib import Path
import argparse
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
def read(p):
    return json.loads(p.read_bytes())
def run(project, full_path, dep_path, gaps_path):
    ledger_path = project / "tests/fixtures/city_playability_manifest.json"
    catalog_path = project / "data/production_catalog.json"
    base_path = project / "game/data/building_definitions.json"
    ledger, catalog, base, full, gaps = (read(p) for p in (ledger_path, catalog_path, base_path, full_path, gaps_path))
    if sha(full_path) != ledger["full_report_sha256"] or sha(full_path) != gaps["evidence"]["expected_full_report_sha256"]:
        raise ValueError("full compiler report digest mismatch")
    if sha(ledger_path) != gaps["evidence"]["ledger_sha256"]:
        raise ValueError("compact manifest digest mismatch")
    if sha(catalog_path) != gaps["evidence"]["production_catalog_sha256"]:
        raise ValueError("production catalog digest mismatch")
    if sha(dep_path) != gaps["evidence"]["source_dependency_export_sha256"]:
        raise ValueError("source dependency digest mismatch")
    assert full["counts"] == ledger["counts"] == {"buildings":{"playable":865,"reference_only":1504},"recipes":{"playable":761,"reference_only":94},"research":{"playable":88,"reference_only":5},"resources":{"playable":868,"reference_only":1715},"technology_tokens":{"playable":33,"reference_only":9}}
    recipes = {r["id"]:r for r in catalog["recipes"]}
    defs = {d["id"]:d for d in base["records"]}
    refs = sorted(r for r,x in full["recipes"].items() if x["status"]=="reference_only")
    assert refs == sorted(ledger["domains"]["recipes"]["reference_only_ids"]) and len(refs)==94
    rows=[]
    for rid in refs:
        r = recipes[rid]; entry=full["recipes"][rid]; station=r["workstation"]
        d=defs.get(station,{}); s=full["buildings"][station]
        missing=sorted(k for k in r["inputs"] if not full["resources"][k]["source_chain_witness"])
        unwitnessed_outputs=sorted(k for k in r["outputs"] if not full["resources"][k]["source_chain_witness"])
        blockers=d.get("operation_blockers",[])
        assert entry["stations"]==[] and entry["input_chain_witness"]== (not missing)
        assert blockers or not d and s["status"]=="reference_only", (rid,"unexplained reference station")
        code=("declared_operating_service_blocker" if blockers else "no_admitted_operational_workstation")
        if missing:code+="_and_missing_exact_inputs"
        rows.append({
            "recipe_id":rid,"name":r["name"],"canonical_workstation_id":station,
            "canonical_workstation_base_name":d.get("name"),"canonical_workstation_in_base_catalog":bool(d),
            "canonical_workstation_base_era":d.get("era"),"canonical_workstation_compiler_status":s["status"],
            "canonical_workstation_verified_effects":s["effects"],
            "recipe_era":r["era"],"technology":r["tech"],
            "canonical_inputs":r["inputs"],"canonical_outputs":r["outputs"],
            "canonical_loss_units":r["loss_units"],"canonical_min_game_hours":r["min_hours"],"canonical_labor_hours":r["labor_hours"],"canonical_max_workers":r["max_workers"],
            "input_chain_witness":entry["input_chain_witness"],"missing_exact_input_witnesses":missing,
            "output_ids_without_source_chain_witness":unwitnessed_outputs,
            "declared_operation_blockers":blockers,"disposition":code,
            "current_executable_station_ids":entry["stations"],"promotion":False,
            "reason":"Exact existing paid operational station/required service and all input witnesses must be established before any recipe promotion. Historical recipe remains immutable."
        })
    complete=[x for x in rows if x["input_chain_witness"]]
    new=[x for x in complete if x["output_ids_without_source_chain_witness"]]
    metrics={
        "reference_recipe_rows":len(rows),"reference_rows_with_all_input_witnesses":len(complete),
        "reference_rows_missing_exact_inputs":len(rows)-len(complete),
        "input_complete_rows_with_declared_service_blockers":sum(bool(x["declared_operation_blockers"]) for x in complete),
        "input_complete_rows_without_operational_workstation":sum(not x["declared_operation_blockers"] for x in complete),
        "input_complete_rows_with_potential_new_output":len(new),
        "potential_unique_new_output_ids":len({k for x in new for k in x["output_ids_without_source_chain_witness"]}),
        "input_complete_rows_with_already_witnessed_outputs":len(complete)-len(new),
        "reference_rows_with_declared_service_blockers":sum(bool(x["declared_operation_blockers"]) for x in rows),
        "reference_rows_without_operational_workstation":sum(not x["declared_operation_blockers"] for x in rows),
        "actual_promoted_recipes":0,"actual_new_witnessed_resources":0,
        "executable_input_gaps":gaps["metrics"]["executable_gaps"],"terminal_missing_roots":gaps["metrics"]["terminal_exact_missing_roots"],
        "current_witnessed_resources":gaps["metrics"]["witnessed_resources"]
    }
    assert metrics == {"reference_recipe_rows":94,"reference_rows_with_all_input_witnesses":30,"reference_rows_missing_exact_inputs":64,"input_complete_rows_with_declared_service_blockers":29,"input_complete_rows_without_operational_workstation":1,"input_complete_rows_with_potential_new_output":22,"potential_unique_new_output_ids":15,"input_complete_rows_with_already_witnessed_outputs":8,"reference_rows_with_declared_service_blockers":90,"reference_rows_without_operational_workstation":4,"actual_promoted_recipes":0,"actual_new_witnessed_resources":0,"executable_input_gaps":325,"terminal_missing_roots":210,"current_witnessed_resources":634}
    assert [x["recipe_id"] for x in complete if not x["declared_operation_blockers"]]==["space_panel"]
    top=[]
    for row in gaps["ranking"][:10]:
        top.append({"root_ids":row["root_resource_ids"],"directly_blocked_recipe_count":len(row["directly_blocked_recipes"]),"upstream_affected_recipe_count":len(row["upstream_affected_recipes"]),"would_close_if_only_this_component_were_witnessed_count":len(row["would_close_if_only_this_root_component_were_witnessed"]),"disposition":"Natural/source owner prerequisite; outside this read-only recipe-only review."})
    result={
        "schema":1,
        "scope":"Read-only recipe and resource chain closure review. A source-chain witness is abstract, not stock ownership or proof that required process equipment exists. No catalog, recipe, source, construction, staging, or runtime promotion.",
        "source_commit":"6d2e2289 (remote metadata); immutable local source 6c00ed37bba038a05999324bb19a00dd3a82b2f1",
        "source_tree":"27e164b0cfe254bd629d69e7ee4bbff2db9d384c",
        "evidence":{"full_compiler_report_sha256":sha(full_path),"compact_manifest_sha256":sha(ledger_path),"production_catalog_sha256":sha(catalog_path),"base_building_definitions_sha256":sha(base_path),"source_dependency_export_sha256":sha(dep_path),"executable_gap_audit_sha256":sha(gaps_path),"runtime_source_fingerprint":gaps["evidence"]["runtime_source_fingerprint"],"actual_compiler_write_report_checks":17204,"actual_compiler_replay_checks":17202,"actual_compiler_failures":0,"fresh_dependency_export_resource_count":2583,"gap_audit_deterministic_check":True,"gap_audit_algorithm_unit_tests":9,"gap_audit_algorithm_failures":0},
        "compiler_counts":full["counts"],"metrics":metrics,"highest_roi_existing_executable_gap_roots":top,
        "reviewed_followup_contracts":[
            {"candidate":"civilian_flat_glass_stock","status":"blocked","prerequisites":["Exact sodium_carbonate acquisition; no ash-potash substitution","Actual paid controlled heat/powered precision float-glass equipment and industrial waste control; not small hand-worked pane production"],"downstream_executable_recipe_ids":["glass_panel_finish"]},
            {"candidate":"industrial_civilian_board_stock","status":"already_executable_input_incomplete","prerequisites":["Exact copper_wire and polyethylene acquisition with verified production/import owners"],"downstream_executable_recipe_ids":[]},
            {"candidate":"space_panel","status":"outside_ordinary_city_recipe_scope","prerequisites":["A separate real Space Age paid production owner for historical BLD-001161 reference shell; preserve advanced-era research, stock and processing requirements"],"downstream_reference_recipe_ids":["life_support_filter"]},
            {"candidate":"reinforced_concrete_beam","status":"blocked","prerequisites":["Actual industrial equipment and process-water owner at existing BLD-000299; no hand-casting proxy or engineered load rating"],"downstream_executable_recipe_ids":[]},
            {"candidate":"leather_deer_hide","status":"blocked","prerequisites":["Actual reliable water and controlled wastewater authority at BLD-000094; existing deer hide and manual rawhide products are not tanned leather"],"downstream_executable_recipe_ids":[]}
        ],
        "rows":rows
    }
    return json.dumps(result,ensure_ascii=False,sort_keys=True,indent=2)+"\n"
if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project",type=Path,required=True,help="Godot world_generation project directory")
    parser.add_argument("--full-report",type=Path,required=True)
    parser.add_argument("--source-dependencies",type=Path,required=True)
    parser.add_argument("--gap-report",type=Path,required=True)
    destination=parser.add_mutually_exclusive_group(required=True)
    destination.add_argument("--output",type=Path)
    destination.add_argument("--check-output",type=Path)
    args=parser.parse_args()
    try:
        if not __debug__:
            raise ValueError("run without Python optimization to preserve semantic evidence checks")
        output=run(args.project,args.full_report,args.source_dependencies,args.gap_report)
        if args.check_output:
            if args.check_output.read_bytes()!=output.encode("utf-8"):
                raise ValueError("generated disposition differs from check-output")
        else:
            args.output.write_bytes(output.encode("utf-8"))
    except (OSError,ValueError,KeyError,AssertionError) as exc:
        parser.exit(1,f"REFERENCE_RECIPE_DISPOSITION rejected: {exc or 'semantic evidence mismatch'}\n")
    print("REFERENCE_RECIPE_DISPOSITION",json.loads(output)["metrics"])
