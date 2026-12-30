#!/usr/bin/env python3
"""Read-only, bounded ADB collection of explicit OriginFall benchmark samples.

Open the game and start each in-game observation via its Benchmark overlay.
No APK install, reset, app restart, log clearing, input injection or device
settings change is performed. The game reports process intervals; Android
PSS/thermal are sampled externally and unavailable data remains null.
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
import re
import subprocess
import time

METRICS_MARKER = "ORIGINFALL_BENCHMARK_METRICS "
SAMPLE_MARKER = "ORIGINFALL_BENCHMARK_SAMPLE "
ERROR_MARKER = "ORIGINFALL_BENCHMARK_ERROR "
LIMIT_BYTES = 950
MAX_COUNTER_SAMPLES = 362
COUNTER_KEYS = {
    "fps", "draw_calls", "submitted_primitives", "active_triangles", "engine_static_bytes",
    "engine_static_peak_bytes", "reported_vram_bytes", "loaded_chunks", "detailed_chunks",
    "background_tick_usec", "citizen_r0", "citizen_r1", "citizen_r2", "active_citizens",
    "allocated_citizen_r0", "allocated_citizen_actors", "allocated_citizen_triangles",
}


def require(ok, reason):
    if not ok:
        raise RuntimeError(reason)


def finite_number(value, minimum=0):
    return type(value) in (int, float) and math.isfinite(value) and value >= minimum


def integer(value, minimum=0):
    return finite_number(value, minimum) and float(value).is_integer()


def checked_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, "Duplicate benchmark JSON field")
        result[key] = value
    return result


def decode_record(line, marker):
    payload = line.split(marker, 1)[1].strip()
    require(len((marker + payload).encode()) <= LIMIT_BYTES, "Overlong benchmark record")
    try:
        row = json.loads(payload, object_pairs_hook=checked_object)
    except json.JSONDecodeError as exc:
        raise RuntimeError("Malformed/truncated benchmark record") from exc
    require(isinstance(row, dict) and type(row.get("schema")) is int and row["schema"] == 1
            and isinstance(row.get("sample_id"), str) and re.fullmatch(r"[0-9]{1,24}", row["sample_id"]),
            "Invalid benchmark schema/sample identity")
    return row


def validate_metrics(row):
    require(set(row) == {"schema", "sample_id", "counter_samples", "sampled_peaks"},
            "Unexpected benchmark metric fields")
    require(type(row["counter_samples"]) is int and 0 < row["counter_samples"] <= MAX_COUNTER_SAMPLES,
            "Invalid bounded counter sample count")
    values = row["sampled_peaks"]
    # Earlier internal candidate receipts predated the visible/allocated
    # split. Normalize only that exact old field set to explicit unknowns.
    allocation_keys={"allocated_citizen_r0","allocated_citizen_actors","allocated_citizen_triangles"}
    if isinstance(values,dict) and set(values)==COUNTER_KEYS-allocation_keys:
        values.update({k:None for k in allocation_keys})
    require(isinstance(values, dict) and set(values) == COUNTER_KEYS
            and all(v is None or finite_number(v) for v in values.values()),
            "Invalid benchmark counter peaks")
    for key in ("reported_vram_bytes", "engine_static_bytes", "engine_static_peak_bytes"):
        require(values[key] is None or values[key] > 0, "Unavailable memory must be null")


def validate_summary(row):
    # Early candidate/debug receipts used observed_fps for the *process*
    # cadence. Normalize that one legacy alias, never accept both fields.
    if "observed_fps" in row and "observed_process_hz" not in row:
        row["observed_process_hz"]=row.pop("observed_fps")
    expected = {
        "schema", "sample_id", "speed", "window_km", "start_day", "end_day", "quality", "fps_cap",
        "auto_quality", "duration_seconds", "requested_seconds", "frames", "observed_process_hz",
        "p50_ms", "p95_ms", "p99_ms", "max_ms", "sample_cap_reached", "display_backend",
        "renderer", "os", "physical_device_verified",
    }
    require(set(row) == expected, "Incomplete/overlapping benchmark summary")
    require(row["speed"] in (0, 1, 2, 3, 4, 5, 8, 30, 120) and finite_number(row["speed"])
            and row["window_km"] in (8, 10, 12) and integer(row["window_km"])
            and integer(row["start_day"]) and integer(row["end_day"], row["start_day"])
            and row["quality"] in ("low", "balanced", "high")
            and row["fps_cap"] in (35, 45, 60, 90, 120) and integer(row["fps_cap"])
            and type(row["auto_quality"]) is bool,
            "Invalid benchmark workload")
    require(row["requested_seconds"] in (15, 60, 180) and finite_number(row["duration_seconds"], 0.000001)
            and integer(row["frames"], 1) and row["frames"] <= 21600
            and type(row["sample_cap_reached"]) is bool
            and (row["duration_seconds"] >= row["requested_seconds"] or row["sample_cap_reached"]),
            "Incomplete benchmark interval window")
    require(finite_number(row["observed_process_hz"], 0.000001)
            and math.isclose(row["observed_process_hz"], row["frames"] / row["duration_seconds"], rel_tol=1e-7),
            "Benchmark frame count/duration mismatch")
    quartiles = [row[k] for k in ("p50_ms", "p95_ms", "p99_ms", "max_ms")]
    require(all(finite_number(x, 0.000001) for x in quartiles) and quartiles == sorted(quartiles),
            "Invalid benchmark percentile order")
    require(all(isinstance(row[k], str) and row[k] for k in ("display_backend", "renderer", "os"))
            and row["physical_device_verified"] is False, "Unverified environment claim")


def parse_receipts(text):
    """Only a complete metrics-record then summary constitutes one sample.

    Return observations in wire order and all seen identities, including one
    in-flight metrics record. Missing, duplicated or malformed committed
    records fail; an uncommitted last metrics record is not a result.
    """
    pending = {}
    completed = set()
    seen = set()
    events = []
    for line in text.splitlines():
        require(ERROR_MARKER not in line, "Game rejected benchmark receipt")
        marker = METRICS_MARKER if METRICS_MARKER in line else SAMPLE_MARKER if SAMPLE_MARKER in line else None
        if marker is None:
            continue
        row = decode_record(line, marker)
        sample_id = row["sample_id"]
        require(sample_id not in completed, "Repeated benchmark sample identity")
        seen.add(sample_id)
        if marker == METRICS_MARKER:
            validate_metrics(row)
            require(sample_id not in pending and not pending, "Duplicate/foreign benchmark metrics")
            pending[sample_id] = row
            continue
        validate_summary(row)
        require(set(pending) == {sample_id}, "Missing/foreign benchmark metrics for committed sample")
        metric = pending.pop(sample_id)
        completed.add(sample_id)
        prefix = line.split(marker, 1)[0].split()
        epoch = float(prefix[0]) if prefix and re.fullmatch(r"[0-9]{9,}(?:\.[0-9]+)?", prefix[0]) else None
        events.append({**row, "counter_samples": metric["counter_samples"], "sampled_peaks": metric["sampled_peaks"],
                       "device_completion_epoch": epoch})
    return events, seen


def parse_pss(text):
    match = re.search(r"TOTAL PSS:\s*(\d+)", text) or re.search(r"^\s*TOTAL\s+(\d+)(?:\s|$)", text, re.M)
    return int(match.group(1)) if match and int(match.group(1)) > 0 else None


def parse_thermal(text):
    statuses = re.findall(r"(?:Current Thermal Status|Thermal Status)\s*:\s*(\d+)", text, re.I)
    status = next((int(x) for x in statuses if 0 <= int(x) <= 6), None)
    temperatures = []
    for match in re.finditer(r"Temperature\{mValue=(-?\d+(?:\.\d+)?),\s*mType=(-?\d+),\s*mName=([^,}]+),\s*mStatus=(\d+)\}", text):
        value, kind, name, severity = float(match[1]), int(match[2]), match[3], int(match[4])
        # Android Temperature.TYPE_CPU/GPU/BATTERY/SKIN/USB_PORT etc.
        # Unknown type or implausible temperature is not inferred from text.
        if 0 <= kind <= 15 and -50 <= value <= 150 and 0 <= severity <= 6 and len(temperatures) < 16:
            temperatures.append({"type": kind, "name": name[:80], "celsius": value, "status": severity})
    return {"status": status, "temperatures": temperatures} if status is not None or temperatures else None


def parse_mem_total(text):
    match = re.search(r"^MemTotal:\s*(\d+)\s*kB\s*$", text, re.M)
    return int(match.group(1)) if match and int(match.group(1)) > 0 else None


def epoch_pid_lines(text, pid):
    # Android 'logcat -v epoch' puts epoch/PID/TID before priority/tag.
    # Filter the exact PID even on API24 where --pid is unavailable.
    return "\n".join(line for line in text.splitlines()
                     if (parts := line.split()) and len(parts) >= 5 and parts[1] == pid
                     and re.fullmatch(r"[0-9]{9,}(?:\.[0-9]+)?", parts[0])
                     and any(marker in line for marker in (METRICS_MARKER, SAMPLE_MARKER, ERROR_MARKER)))


class ADB:
    def __init__(self, serial):
        self.serial = serial

    def run(self, *args, timeout=20, optional=False):
        try:
            result = subprocess.run(["adb", "-s", self.serial, *map(str, args)], capture_output=True,
                                    text=True, errors="replace", timeout=timeout, check=False)
        except (OSError, subprocess.TimeoutExpired):
            if optional:
                return ""
            raise
        if result.returncode:
            if optional:
                return ""
            raise RuntimeError(f"ADB command {args[0]} failed ({result.returncode})")
        return result.stdout.strip()

    def prop(self, key):
        return self.run("shell", "getprop", key, optional=True)

    def pid(self, package):
        value = self.run("shell", "pidof", package, optional=True)
        return value if re.fullmatch(r"[0-9]+", value) else ""

    def device_epoch(self):
        value = self.run("shell", "date", "+%s", optional=True)
        return int(value) if re.fullmatch(r"[0-9]{9,}", value) else None

    def receipts(self, pid, api):
        args = ["logcat", "-d", "-v", "epoch", "-t", "4000"]
        if api >= 28:
            args.append(f"--pid={pid}")
        return epoch_pid_lines(self.run(*args, timeout=30), pid)


def device_info(adb, package, operator_physical=False):
    api_text = adb.prop("ro.build.version.sdk")
    require(api_text.isdigit(), "Cannot read Android API version")
    api = int(api_text)
    qemu = adb.prop("ro.kernel.qemu")
    boot_qemu = adb.prop("ro.boot.qemu")
    model = adb.prop("ro.product.model")
    hardware = adb.prop("ro.hardware")
    primary = adb.prop("ro.product.cpu.abi")
    bridge = adb.prop("ro.dalvik.vm.native.bridge")
    package_dump = adb.run("shell", "dumpsys", "package", package, optional=True)
    abi = re.search(r"primaryCpuAbi=([^\s]+)", package_dump)
    apk_abi = abi.group(1) if abi and abi.group(1) not in ("null", "none") else None
    emulator = qemu.lower() in ("1", "true") or boot_qemu.lower() in ("1", "true") or any(
        x in (hardware+" "+model).lower() for x in ("ranchu", "goldfish", "sdk_gphone", "android sdk built"))
    translated = apk_abi != primary if apk_abi and primary else None
    require(not (operator_physical and emulator), "Operator physical confirmation conflicts with emulator properties")
    execution = ("emulator_translated" if translated is True else "emulator_native" if translated is False else "emulator_abi_unknown") if emulator else (
        "operator_confirmed_physical" if operator_physical else "android_unclassified")
    return {"api": api, "model": model or None, "hardware": hardware or None, "primary_abi": primary or None,
            "apk_abi": apk_abi, "native_bridge": bridge or None, "translated_execution": translated,
            "emulator_detected": emulator, "execution_kind": execution, "operator_physical_confirmation": operator_physical,
            "physical_device_verified": False, "device_ram_kib": parse_mem_total(adb.run("shell", "cat", "/proc/meminfo", optional=True))}


def observe_os(adb, pid, api):
    before = adb.device_epoch()
    pss = parse_pss(adb.run("shell", "dumpsys", "meminfo", pid, timeout=25, optional=True))
    thermal = parse_thermal(adb.run("shell", "dumpsys", "thermalservice", timeout=12, optional=True)) if api >= 29 else None
    after = adb.device_epoch()
    return {"device_epoch_before": before, "device_epoch_after": after, "pss_kib": pss, "thermal": thermal}


def align_os_samples(event, polls):
    end = event.get("device_completion_epoch")
    start = end - event["duration_seconds"] if end is not None else None
    contained = []
    overlapping = []
    if end is not None:
        for poll in polls:
            a, b = poll["device_epoch_before"], poll["device_epoch_after"]
            if a is None or b is None or b < a:
                continue
            # Device date is rounded to whole seconds. Require both ends plus
            # a one-second uncertainty margin to establish full containment.
            if a <= end and b + 1 >= start:
                overlapping.append(poll)
            if a >= start and b + 1 <= end:
                contained.append(poll)
    pss = [p["pss_kib"] for p in contained if p["pss_kib"] is not None]
    thermal_statuses = [p["thermal"]["status"] for p in contained if p["thermal"] is not None and p["thermal"]["status"] is not None]
    return {"estimated_device_start_epoch": start, "device_completion_epoch": end,
            "fully_contained_samples": len(contained), "overlapping_samples": len(overlapping),
            "observed_peak_pss_kib": max(pss, default=None), "observed_peak_thermal_status": max(thermal_statuses, default=None),
            "samples": contained, "scope": "Sampled process PSS and Android thermal-service status, not continuous peaks, CPU/GPU frequency or GPU VRAM. Device wall-clock log completion time bounds the estimate."}


def run_collection(args, adb):
    package = args.package
    require(re.fullmatch(r"[A-Za-z][A-Za-z0-9_.]{1,127}", package), "Invalid package name")
    process = adb.pid(package)
    require(process, "Open the intended OriginFall app before collecting; exactly one process is required")
    info = device_info(adb, package, args.operator_physical)
    baseline_rows, baseline = parse_receipts(adb.receipts(process, info["api"]))
    # Only the CI launcher for a freshly installed, distinct QA app may
    # collect already-completed records from that known fresh process.
    # The normal operator CLI never exposes this switch.
    include_fixture=bool(getattr(args,"include_existing_fixture",False))
    require(not include_fixture or (package=="com.originfall.telemetryqa" and info["emulator_detected"] and info["api"]==24 and info["primary_abi"]=="x86_64" and info["apk_abi"] in (None,"x86_64")),
            "Existing fixture observations permitted only in the disposable QA emulator")
    result = {"schema": 1, "ok": False, "status": "collecting", "device": info, "package": package,
              "requested_speeds": args.speeds, "requested_seconds": args.seconds, "window_km": args.window,
              "samples": [], "os_polls": [], "physical_device_verified": False,
              "completed_before_collector":len(baseline_rows) if include_fixture else 0}
    seen = set() if include_fixture else set(baseline)
    selected = set()
    deadline = time.monotonic() + args.timeout
    try:
        while time.monotonic() < deadline and len(selected) < len(args.speeds):
            require(adb.pid(package) == process, "App process died or changed during the soak")
            result["os_polls"].append(observe_os(adb, process, info["api"]))
            events, _ = parse_receipts(adb.receipts(process, info["api"]))
            for event in events:
                id = event["sample_id"]
                if id in seen:
                    continue
                seen.add(id)
                speed = event["speed"]
                if speed not in args.speeds or speed in selected:
                    continue
                require(event["os"] == "Android" and event["display_backend"] != "headless"
                        and event["renderer"] == "gl_compatibility", "Not an Android Compatibility observation")
                if event["window_km"] != args.window or event["requested_seconds"] != args.seconds:
                    continue
                require(event["duration_seconds"] >= args.seconds and not event["sample_cap_reached"],
                        "Sample cap reached, or the requested soak duration was not completed")
                event["android_os"] = align_os_samples(event, result["os_polls"])
                result["samples"].append(event)
                selected.add(speed)
                print(f"Accepted {speed}x • {event['duration_seconds']:.1f} s • p95 {event['p95_ms']:.2f} ms", flush=True)
            args.output.write_text(json.dumps(result, indent=2)+"\n")
            if len(selected) < len(args.speeds):
                time.sleep(args.poll)
        require(selected == set(args.speeds), "Timed out before all requested speed samples were observed")
        result.update(ok=True, status="complete")
    except KeyboardInterrupt:
        result.update(ok=False, status="cancelled", error="Collector interrupted by operator")
        raise
    except Exception as exc:
        result.update(ok=False, status="failed", error=str(exc))
        raise
    finally:
        args.output.write_text(json.dumps(result, indent=2)+"\n")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial", required=True, help="Explicit authorized ADB device/emulator serial")
    parser.add_argument("--package", default="com.originfall.preview")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--speeds", nargs="+", type=int, choices=(1, 8, 120), default=[1, 8, 120])
    parser.add_argument("--seconds", type=int, choices=(15, 60, 180), default=60)
    parser.add_argument("--window", type=int, choices=(8, 10, 12), default=12)
    parser.add_argument("--poll", type=int, choices=range(2, 31), default=5)
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--operator-physical", action="store_true", help="Operator confirms a real phone; does not certify hardware performance")
    args = parser.parse_args()
    require(len(args.speeds) == len(set(args.speeds)) and 30 <= args.timeout <= 3600, "Invalid bounded collection request")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    require(not args.output.exists(), "Choose a new report path; refusing to overwrite previous evidence")
    try:
        run_collection(args, ADB(args.serial))
    except Exception as exc:
        if not args.output.exists():
            args.output.write_text(json.dumps({"schema": 1, "ok": False, "status": "failed", "error": str(exc),
                                               "physical_device_verified": False}, indent=2)+"\n")
        raise


if __name__ == "__main__":
    main()
