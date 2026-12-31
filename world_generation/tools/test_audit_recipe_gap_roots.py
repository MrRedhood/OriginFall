import copy
import unittest

from audit_recipe_gap_roots import EvidenceError, analyze, fixed_point, terminal_components


def fixture():
    deps = {"water": [{"kind": "finite_external_trade", "input_id": ""}],
            "x": [], "y": [], "middle": [], "product": [], "combo": [],
            "cycle_a": [{"kind": "cultivation", "input_id": "cycle_b"}],
            "cycle_b": [{"kind": "cultivation", "input_id": "cycle_a"}],
            "cyclic_product": [], "only_reference": []}
    rows = [("from_x", {"x"}, {"middle"}, True),
            ("from_y", {"y"}, {"middle"}, True),
            ("use_middle", {"middle", "water"}, {"product"}, True),
            ("both", {"x", "y"}, {"combo"}, True),
            ("from_cycle", {"cycle_a"}, {"cyclic_product"}, True),
            ("unconnected_reference", {"only_reference"}, {"product"}, False)]
    cat = {"recipes": [{"id": rid, "inputs": dict.fromkeys(inp, 1), "outputs": dict.fromkeys(out, 1)} for rid, inp, out, _ in rows]}
    full = {"recipes": {rid: {"status": "playable" if live else "reference_only", "stations": ["owner"] if live else [], "input_chain_witness": False} for rid, _, _, live in rows},
            "resources": {r: {"source_chain_witness": r == "water", "source_kinds": sorted({x["kind"] for x in d}), "producers": sorted(rid for rid, _, out, live in rows if live and r in out)} for r, d in deps.items()}}
    return full, cat, deps


class AuditTests(unittest.TestCase):
    def test_and_or_alternative_roots(self):
        report = analyze(*fixture())
        self.assertEqual(report["metrics"], {
            "witnessed_resources": 1, "executable_recipes": 5,
            "executable_gaps": 5, "directly_missing_input_ids": 4,
            "upstream_missing_input_ids": 5, "terminal_components": 3,
            "terminal_exact_missing_roots": 2, "terminal_dependency_cycles": 1,
        })
        ranking = {tuple(r["root_resource_ids"]): r for r in report["ranking"]}
        for root, recipe in (("x", "from_x"), ("y", "from_y")):
            row = ranking[(root,)]
            self.assertEqual(row["would_close_if_only_this_root_component_were_witnessed"], [recipe, "use_middle"])
            self.assertEqual(row["still_missing_other_prerequisites"], ["both"])
        self.assertEqual(ranking[("cycle_a", "cycle_b")]["kind"], "unseeded_dependency_cycle")
        self.assertNotIn("only_reference", str(report))

    def test_fixed_point_does_not_treat_one_of_and_as_sufficient(self):
        rules = [({"a", "b"}, {"product"}), ({"product"}, {"c"}), (set(), {"b"})]
        self.assertEqual(fixed_point(rules), {"b"})
        self.assertEqual(fixed_point(rules, {"a"}), {"a", "b", "product", "c"})

    def test_source_cycle_and_terminal_leaf(self):
        graph = {"a": {"b"}, "b": {"a", "root"}, "root": set(), "other": {"other"}}
        self.assertEqual(terminal_components(graph), [("other",), ("root",)])
        long_chain = {str(i): {str(i+1)} for i in range(5000)}
        long_chain["5000"] = set()
        self.assertEqual(terminal_components(long_chain), [("5000",)])

    def test_no_gaps(self):
        full, cat, deps = fixture()
        full["recipes"] = {}
        cat["recipes"] = []
        for row in full["resources"].values():
            row["producers"] = []
        report = analyze(full, cat, deps)
        self.assertEqual(report["ranking"], [])
        self.assertEqual(report["blocked_recipes"], {})

    def test_stale_dependencies_fail(self):
        full, cat, deps = fixture()
        deps.pop("x")
        with self.assertRaisesRegex(EvidenceError, "IDs differ"):
            analyze(full, cat, deps)
        full, cat, deps = fixture()
        deps["x"].append({"kind": "nearby", "input_id": ""})
        with self.assertRaisesRegex(EvidenceError, "source kinds disagree"):
            analyze(full, cat, deps)
        full, cat, deps = fixture()
        deps["cycle_a"].append(dict(deps["cycle_a"][0]))
        with self.assertRaisesRegex(EvidenceError, "Duplicate route"):
            analyze(full, cat, deps)

    def test_false_runtime_witness_rejected(self):
        full, cat, deps = fixture()
        full["resources"]["product"]["source_chain_witness"] = True
        with self.assertRaisesRegex(EvidenceError, "fixed point differs"):
            analyze(full, cat, deps)
        full, cat, deps = fixture()
        full["recipes"]["both"]["input_chain_witness"] = True
        with self.assertRaisesRegex(EvidenceError, "input witness disagrees"):
            analyze(full, cat, deps)

    def test_invented_binding_rejected(self):
        full, cat, deps = fixture()
        full["resources"]["product"]["producers"].append("unconnected_reference")
        with self.assertRaisesRegex(EvidenceError, "producer edges disagree"):
            analyze(full, cat, deps)

    def test_same_kind_tamper_cannot_create_false_seed(self):
        full, cat, deps = fixture()
        deps["cycle_a"][0]["input_id"] = ""
        with self.assertRaisesRegex(EvidenceError, "fixed point differs"):
            analyze(full, cat, deps)

    def test_deterministic_and_nonmutating(self):
        values = fixture()
        before = copy.deepcopy(values)
        first = analyze(*values)
        self.assertEqual(values, before)
        full, cat, deps = values
        cat["recipes"].reverse()
        for k in ("recipes", "resources"):
            full[k] = dict(reversed(list(full[k].items())))
        deps = dict(reversed(list(deps.items())))
        self.assertEqual(first, analyze(full, cat, deps))


if __name__ == "__main__":
    unittest.main()
