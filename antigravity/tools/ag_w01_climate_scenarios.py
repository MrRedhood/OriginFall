#!/usr/bin/env python3
"""AG-W01: Deterministic climate & terrain-bias scenario math helper.

Pure stateless equations designed to layer on top of OriginFall's existing
single seeded world (1,500 x 1,500 km V2 or 1,000 x 1,000 km V1) without
creating a second world owner:
- Authoritative immutable climate profiles: `mild`, `temperate`, `harsh`.
- Authoritative immutable terrain-bias profiles: `balanced`, `valley`, `mountain`.
- Strict validation: rejects bools, non-finite floats (NaN/Inf), unknown profile
  keys, unsupported world sizes, and out-of-bounds coordinates.
- Deterministic region & seasonal temperature/precipitation/elevation offsets
  derived purely from `(world_seed, x_m, z_m, day, climate_id, terrain_bias_id)`.
- Bounded outputs clamped to physically sane ranges (temperature `[-55, 55] °C`,
  precipitation multiplier `[0.2, 2.5]`, elevation `[0, 6000] m`).

Standalone math proposal — NOT wired into live world generation.
"""

from __future__ import annotations

import hashlib
import math
from dataclasses import dataclass
from typing import Any

SUPPORTED_WORLD_SIZES_M = (1_000_000, 1_500_000)
MAX_ELEVATION_M = 6000.0
MIN_TEMP_C = -55.0
MAX_TEMP_C = 55.0


@dataclass(frozen=True)
class ClimateProfile:
    climate_id: str
    temp_offset_c: float
    seasonal_amplitude_c: float
    precip_mult: float
    winter_severity_mult: float


@dataclass(frozen=True)
class TerrainBiasProfile:
    bias_id: str
    elevation_offset_m: float
    ridge_scale: float
    valley_depth_m: float


CLIMATE_PROFILES: dict[str, ClimateProfile] = {
    "mild": ClimateProfile(
        climate_id="mild",
        temp_offset_c=3.0,
        seasonal_amplitude_c=10.0,
        precip_mult=1.15,
        winter_severity_mult=0.70,
    ),
    "temperate": ClimateProfile(
        climate_id="temperate",
        temp_offset_c=0.0,
        seasonal_amplitude_c=16.0,
        precip_mult=1.00,
        winter_severity_mult=1.00,
    ),
    "harsh": ClimateProfile(
        climate_id="harsh",
        temp_offset_c=-4.5,
        seasonal_amplitude_c=23.0,
        precip_mult=0.65,
        winter_severity_mult=1.45,
    ),
}

TERRAIN_BIAS_PROFILES: dict[str, TerrainBiasProfile] = {
    "balanced": TerrainBiasProfile(
        bias_id="balanced",
        elevation_offset_m=0.0,
        ridge_scale=1.00,
        valley_depth_m=0.0,
    ),
    "valley": TerrainBiasProfile(
        bias_id="valley",
        elevation_offset_m=-60.0,
        ridge_scale=0.80,
        valley_depth_m=120.0,
    ),
    "mountain": TerrainBiasProfile(
        bias_id="mountain",
        elevation_offset_m=220.0,
        ridge_scale=1.35,
        valley_depth_m=0.0,
    ),
}


def _check_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int):
        raise ValueError(f"{name} must be an int, got {val!r}")
    return val


def _check_finite(val: Any, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_coords(x_m: float, z_m: float, world_size_m: int) -> tuple[float, float]:
    _check_int(world_size_m, "world_size_m")
    if world_size_m not in SUPPORTED_WORLD_SIZES_M:
        raise ValueError(f"Unsupported world_size_m {world_size_m}; expected {SUPPORTED_WORLD_SIZES_M}")
    xf = _check_finite(x_m, "x_m")
    zf = _check_finite(z_m, "z_m")
    if not (0.0 <= xf < world_size_m and 0.0 <= zf < world_size_m):
        raise ValueError(f"Coordinates ({xf}, {zf}) outside {world_size_m} m world bounds")
    return xf, zf


def _regional_noise_unit(world_seed: int, region_x: int, region_z: int, salt: str) -> float:
    """Deterministic value in [-1.0, 1.0] keyed to a 10 km region."""
    payload = f"originfall:ag_w01:{salt}:{world_seed}:{region_x}:{region_z}".encode("utf-8")
    raw = int.from_bytes(hashlib.sha256(payload).digest()[:8], "big")
    return (raw / float((1 << 64) - 1)) * 2.0 - 1.0


def evaluate_climate_modifier(
    world_seed: int,
    x_m: float,
    z_m: float,
    day: int,
    base_temp_c: float,
    base_precip_mm: float,
    climate_id: str = "temperate",
    world_size_m: int = 1_500_000,
) -> dict[str, Any]:
    """Return deterministic bounded temperature and precipitation adjustments."""
    seed = _check_int(world_seed, "world_seed")
    xf, zf = _check_coords(x_m, z_m, world_size_m)
    day_i = _check_int(day, "day")
    if day_i < 0:
        raise ValueError("day must be non-negative")
    bt = _check_finite(base_temp_c, "base_temp_c")
    bp = _check_finite(base_precip_mm, "base_precip_mm")
    if bp < 0.0:
        raise ValueError("base_precip_mm must be non-negative")
    if climate_id not in CLIMATE_PROFILES:
        raise ValueError(f"Unknown climate_id: {climate_id!r}")

    prof = CLIMATE_PROFILES[climate_id]
    reg_x = int(xf // 10_000.0)
    reg_z = int(zf // 10_000.0)
    lat_norm = (zf / float(world_size_m)) * 2.0 - 1.0  # -1 south .. +1 north
    phase = 2.0 * math.pi * ((day_i % 365) / 365.0)
    seasonal_swing = -math.cos(phase) * (prof.seasonal_amplitude_c * 0.5)
    reg_jitter_c = _regional_noise_unit(seed, reg_x, reg_z, "temp") * 1.5
    temp_c = max(MIN_TEMP_C, min(MAX_TEMP_C, bt + prof.temp_offset_c + seasonal_swing + reg_jitter_c - abs(lat_norm) * 4.0))

    precip_jitter = 1.0 + _regional_noise_unit(seed, reg_x, reg_z, "precip") * 0.15
    precip_mult = max(0.2, min(2.5, prof.precip_mult * precip_jitter))
    precip_mm = round(bp * precip_mult, 3)

    return {
        "climate_id": climate_id,
        "region": [reg_x, reg_z],
        "day_of_year": day_i % 365,
        "adjusted_temp_c": round(temp_c, 2),
        "precip_multiplier": round(precip_mult, 4),
        "adjusted_precip_mm": precip_mm,
        "winter_severity_mult": prof.winter_severity_mult,
    }


def evaluate_terrain_bias(
    world_seed: int,
    x_m: float,
    z_m: float,
    base_elevation_m: float,
    bias_id: str = "balanced",
    world_size_m: int = 1_500_000,
) -> dict[str, Any]:
    """Return deterministic bounded elevation adjusted by terrain-bias scenario."""
    seed = _check_int(world_seed, "world_seed")
    xf, zf = _check_coords(x_m, z_m, world_size_m)
    be = _check_finite(base_elevation_m, "base_elevation_m")
    if be < 0.0 or be > MAX_ELEVATION_M:
        raise ValueError(f"base_elevation_m out of [0, {MAX_ELEVATION_M}]: {be}")
    if bias_id not in TERRAIN_BIAS_PROFILES:
        raise ValueError(f"Unknown bias_id: {bias_id!r}")

    prof = TERRAIN_BIAS_PROFILES[bias_id]
    reg_x = int(xf // 10_000.0)
    reg_z = int(zf // 10_000.0)
    ridge_wave = math.sin(xf / 25_000.0) * math.cos(zf / 25_000.0)
    reg_jitter_m = _regional_noise_unit(seed, reg_x, reg_z, "elev") * 15.0

    raw_elev = (
        be * prof.ridge_scale
        + prof.elevation_offset_m
        - (prof.valley_depth_m * max(0.0, -ridge_wave))
        + reg_jitter_m
    )
    clamped = max(0.0, min(MAX_ELEVATION_M, raw_elev))
    return {
        "bias_id": bias_id,
        "region": [reg_x, reg_z],
        "base_elevation_m": round(be, 2),
        "adjusted_elevation_m": round(clamped, 2),
    }
