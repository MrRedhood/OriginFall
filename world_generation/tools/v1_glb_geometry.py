#!/usr/bin/env python3
"""Read/write GLB 2.0 safely, preserving untouched buffers and scene records.

Pure-Python utility used by the Blender V1 geometry preparation and CI audit.
The original source file is never modified.
"""
from __future__ import annotations
import copy
from collections import Counter
import hashlib
import json
import math
import struct
from pathlib import Path

COMPONENT = {
    5120: ("b", 1, -128, 127), 5121: ("B", 1, 0, 255),
    5122: ("h", 2, -32768, 32767), 5123: ("H", 2, 0, 65535),
    5125: ("I", 4, 0, 4294967295), 5126: ("f", 4, None, None),
}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4, "MAT3": 9, "MAT4": 16}


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


class GLB:
    def __init__(self, path: Path):
        self.path = Path(path)
        raw = self.path.read_bytes()
        if len(raw) < 20:
            raise ValueError("Truncated GLB")
        magic, version, length = struct.unpack_from("<4sII", raw)
        if magic != b"glTF" or version != 2 or length != len(raw):
            raise ValueError("Invalid GLB header")
        self.doc = None
        self.bin = None
        offset = 12
        while offset < len(raw):
            if offset + 8 > len(raw):
                raise ValueError("Truncated chunk header")
            size, typ = struct.unpack_from("<I4s", raw, offset)
            offset += 8
            if size % 4 or offset + size > len(raw):
                raise ValueError("Invalid chunk size")
            data = raw[offset: offset + size]
            offset += size
            if typ == b"JSON" and self.doc is None:
                self.doc = json.loads(data.decode("utf-8"))
            elif typ == b"BIN\0" and self.bin is None:
                self.bin = bytearray(data)
            else:
                raise ValueError(f"Unsupported GLB chunk: {typ}")
        if self.doc is None or self.bin is None:
            raise ValueError("Missing JSON or BIN")
        if len(self.doc.get("buffers", [])) != 1 or "uri" in self.doc["buffers"][0]:
            raise ValueError("Requires one embedded buffer")
        payload = int(self.doc["buffers"][0]["byteLength"])
        if payload > len(self.bin) or len(self.bin) - payload > 3:
            raise ValueError("Buffer/chunk length mismatch")
        # Preserve all original logical bytes; padding may be reused.
        self.bin = self.bin[:payload]
        self.original_doc = copy.deepcopy(self.doc)
        self.original_size = len(self.bin)

    def values(self, accessor_id: int, normalized: bool = True) -> list:
        a = self.doc["accessors"][accessor_id]
        if "sparse" in a or "bufferView" not in a:
            raise ValueError("Sparse or implicit accessor not supported")
        view = self.doc["bufferViews"][a["bufferView"]]
        if view["buffer"] != 0:
            raise ValueError("Non-embedded buffer")
        fmt, size, lo, hi = COMPONENT[a["componentType"]]
        dims = NCOMP[a["type"]]
        element_size = size * dims
        stride = view.get("byteStride", element_size)
        rel = a.get("byteOffset", 0)
        count = a["count"]
        start = view.get("byteOffset", 0) + rel
        if stride < element_size or rel < 0 or count < 1 or rel + (count - 1) * stride + element_size > view["byteLength"]:
            raise ValueError("Accessor exceeds view")
        end = start + (count - 1) * stride + element_size
        if start < 0 or end > len(self.bin):
            raise ValueError("Accessor exceeds binary")
        vals = []
        for i in range(count):
            row = struct.unpack_from("<" + fmt * dims, self.bin, start + stride * i)
            if normalized and a.get("normalized") and hi is not None:
                row = tuple(max(-1.0, x / hi) if lo < 0 else x / hi for x in row)
            vals.append(row[0] if dims == 1 else row)
        return vals

    def add_accessor(self, values: list, component: int, kind: str, *, target=None, bounds=False) -> int:
        if not values:
            raise ValueError("Empty appended accessor")
        fmt, size, _, _ = COMPONENT[component]
        dims = NCOMP[kind]
        aligned = (-len(self.bin)) % 4
        self.bin.extend(b"\0" * aligned)
        offset = len(self.bin)
        pack = struct.Struct("<" + fmt * dims).pack
        for row in values:
            self.bin.extend(pack(row) if dims == 1 else pack(*row))
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(self.bin) - offset}
        if target:
            view["target"] = target
        view_id = len(self.doc.setdefault("bufferViews", []))
        self.doc["bufferViews"].append(view)
        a = {"bufferView": view_id, "componentType": component, "count": len(values), "type": kind}
        if bounds:
            cols = [[x] for x in values] if dims == 1 else values
            a["min"] = [min(v[i] for v in cols) for i in range(dims)]
            a["max"] = [max(v[i] for v in cols) for i in range(dims)]
        access_id = len(self.doc.setdefault("accessors", []))
        self.doc["accessors"].append(a)
        return access_id

    def save(self, path: Path):
        if path.resolve() == self.path.resolve():
            raise ValueError("Refusing to overwrite source")
        self.doc["buffers"][0]["byteLength"] = len(self.bin)
        js = json.dumps(self.doc, separators=(",", ":"), ensure_ascii=False, allow_nan=False).encode("utf-8")
        js += b" " * ((-len(js)) % 4)
        buf = bytes(self.bin) + b"\0" * ((-len(self.bin)) % 4)
        out = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(buf))
        out += struct.pack("<I4s", len(js), b"JSON") + js
        out += struct.pack("<I4s", len(buf), b"BIN\0") + buf
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".glb.tmp")
        tmp.write_bytes(out)
        tmp.replace(path)

    def node_id(self, name: str):
        parts = [i for i, n in enumerate(self.doc.get("nodes", [])) if n.get("name") == name]
        if len(parts) > 1:
            raise ValueError(f"Duplicate node name: {name}")
        return parts[0] if parts else None

    def mesh_node_id(self, name: str):
        """Support exporters that place the role on a mesh instead of the node."""
        idx = self.node_id(name)
        if idx is not None and "mesh" in self.doc["nodes"][idx]:
            return idx
        parts = []
        for i, node in enumerate(self.doc.get("nodes", [])):
            if "mesh" in node and self.doc["meshes"][node["mesh"]].get("name") == name:
                parts.append(i)
        if len(parts) > 1:
            raise ValueError(f"Duplicate mesh role: {name}")
        return parts[0] if parts else None

    def mesh_primitives(self, node_id: int):
        return self.doc["meshes"][self.doc["nodes"][node_id]["mesh"]]["primitives"]

    def primitive_indices(self, primitive):
        if primitive.get("mode", 4) != 4:
            raise ValueError("Only TRIANGLES accepted")
        if "indices" in primitive:
            idx = self.values(primitive["indices"], normalized=False)
        else:
            idx = list(range(self.doc["accessors"][primitive["attributes"]["POSITION"]]["count"]))
        if len(idx) % 3:
            raise ValueError("Invalid triangle index count")
        return idx

    def bounds(self, node_id: int):
        points = [pt for p in self.mesh_primitives(node_id) for pt in self.values(p["attributes"]["POSITION"])]
        if not points:
            raise ValueError("No positions")
        return [[min(pt[a] for pt in points) for a in range(3)], [max(pt[a] for pt in points) for a in range(3)]]

    def triangles(self, node_id: int):
        return sum(len(self.primitive_indices(p)) // 3 for p in self.mesh_primitives(node_id))

    def quality(self, node_id: int):
        triangles = 0
        degenerate = 0
        bad_skin = 0
        bad_uv = 0
        vertex_count = 0
        skin_id = self.doc["nodes"][node_id].get("skin")
        joint_count = len(self.doc["skins"][skin_id]["joints"]) if skin_id is not None else 0
        for primitive in self.mesh_primitives(node_id):
            attr = primitive["attributes"]
            pos = self.values(attr["POSITION"])
            if any(not math.isfinite(x) for pt in pos for x in pt):
                raise ValueError("Nonfinite position")
            indices = self.primitive_indices(primitive)
            vertex_count += len(pos)
            for i in range(0, len(indices), 3):
                a, b, c = (pos[indices[k]] for k in range(i, i+3))
                ab = tuple(b[j]-a[j] for j in range(3))
                ac = tuple(c[j]-a[j] for j in range(3))
                cross = (ab[1]*ac[2]-ab[2]*ac[1], ab[2]*ac[0]-ab[0]*ac[2], ab[0]*ac[1]-ab[1]*ac[0])
                if len(set(indices[i:i+3])) != 3 or sum(x*x for x in cross) <= 1e-18:
                    degenerate += 1
                triangles += 1
            for key, accessor in attr.items():
                if key.startswith("TEXCOORD_"):
                    uv = self.values(accessor)
                    if len(uv) != len(pos) or any(not math.isfinite(v) for pair in uv for v in pair):
                        bad_uv += 1
            if skin_id is not None:
                if "JOINTS_0" not in attr or "WEIGHTS_0" not in attr:
                    bad_skin += len(pos)
                    continue
                joints, weights = self.values(attr["JOINTS_0"], False), self.values(attr["WEIGHTS_0"])
                if len(pos) != len(joints) or len(pos) != len(weights):
                    raise ValueError("Skin accessor count mismatch")
                for j, w in zip(joints, weights):
                    if any(x < 0 or x >= joint_count for x in j) or any(x < 0 or not math.isfinite(x) for x in w) or abs(sum(w)-1.0) > 0.005:
                        bad_skin += 1
        return {"triangles": triangles, "vertices": vertex_count, "degenerate": degenerate, "bad_skin_vertices": bad_skin, "bad_uv_accessors": bad_uv}

    def append_lod_node(self, original: int, name: str, primitives: list):
        if self.node_id(name) is not None:
            raise ValueError("LOD already exists")
        src = self.doc["nodes"][original]
        if src.get("children") or any("targets" in p for p in self.mesh_primitives(original)):
            raise ValueError("Complex mesh hierarchy/morph targets not automatically reduced")
        mesh_id = len(self.doc["meshes"])
        self.doc["meshes"].append({"name": name, "primitives": primitives})
        node = copy.deepcopy(src)
        node.update({"name": name, "mesh": mesh_id})
        node_id = len(self.doc["nodes"])
        self.doc["nodes"].append(node)
        parents = [n for n in self.doc["nodes"][:node_id] if original in n.get("children", [])]
        if len(parents) > 1:
            raise ValueError("Ambiguous node parents")
        parent_count = 0
        for parent in parents:
            parent["children"].append(node_id)
            parent_count += 1
        for scene in self.doc.get("scenes", []):
            if original in scene.get("nodes", []):
                scene["nodes"].append(node_id)
                parent_count += 1
        if not parent_count:
            raise ValueError("Unreachable source node")
        # Bone tracks already target the unchanged original skin's joints.
        # Copy direct source node channels (if any) to the new geometry.
        for clip in self.doc.get("animations", []):
            for channel in list(clip.get("channels", [])):
                if channel["target"].get("node") == original:
                    c = copy.deepcopy(channel)
                    c["target"]["node"] = node_id
                    clip["channels"].append(c)
        return node_id

    def shift_node_mesh(self, node_id: int, offset: list[float]):
        """Modify only selected position buffers when their ownership is exclusive.

        If the GLB shares a mesh/accessor/view, append a private copy instead.
        All writes are on the derivative bytearray, never the source file.
        """
        node = self.doc["nodes"][node_id]
        if "skin" in node:
            raise ValueError("Building cannot have a skin")
        mesh_idx = node["mesh"]
        shared_mesh = sum(n.get("mesh") == mesh_idx for n in self.doc["nodes"]) > 1
        mesh = copy.deepcopy(self.doc["meshes"][mesh_idx]) if shared_mesh else self.doc["meshes"][mesh_idx]
        access_refs = Counter()
        for m in self.doc["meshes"]:
            for p in m["primitives"]:
                access_refs.update(p["attributes"].values())
                if "indices" in p:
                    access_refs[p["indices"]] += 1
                for morph in p.get("targets", []):
                    access_refs.update(morph.values())
        for anim in self.doc.get("animations", []):
            for sampler in anim.get("samplers", []):
                access_refs[sampler["input"]] += 1
                access_refs[sampler["output"]] += 1
        for skin in self.doc.get("skins", []):
            if "inverseBindMatrices" in skin:
                access_refs[skin["inverseBindMatrices"]] += 1
        view_refs = Counter(a.get("bufferView") for a in self.doc["accessors"])
        view_refs.update(i.get("bufferView") for i in self.doc.get("images", []))
        for p in mesh["primitives"]:
            if "targets" in p:
                raise ValueError("Building morph targets not supported")
            attr = p["attributes"]
            aid = attr["POSITION"]
            src = self.values(aid)
            acc = self.doc["accessors"][aid]
            view_id = acc["bufferView"]
            view = self.doc["bufferViews"][view_id]
            moved = [tuple(struct.unpack("<f", struct.pack("<f", x+offset[i]))[0] for i,x in enumerate(pt)) for pt in src]
            if not shared_mesh and access_refs[aid] == 1 and view_refs[view_id] == 1 and acc["componentType"] == 5126 and acc["type"] == "VEC3":
                start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
                stride = view.get("byteStride", 12)
                for i, pos in enumerate(moved):
                    struct.pack_into("<fff", self.bin, start+i*stride, *pos)
                acc["min"] = [min(v[i] for v in moved) for i in range(3)]
                acc["max"] = [max(v[i] for v in moved) for i in range(3)]
            else:
                attr["POSITION"] = self.add_accessor(moved, 5126, "VEC3", target=34962, bounds=True)
        # A private clone is needed only when another node shares this mesh.
        if shared_mesh:
            self.doc["meshes"].append(mesh)
            node["mesh"] = len(self.doc["meshes"]) - 1
