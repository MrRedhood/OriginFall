#!/usr/bin/env python3
"""Run the exact same Godot building benchmark on baseline/candidate stages.

Host-only measurements; no Android device/frame-rate claim. Both stages
must be imported with the same Godot version and assets. A fresh helper
process per sample measures that individual Linux child's peak RSS.
"""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import platform
import re
import statistics
import subprocess
import sys
import time

SCRIPT = "game/tests/benchmark_city_building_perf.gd"
MARKER = re.compile(r"^CITY_BUILDING_PERFORMANCE_QA checks=(\d+) failures=0 report=(\{.*\})$", re.M)


def single(godot: str, project: Path, log: Path) -> dict:
    start = time.monotonic()
    result = subprocess.run(
        [godot, "--headless", "--path", str(project), "--script", SCRIPT],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=360,
    )
    log.write_text(result.stdout, encoding="utf-8")
    marker = MARKER.search(result.stdout)
    if result.returncode or not marker or re.search(
        r"^(?:FAIL|SCRIPT ERROR|ERROR:)", result.stdout, re.M
    ):
        raise RuntimeError(f"Failed benchmark: {log}")
    report = json.loads(marker.group(2))
    if (report["buildings"], report["completed"], report["citizens"], report["batched"]) != (1024, 960, 256, 48):
        raise RuntimeError("Benchmark workload changed")
    report["checks"] = int(marker.group(1))
    report["host_wall_sec"] = time.monotonic() - start
    if sys.platform.startswith("linux"):
        import resource
        report["host_peak_rss_kib"] = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    return report


def median_summary(samples: list[dict]) -> dict:
    metrics = {}
    for name in samples[0]["metrics"]:
        metrics[name] = {
            field: statistics.median(s["metrics"][name][field] for s in samples)
            for field in ("calls", "total_us", "p50_us", "p95_us", "p99_us")
        }
    result = {"metrics": metrics}
    for field in (
        "static_memory_before_bytes", "static_memory_after_bytes",
        "static_memory_peak_bytes", "host_wall_sec", "host_peak_rss_kib",
    ):
        if all(field in s for s in samples):
            result[field] = statistics.median(s[field] for s in samples)
    return result


def main() -> None:
    if len(sys.argv) == 5 and sys.argv[1] == "--single":
        print(json.dumps(single(sys.argv[2], Path(sys.argv[3]), Path(sys.argv[4]))))
        return
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--candidate", type=Path, required=True)
    parser.add_argument("--baseline-revision", required=True)
    parser.add_argument("--candidate-label", required=True)
    parser.add_argument("--runs", type=int, default=3)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if not 1 <= args.runs <= 9 or args.baseline.resolve() == args.candidate.resolve():
        parser.error("Use distinct projects and 1–9 runs")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    logs = args.output.with_suffix(".logs")
    logs.mkdir(exist_ok=True)
    samples: dict[str, list[dict]] = {"baseline": [], "candidate": []}
    # Alternate order to reduce temporal load bias without assuming physical
    # isolation. All raw observations are retained, not cherry-picked.
    for index in range(args.runs):
        order = ("baseline", "candidate") if index % 2 == 0 else ("candidate", "baseline")
        for label in order:
            path = getattr(args, label).resolve()
            log = logs / f"{label}-{index + 1}.log"
            run = subprocess.run(
                [sys.executable, __file__, "--single", args.godot, str(path), str(log)],
                text=True, capture_output=True, check=True,
            )
            result = json.loads(run.stdout)
            if result["optimized"] != (label == "candidate"):
                raise RuntimeError(f"Incorrect benchmark revision: {label}")
            samples[label].append(result)
            print(f"{label} {index + 1}/{args.runs}: {result['host_wall_sec']:.3f}s", flush=True)
    all_samples = samples["baseline"] + samples["candidate"]
    for key in ("state_hash", "view_hash", "benchmark_script_sha256", "engine", "os"):
        if len({s[key] for s in all_samples}) != 1:
            raise RuntimeError(f"Baseline/candidate parity failure: {key}")
    medians = {label: median_summary(rows) for label, rows in samples.items()}
    reductions = {
        name: 100.0 * (
            1.0 - medians["candidate"]["metrics"][name]["total_us"]
            / medians["baseline"]["metrics"][name]["total_us"]
        )
        for name in medians["baseline"]["metrics"]
        if medians["baseline"]["metrics"][name]["total_us"] > 0
    }
    cpu = platform.processor()
    if not cpu and Path("/proc/cpuinfo").is_file():
        for line in Path("/proc/cpuinfo").read_text().splitlines():
            if line.startswith("model name"):
                cpu = line.split(":", 1)[1].strip()
                break
    report = {
        "schema": 1,
        "scope": "Godot headless Linux host; synthetic suitable-terrain 256 citizens, real construction/stock 1024 buildings, 48 authored batched; not Android FPS",
        "baseline_revision": args.baseline_revision,
        "candidate_label": args.candidate_label,
        "host": {"system": platform.system(), "machine": platform.machine(), "cpu": cpu, "logical_cores": os.cpu_count()},
        "runs_per_variant": args.runs,
        "samples": samples,
        "median": medians,
        "median_total_time_reduction_pct": reductions,
    }
    args.output.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(json.dumps({"median": medians, "median_total_time_reduction_pct": reductions}, indent=2))


if __name__ == "__main__":
    main()
