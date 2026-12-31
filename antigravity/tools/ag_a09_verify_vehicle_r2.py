#!/usr/bin/env python3
"""Independently verify exact cohort GLB outputs and deterministic receipt."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from ag_a09_vehicle_r2_contract import approved_path, build_receipt, read_contract, require, verify_pack

RECEIPT_REL = "antigravity/modules/AG-A09/vehicle_r2_cohort1_receipt.json"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo-root", type=Path, required=True)
    p.add_argument("--manifest", type=Path, required=True)
    p.add_argument("--approved-geometry-root", type=Path, required=True)
    p.add_argument("--cohort-root", type=Path, required=True)
    p.add_argument("--check-expected", action="store_true")
    args = p.parse_args()
    root = args.repo_root.resolve()
    cohort = args.cohort_root.resolve()
    contract = read_contract(root, args.manifest.resolve())
    packages = []
    for row in contract["rows"]:
        future = (cohort / row["manifest"]["output_filename"]).resolve()
        require(future.is_relative_to(cohort) and future.is_file(), "Missing/unsafe future cohort path")
        packages.append(verify_pack(row, approved_path(args.approved_geometry_root.resolve(), row), future))
    receipt = build_receipt(contract, packages)
    expected = json.loads((cohort / "vehicle_r2_generation_receipt.json").read_text())
    require(receipt == expected, "Cohort receipt does not match independently measured geometry")
    if args.check_expected:
        require(receipt == json.loads((root / RECEIPT_REL).read_text()), "Cohort differs from checked receipt")
    print(f"AG_A09_INDEPENDENT_BINARY_QA packs={len(packages)} verified_roles={sum(len(p['models']) for p in packages)} "
          f"approved_reused={receipt['approved_v1_roles_preserved']} future_generated={receipt['new_future_roles']} failures=0")


if __name__ == "__main__":
    main()
