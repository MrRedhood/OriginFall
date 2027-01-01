"""Read-only Android preview diagnostics. UI frame timings are not Godot FPS."""
import argparse
import csv
import json
import math
import re
import subprocess
import time
from pathlib import Path

PACKAGE = "com.originfall.preview"


def frame_samples(raw):
    samples = {}
    columns = []
    for row in csv.reader(raw.splitlines()):
        if not row:
            continue
        if row[0] == "Flags":
            columns = row
        if row[0] != "0" or not columns:
            continue
        values = dict(zip(columns, row))
        try:
            start, end = (int(values[k]) for k in ("IntendedVsync", "FrameCompleted"))
        except (ValueError, KeyError):
            continue
        if 0 < start < end < 2**63-1:
            samples[start] = max(samples.get(start, 0), (end-start)/1e6)
    return samples


def frame_stats(raw, after_ns=0):
    samples = frame_samples(raw)
    ms = sorted(value for start, value in samples.items() if start > after_ns)
    result = {"count": len(ms), "source": "gfxinfo UI, not display present times"}
    for p in [50, 95, 99]:
        result[f"p{p}_ms"] = ms[math.ceil(len(ms)*p/100)-1] if ms else None
    return result


def pss(raw):
    for pattern in [r"TOTAL PSS:\s*(\d+)", r"(?m)^\s*TOTAL\s+(\d+)\s"]:
        m = re.search(pattern, raw)
        if m:
            return int(m[1])
    return None


def interval_report(before, after, first, last):
    if not first.get("pid") or first["pid"] != last.get("pid"):
        raise ValueError("Preview process changed or unavailable")
    if first["speed_selected_manually"] != last["speed_selected_manually"]:
        raise ValueError("Different speed labels")
    old, new = frame_samples(before), frame_samples(after)
    if not old:
        raise ValueError("Missing initial frame boundary")
    boundary = max(old)
    report = frame_stats(after, boundary)
    report["boundary_retained"] = boundary in new
    report["pss_change_kib"] = None
    if first.get("pss_kib") is not None and last.get("pss_kib") is not None:
        report["pss_change_kib"] = last["pss_kib"] - first["pss_kib"]
    return report


def collect(serial, speed, directory):
    def shell(*args):
        proc = subprocess.run(["adb", "-s", serial, "shell", *args],
                              capture_output=True, text=True, timeout=30)
        return proc.stdout if proc.returncode == 0 else ""
    pid = shell("pidof", PACKAGE).strip()
    if not pid.isdecimal():
        raise RuntimeError("Start the preview on the selected test device")
    directory.mkdir(parents=True, exist_ok=False)
    data = {"speed_selected_manually": speed, "package": PACKAGE, "pid": pid}
    for prop in ["ro.build.version.sdk", "ro.product.cpu.abi", "ro.kernel.qemu", "ro.product.model"]:
        data[prop] = shell("getprop", prop).strip() or None
    for key, args in {"frames": ["gfxinfo", PACKAGE, "framestats"], "thermal": ["thermalservice"],
                      "memory": ["meminfo", PACKAGE], "cpu": ["cpuinfo"]}.items():
        raw = shell("dumpsys", *args)
        if key == "cpu":
            raw = "\n".join(line for line in raw.splitlines() if PACKAGE in line)
        (directory/(key+".txt")).write_text(raw)
        if key == "frames":
            data["ui_frames"] = frame_stats(raw)
        if key == "memory":
            data["pss_kib"] = pss(raw)
    if shell("pidof", PACKAGE).strip() != pid:
        raise RuntimeError("Preview changed during capture")
    (directory/"report.json").write_text(json.dumps(data, indent=2))
    return data


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("serial")
    parser.add_argument("speed", type=int, choices=[1,2,3,4,5,8,30,120])
    parser.add_argument("destination", type=Path)
    parser.add_argument("--interval", type=int, choices=range(1, 901), metavar="SECONDS")
    options = parser.parse_args()
    dest = options.destination
    if options.interval:
        dest.mkdir(parents=True, exist_ok=False)
        first = collect(options.serial, options.speed, dest/"before")
        time.sleep(options.interval)
        last = collect(options.serial, options.speed, dest/"after")
        result = interval_report((dest/"before/frames.txt").read_text(),
                                 (dest/"after/frames.txt").read_text(), first, last)
        result["requested_wait_s"] = options.interval
        (dest/"interval.json").write_text(json.dumps(result, indent=2))
    else:
        result = collect(options.serial, options.speed, dest)
    print(json.dumps(result))
