#!/usr/bin/env python3
"""Rank genuine missing roots of executable recipe chains, without changing stock.

Requires a fresh full City Playability compiler report and the matching exact
dependency export. Recomputes the same abstract monotone fixed point from
owner-backed source kinds and executable recipes; no inferred substitutions.
Counterfactual closure measures prioritization only, not production ability.
"""
from __future__ import annotations
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "antigravity" / "tools"))
from ag_runtime_evidence import EvidenceError, RuntimeEvidence, read_json

SCOPE = "Abstract conditional source prerequisites only; quantities, access, staffing, seasons, research, construction and finite stock are not guaranteed. Counterfactual root availability is a diagnostic, never an implemented route or inventory credit."


def require(ok, msg):
    if not ok:
        raise EvidenceError(msg)


def compact(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def fixed_point(rules, roots=()):
    """Independent rules have OR semantics, while each prerequisite set is AND."""
    available = set(roots)
    changed = True
    while changed:
        changed = False
        for prerequisites, outputs in rules:
            if prerequisites <= available and not outputs <= available:
                available.update(outputs)
                changed = True
    return available


def terminal_components(graph):
    """Iterative Kosaraju, so cycles in seed/cultivation routes cannot recurse."""
    visited = set()
    order = []
    for node in sorted(graph):
        if node in visited:
            continue
        visited.add(node)
        stack = [(node, iter(sorted(graph[node])))]
        while stack:
            n, edges = stack[-1]
            child = next(edges, None)
            if child is None:
                stack.pop()
                order.append(n)
            elif child not in visited:
                visited.add(child)
                stack.append((child, iter(sorted(graph[child]))))
    reverse = {n: set() for n in graph}
    for n, deps in graph.items():
        for m in deps:
            reverse[m].add(n)
    seen = set()
    result = []
    for n in reversed(order):
        if n in seen:
            continue
        group = {n}
        seen.add(n)
        stack = [n]
        while stack:
            for m in reverse[stack.pop()] - seen:
                seen.add(m)
                group.add(m)
                stack.append(m)
        if all(graph[x] <= group for x in group):
            result.append(tuple(sorted(group)))
    return sorted(result)


def analyze(full, catalog, dependencies):
    resources, recipes = full["resources"], full["recipes"]
    require(set(dependencies) == set(resources), "Source dependency export IDs differ")
    source_rules = []
    producers = defaultdict(set)
    graph_rules = defaultdict(list)
    for resource, rows in dependencies.items():
        require(isinstance(rows, list), f"Invalid direct routes: {resource}")
        seen = set()
        kinds = set()
        for row in rows:
            require(isinstance(row, dict) and set(row) == {"kind", "input_id"}, f"Malformed route {resource}")
            kind, inp = row["kind"], row["input_id"]
            require(isinstance(kind, str) and bool(kind) and isinstance(inp, str) and (not inp or inp in resources), f"Invalid route dependency {resource}")
            require((kind, inp) not in seen, f"Duplicate route dependency {resource}")
            kinds.add(kind)
            seen.add((kind, inp))
            prereqs = {inp} if inp else set()
            source_rules.append((prereqs, {resource}))
            graph_rules[resource].append(prereqs)
        require(kinds == set(resources[resource]["source_kinds"]), f"Actual source kinds disagree with full report: {resource}")
    recipes_by_id = {r["id"]: r for r in catalog["recipes"]}
    require(len(recipes_by_id) == len(catalog["recipes"]) and set(recipes_by_id) == set(recipes), "Recipe data IDs differ")
    executable = {}
    recipe_rules = []
    for rid, row in recipes_by_id.items():
        inp, out = set(row["inputs"]), set(row["outputs"])
        require(bool(inp) and bool(out) and inp | out <= resources.keys(), f"Invalid recipe edges {rid}")
        if recipes[rid]["status"] != "playable":
            continue
        executable[rid] = inp
        recipe_rules.append((inp, out))
        for r in out:
            producers[r].add(rid)
            graph_rules[r].append(inp)
    for rid, record in resources.items():
        require(producers[rid] == set(record["producers"]), f"Exact executable producer edges disagree: {rid}")
    rules = source_rules + recipe_rules
    available = fixed_point(rules)
    require(available == {r for r, row in resources.items() if row["source_chain_witness"]}, "Abstract source fixed point differs from verified compiler")
    for rid, rec in recipes_by_id.items():
        require((set(rec["inputs"]) <= available) == recipes[rid]["input_chain_witness"], f"Recipe input witness disagrees {rid}")
    blocked = {rid: prerequisites - available for rid, prerequisites in executable.items() if prerequisites - available}
    # Restrict to unresolved prerequisites upstream of executable recipes; do
    # not clutter the ranking with unconnected catalog-only art/resources.
    needed = set().union(*blocked.values()) if blocked else set()
    graph = {}
    while needed - graph.keys():
        node = min(needed - graph.keys())
        edges = set().union(*graph_rules[node]) - available if graph_rules[node] else set()
        graph[node] = edges
        needed.update(edges)
    components = terminal_components(graph)
    affected = {}
    for rid, missing in blocked.items():
        path = set(missing)
        todo = list(missing)
        while todo:
            for dep in graph[todo.pop()] - path:
                path.add(dep)
                todo.append(dep)
        affected[rid] = path
    ranking = []
    for component in components:
        members = set(component)
        leaf = len(component) == 1 and not graph[component[0]]
        upstream = sorted(rid for rid, path in affected.items() if path & members)
        direct = sorted(rid for rid, inp in blocked.items() if inp & members)
        # Counterfactual only: seed these unresolved exact IDs and recompute.
        hypothetical = fixed_point(rules, roots=members)
        would_unlock = sorted(rid for rid in blocked if executable[rid] <= hypothetical)
        require(set(would_unlock) <= set(upstream), "Unexpected counterfactual effect")
        ranking.append({
            "kind": "missing_exact_source_or_executable_producer" if leaf else "unseeded_dependency_cycle",
            "root_resource_ids": list(component),
            "resource_source_kinds": {r: resources[r]["source_kinds"] for r in component},
            "resource_executable_producers": {r: resources[r]["producers"] for r in component},
            "directly_blocked_recipes": direct,
            "upstream_affected_recipes": upstream,
            "would_close_if_only_this_root_component_were_witnessed": would_unlock,
            "still_missing_other_prerequisites": sorted(set(upstream) - set(would_unlock)),
        })
    ranking.sort(key=lambda row: (-len(row["would_close_if_only_this_root_component_were_witnessed"]), -len(row["upstream_affected_recipes"]), row["root_resource_ids"]))
    covered = set().union(*(set(r["upstream_affected_recipes"]) for r in ranking)) if ranking else set()
    require(covered == set(blocked), "Some executable gaps have no ranked terminal component")
    return {
        "scope": SCOPE,
        "metrics": {
            "witnessed_resources": len(available),
            "executable_recipes": len(executable),
            "executable_gaps": len(blocked),
            "directly_missing_input_ids": len(set().union(*blocked.values())) if blocked else 0,
            "upstream_missing_input_ids": len(graph),
            "terminal_components": len(components),
            "terminal_exact_missing_roots": sum(r["kind"] == "missing_exact_source_or_executable_producer" for r in ranking),
            "terminal_dependency_cycles": sum(r["kind"] == "unseeded_dependency_cycle" for r in ranking),
        },
        "ranking": ranking,
        "blocked_recipes": {rid: {"stations": recipes[rid]["stations"], "direct_missing_input_ids": sorted(missing), "terminal_root_components": [r["root_resource_ids"] for r in ranking if rid in r["upstream_affected_recipes"]]} for rid, missing in sorted(blocked.items())},
    }


def run(repo, full_path, dep_path):
    evidence = RuntimeEvidence(repo, full_path, require_full=True)
    deps, raw = read_json(dep_path)
    require(set(deps) == {"schema", "flora_revision", "catalog_sha256", "ledger_sha256", "direct_routes"}, "Invalid source dependency export fields")
    require(deps["schema"] == 1 and deps["flora_revision"] == evidence.ledger["flora_revision"] and deps["catalog_sha256"] == evidence.metadata["production_catalog_sha256"] and deps["ledger_sha256"] == evidence.metadata["ledger_sha256"], "Stale source dependency export")
    report = analyze(evidence.full, evidence.catalog, deps["direct_routes"])
    report["evidence"] = evidence.metadata | {"source_dependency_export_sha256": digest(raw)}
    return report


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo", type=Path, default=ROOT)
    p.add_argument("--full-report", type=Path, required=True)
    p.add_argument("--source-dependencies", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--check-output", action="store_true")
    args = p.parse_args()
    try:
        report = run(args.repo, args.full_report, args.source_dependencies)
        content = compact(report)
        if args.check_output:
            require(args.output.read_text() == content, "Stored audit output drift")
        else:
            args.output.write_text(content)
        print("RECIPE_GAP_ROOTS", compact(report["metrics"]).strip())
    except (EvidenceError, OSError, KeyError, TypeError) as exc:
        p.exit(1, f"ERROR: {exc}\n")


if __name__ == "__main__":
    main()
