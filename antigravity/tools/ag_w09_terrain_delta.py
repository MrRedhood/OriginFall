#!/usr/bin/env python3
"""AG-W09 (v2 hardened): Bounded local terrain alteration geometry delta contract.

Addresses all adversarial findings in Dot's `antigravity/modules/AG-W09/dot_review_20270101.md`:
1. Strict operation sign semantics: `cut` and `canal` require all deltas <= 0; `fill` requires all >= 0.
2. True spatial locality: every op's bounding box must fit within `MAX_OP_SPAN_M = 64` m.
3. Exact per-op receipt validation on restore (forged `cut_mm_total`/`fill_mm_total` rejected,
   never silently normalized).
4. Finite soil balance enforcement: `fill` cannot exceed available excavated/owned soil stock
   (`available_soil_mm`); `cut`/`canal` credits excavated soil stock.
5. Retired operation IDs (`retired_op_ids`) cannot be reused even after `undo_last()`.
6. Global caps: `MAX_OPS = 2_048` and `MAX_GLOBAL_CELLS = 16_384`.
7. Bound to explicit world descriptor (`world_seed`, `world_size_m` in {1_000_000, 1_500_000},
   `terrain_revision`).

Pure standalone contract — NOT wired into live terrain or pathfinding.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 2
SUPPORTED_WORLD_SIZES_M = (1_000_000, 1_500_000)  # V1 planar & V2 virtual square
DEFAULT_WORLD_SIZE_M = 1_500_000
MAX_CELL_DELTA_MM = 30_000
MAX_OP_CELLS = 256
MAX_OP_SPAN_M = 64
MAX_OPS = 2_048
MAX_GLOBAL_CELLS = 16_384
VALID_OP_KINDS = ("cut", "fill", "flatten", "canal", "grade")


def _check_finite(val: float, name: str) -> float:
    if isinstance(val, bool) or not isinstance(val, (int, float)) or not math.isfinite(val):
        raise ValueError(f"{name} must be a finite number, got {val!r}")
    return float(val)


def _check_int(val: Any, name: str) -> int:
    if isinstance(val, bool) or not isinstance(val, int):
        raise ValueError(f"{name} must be an int, got {val!r}")
    return val


@dataclass(frozen=True)
class TerrainOp:
    op_id: str
    kind: str
    cell_deltas_mm: dict[str, int]
    cut_mm_total: int
    fill_mm_total: int


class TerrainDeltaStore:
    """Hardened, bounded, bit-exact reversible local terrain delta ledger."""

    def __init__(
        self,
        world_seed: int = 20270101,
        world_size_m: int = DEFAULT_WORLD_SIZE_M,
        terrain_revision: int = 1,
        initial_soil_mm: int = 0,
    ) -> None:
        _check_int(world_seed, "world_seed")
        _check_int(world_size_m, "world_size_m")
        if world_size_m not in SUPPORTED_WORLD_SIZES_M:
            raise ValueError(f"Unsupported world_size_m {world_size_m}; expected {SUPPORTED_WORLD_SIZES_M}")
        _check_int(terrain_revision, "terrain_revision")
        if terrain_revision <= 0:
            raise ValueError("terrain_revision must be positive")
        _check_int(initial_soil_mm, "initial_soil_mm")
        if initial_soil_mm < 0:
            raise ValueError("initial_soil_mm must be non-negative")

        self.world_seed: int = world_seed
        self.world_size_m: int = world_size_m
        self.terrain_revision: int = terrain_revision
        self.initial_soil_mm: int = initial_soil_mm
        self.available_soil_mm: int = initial_soil_mm

        self.cell_deltas_mm: dict[str, int] = {}
        self.ops: list[TerrainOp] = []
        self._seen_op_ids: set[str] = set()
        self._retired_op_ids: set[str] = set()
        self.total_cut_mm: int = 0
        self.total_fill_mm: int = 0

    def _cell_key(self, cx: int, cz: int) -> str:
        cx_i = _check_int(cx, "cx")
        cz_i = _check_int(cz, "cz")
        if not (0 <= cx_i < self.world_size_m and 0 <= cz_i < self.world_size_m):
            raise ValueError(f"Cell ({cx_i}, {cz_i}) outside {self.world_size_m} m world bounds")
        return f"{cx_i},{cz_i}"

    def get_delta_mm(self, cx: int, cz: int) -> int:
        return self.cell_deltas_mm.get(self._cell_key(cx, cz), 0)

    def apply_op(
        self,
        op_id: str,
        kind: str,
        deltas_m: dict[tuple[int, int], float],
    ) -> TerrainOp:
        if len(self.ops) >= MAX_OPS:
            raise RuntimeError(f"Reached MAX_OPS ({MAX_OPS})")
        if not isinstance(op_id, str) or not op_id.strip():
            raise ValueError("op_id must be a non-empty string")
        if op_id in self._seen_op_ids or op_id in self._retired_op_ids:
            raise ValueError(f"Duplicate or retired terrain op_id: {op_id!r}")
        if kind not in VALID_OP_KINDS:
            raise ValueError(f"Invalid terrain op kind: {kind!r}")
        if not isinstance(deltas_m, dict) or not deltas_m:
            raise ValueError("deltas_m must be a non-empty dict")
        if len(deltas_m) > MAX_OP_CELLS:
            raise ValueError(f"Patch exceeds max cells per op ({MAX_OP_CELLS})")

        xs: list[int] = []
        zs: list[int] = []
        quantized: dict[str, int] = {}
        cut_mm = 0
        fill_mm = 0
        new_cells = 0

        for coord, dm in deltas_m.items():
            if not isinstance(coord, tuple) or len(coord) != 2:
                raise ValueError(f"Invalid coordinate tuple: {coord!r}")
            ck = self._cell_key(coord[0], coord[1])
            d_val = _check_finite(dm, f"delta@{ck}")
            d_mm = int(round(d_val * 1000.0))
            if d_mm == 0:
                continue
            # Strict sign semantics per operation kind
            if kind in ("cut", "canal") and d_mm > 0:
                raise ValueError(f"Operation kind {kind!r} cannot have positive delta {d_mm} mm at {ck}")
            if kind == "fill" and d_mm < 0:
                raise ValueError(f"Operation kind 'fill' cannot have negative delta {d_mm} mm at {ck}")

            new_total = self.cell_deltas_mm.get(ck, 0) + d_mm
            if abs(new_total) > MAX_CELL_DELTA_MM:
                raise ValueError(f"Cumulative delta at {ck} ({new_total} mm) exceeds ±{MAX_CELL_DELTA_MM} mm cap")
            if ck not in self.cell_deltas_mm:
                new_cells += 1
            xs.append(coord[0])
            zs.append(coord[1])
            quantized[ck] = d_mm
            if d_mm < 0:
                cut_mm += -d_mm
            else:
                fill_mm += d_mm

        if not quantized:
            raise ValueError("Operation produces zero non-zero millimeter deltas")

        # Spatial locality check (bounding box span <= MAX_OP_SPAN_M)
        if (max(xs) - min(xs)) > MAX_OP_SPAN_M or (max(zs) - min(zs)) > MAX_OP_SPAN_M:
            raise ValueError(f"Patch exceeds spatial locality span cap ({MAX_OP_SPAN_M} m)")

        if len(self.cell_deltas_mm) + new_cells > MAX_GLOBAL_CELLS:
            raise RuntimeError(f"Patch would exceed MAX_GLOBAL_CELLS ({MAX_GLOBAL_CELLS})")

        # Finite soil stock check: fill cannot exceed available + cut in this op
        if fill_mm > (self.available_soil_mm + cut_mm):
            raise RuntimeError(
                f"Insufficient soil stock for fill: need {fill_mm} mm, available {self.available_soil_mm + cut_mm} mm"
            )

        for ck, d_mm in quantized.items():
            new_val = self.cell_deltas_mm.get(ck, 0) + d_mm
            if new_val == 0:
                self.cell_deltas_mm.pop(ck, None)
            else:
                self.cell_deltas_mm[ck] = new_val

        op = TerrainOp(
            op_id=op_id,
            kind=kind,
            cell_deltas_mm=dict(sorted(quantized.items())),
            cut_mm_total=cut_mm,
            fill_mm_total=fill_mm,
        )
        self.ops.append(op)
        self._seen_op_ids.add(op_id)
        self.total_cut_mm += cut_mm
        self.total_fill_mm += fill_mm
        self.available_soil_mm = self.available_soil_mm + cut_mm - fill_mm
        return op

    def undo_last(self) -> TerrainOp | None:
        if not self.ops:
            return None
        op = self.ops.pop()
        self._seen_op_ids.remove(op.op_id)
        # Retire op_id permanently so it can never be reused
        self._retired_op_ids.add(op.op_id)
        for ck, d_mm in op.cell_deltas_mm.items():
            new_val = self.cell_deltas_mm.get(ck, 0) - d_mm
            if new_val == 0:
                self.cell_deltas_mm.pop(ck, None)
            else:
                self.cell_deltas_mm[ck] = new_val
        self.total_cut_mm -= op.cut_mm_total
        self.total_fill_mm -= op.fill_mm_total
        self.available_soil_mm = self.available_soil_mm - op.cut_mm_total + op.fill_mm_total
        return op

    def net_soil_balance_mm(self) -> int:
        return self.total_cut_mm - self.total_fill_mm

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "world_seed": self.world_seed,
            "world_size_m": self.world_size_m,
            "terrain_revision": self.terrain_revision,
            "initial_soil_mm": self.initial_soil_mm,
            "available_soil_mm": self.available_soil_mm,
            "cell_deltas_mm": dict(sorted(self.cell_deltas_mm.items())),
            "ops": [asdict(o) for o in self.ops],
            "retired_op_ids": sorted(self._retired_op_ids),
            "total_cut_mm": self.total_cut_mm,
            "total_fill_mm": self.total_fill_mm,
        }
        payload["digest"] = hashlib.sha256(
            json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        return payload

    @classmethod
    def from_save_dict(cls, data: dict[str, Any]) -> "TerrainDeltaStore":
        if not isinstance(data, dict) or data.get("schema") != SCHEMA_VERSION:
            raise ValueError("Invalid terrain delta save schema")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Terrain delta save digest mismatch")

        store = cls(
            world_seed=data["world_seed"],
            world_size_m=data["world_size_m"],
            terrain_revision=data["terrain_revision"],
            initial_soil_mm=data["initial_soil_mm"],
        )
        for odict in data.get("ops") or []:
            if not isinstance(odict, dict):
                raise ValueError("Malformed terrain op entry")
            deltas_m: dict[tuple[int, int], float] = {}
            for ck, d_mm in (odict.get("cell_deltas_mm") or {}).items():
                parts = str(ck).split(",")
                if len(parts) != 2:
                    raise ValueError(f"Malformed cell key: {ck!r}")
                d_int = _check_int(d_mm, f"delta_mm@{ck}")
                deltas_m[(int(parts[0]), int(parts[1]))] = d_int / 1000.0
            replayed = store.apply_op(odict["op_id"], odict["kind"], deltas_m)
            # Reject forged per-operation cut/fill totals (never silently normalize)
            if (
                odict.get("cut_mm_total") != replayed.cut_mm_total
                or odict.get("fill_mm_total") != replayed.fill_mm_total
            ):
                raise ValueError(f"Per-op cut/fill mismatch in op {odict['op_id']!r}")

        retired = data.get("retired_op_ids") or []
        if not isinstance(retired, list) or any(not isinstance(r, str) or not r for r in retired):
            raise ValueError("Invalid retired_op_ids list")
        if set(retired) & store._seen_op_ids:
            raise ValueError("retired_op_ids overlaps active ops")
        store._retired_op_ids = set(retired)

        if store.cell_deltas_mm != (data.get("cell_deltas_mm") or {}):
            raise ValueError("Serialized cell_deltas_mm disagrees with replayed ops log")
        if store.total_cut_mm != data.get("total_cut_mm") or store.total_fill_mm != data.get("total_fill_mm"):
            raise ValueError("Serialized cut/fill totals disagree with replayed ops log")
        if store.available_soil_mm != data.get("available_soil_mm"):
            raise ValueError("Serialized available_soil_mm disagrees with replayed ops log")
        return store
