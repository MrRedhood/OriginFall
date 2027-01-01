#!/usr/bin/env python3
"""AG-W09: Bounded local terrain alteration geometry delta contract.

Pure deterministic math & reversible delta store (no live terrain owner or pathfinding):
- Enforces the canonical 1,500 x 1,500 km virtual world bounds (`0 <= x, z < 1_500_000` m).
- Uses integer millimeters (mm) for all height deltas so undo/revert is bit-exact
  with zero floating-point drift across arbitrary chains of operations.
- Bounds per-operation patch size (`<= 256` cells) and per-cell cumulative delta (`±30_000` mm).
- Tracks exact net soil balance (`cut_mm - fill_mm`) for downstream earthworks accounting.
- Rejects non-finite values (`NaN`/`Inf`), out-of-bounds coordinates, duplicate op IDs,
  unknown op kinds, and malformed save snapshots.
"""

from __future__ import annotations

import hashlib
import json
import math
from dataclasses import asdict, dataclass
from typing import Any

SCHEMA_VERSION = 1
WORLD_SIZE_M = 1_500_000
MAX_CELL_DELTA_MM = 30_000   # ±30 m cumulative alteration cap per cell
MAX_OP_CELLS = 256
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
    cell_deltas_mm: dict[str, int]  # "cx,cz" -> delta_mm
    cut_mm_total: int
    fill_mm_total: int


def cell_key(cx: int, cz: int) -> str:
    cx_i = _check_int(cx, "cx")
    cz_i = _check_int(cz, "cz")
    if not (0 <= cx_i < WORLD_SIZE_M and 0 <= cz_i < WORLD_SIZE_M):
        raise ValueError(f"Cell ({cx_i}, {cz_i}) outside 1500x1500 km world bounds")
    return f"{cx_i},{cz_i}"


class TerrainDeltaStore:
    """Bounded, bit-exact reversible local terrain delta ledger."""

    def __init__(self) -> None:
        self.cell_deltas_mm: dict[str, int] = {}
        self.ops: list[TerrainOp] = []
        self._op_ids: set[str] = set()
        self.total_cut_mm: int = 0
        self.total_fill_mm: int = 0

    def get_delta_mm(self, cx: int, cz: int) -> int:
        return self.cell_deltas_mm.get(cell_key(cx, cz), 0)

    def apply_op(
        self,
        op_id: str,
        kind: str,
        deltas_m: dict[tuple[int, int], float],
    ) -> TerrainOp:
        if not isinstance(op_id, str) or not op_id.strip():
            raise ValueError("op_id must be a non-empty string")
        if op_id in self._op_ids:
            raise ValueError(f"Duplicate terrain op_id: {op_id!r}")
        if kind not in VALID_OP_KINDS:
            raise ValueError(f"Invalid terrain op kind: {kind!r}")
        if not isinstance(deltas_m, dict) or not deltas_m:
            raise ValueError("deltas_m must be a non-empty dict")
        if len(deltas_m) > MAX_OP_CELLS:
            raise ValueError(f"Patch exceeds max cells per op ({MAX_OP_CELLS})")

        # Validate atomically before mutating state
        quantized: dict[str, int] = {}
        cut_mm = 0
        fill_mm = 0
        for coord, dm in deltas_m.items():
            if not isinstance(coord, tuple) or len(coord) != 2:
                raise ValueError(f"Invalid coordinate tuple: {coord!r}")
            ck = cell_key(coord[0], coord[1])
            d_val = _check_finite(dm, f"delta@{ck}")
            d_mm = int(round(d_val * 1000.0))
            if d_mm == 0:
                continue
            new_total = self.cell_deltas_mm.get(ck, 0) + d_mm
            if abs(new_total) > MAX_CELL_DELTA_MM:
                raise ValueError(
                    f"Cumulative delta at {ck} ({new_total} mm) exceeds ±{MAX_CELL_DELTA_MM} mm cap"
                )
            quantized[ck] = d_mm
            if d_mm < 0:
                cut_mm += -d_mm
            else:
                fill_mm += d_mm

        if not quantized:
            raise ValueError("Operation produces zero non-zero millimeter deltas")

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
        self._op_ids.add(op_id)
        self.total_cut_mm += cut_mm
        self.total_fill_mm += fill_mm
        return op

    def undo_last(self) -> TerrainOp | None:
        if not self.ops:
            return None
        op = self.ops.pop()
        self._op_ids.remove(op.op_id)
        for ck, d_mm in op.cell_deltas_mm.items():
            new_val = self.cell_deltas_mm.get(ck, 0) - d_mm
            if new_val == 0:
                self.cell_deltas_mm.pop(ck, None)
            else:
                self.cell_deltas_mm[ck] = new_val
        self.total_cut_mm -= op.cut_mm_total
        self.total_fill_mm -= op.fill_mm_total
        return op

    def net_soil_balance_mm(self) -> int:
        """Positive = surplus excavated soil; negative = net borrowed fill."""
        return self.total_cut_mm - self.total_fill_mm

    def to_save_dict(self) -> dict[str, Any]:
        payload = {
            "schema": SCHEMA_VERSION,
            "world_size_m": WORLD_SIZE_M,
            "cell_deltas_mm": dict(sorted(self.cell_deltas_mm.items())),
            "ops": [asdict(o) for o in self.ops],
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
        if data.get("world_size_m") != WORLD_SIZE_M:
            raise ValueError("Mismatched world_size_m")
        check_obj = {k: v for k, v in data.items() if k != "digest"}
        actual = hashlib.sha256(
            json.dumps(check_obj, sort_keys=True, separators=(",", ":")).encode("utf-8")
        ).hexdigest()
        if data.get("digest") != actual:
            raise ValueError("Terrain delta save digest mismatch")

        # Recompute cell deltas and totals strictly from ops log to prevent forged aggregates
        store = cls()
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
            store.apply_op(odict["op_id"], odict["kind"], deltas_m)

        if store.cell_deltas_mm != (data.get("cell_deltas_mm") or {}):
            raise ValueError("Serialized cell_deltas_mm disagrees with replayed ops log")
        if store.total_cut_mm != data.get("total_cut_mm") or store.total_fill_mm != data.get("total_fill_mm"):
            raise ValueError("Serialized cut/fill totals disagree with replayed ops log")
        return store
