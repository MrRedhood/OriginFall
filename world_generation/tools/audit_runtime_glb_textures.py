#!/usr/bin/env python3
"""Bounded, header-only inventory of embedded glTF 2 images in runtime GLBs.

This never decompresses images or edits asset sources. KTX2/DDS metadata is
reported conservatively; only known opaque base-color PNGs are candidates for
a lossy albedo derivative. A split package is one logical GLB, not multiple
models. Unsupported or malformed image bytes are explicit audit failures.
"""
from __future__ import annotations

import argparse
import base64
from collections import Counter, defaultdict
from dataclasses import dataclass
import hashlib
import io
import json
from pathlib import Path
import re
import struct
import tempfile
from typing import BinaryIO

MAX_GLB_BYTES = 512 * 1024**2
MAX_JSON_BYTES = 32 * 1024**2
MAX_IMAGE_BYTES = 32 * 1024**2
MAX_IMAGES = 4096
MAX_PARTS = 256
MAX_DIMENSION = 65536
MAX_PNG_CHUNKS = 8192
MAX_JPEG_MARKERS = 8192
JSON_CHUNK = 0x4E4F534A
BIN_CHUNK = 0x004E4942
SHA_RE = re.compile(r"[a-f0-9]{64}")


class AuditError(ValueError):
    pass


def need(condition, message):
    if not condition:
        raise AuditError(message)


def integer(value, label):
    need(type(value) is int and value >= 0, f"invalid nonnegative integer: {label}")
    return value


def bounded_index(value, length, label):
    idx = integer(value, label)
    need(idx < length, f"index out of range: {label}")
    return idx


def read_exact(stream: BinaryIO, size: int) -> bytes:
    data = stream.read(size)
    need(len(data) == size, "truncated binary content")
    return data


def sha256(path: Path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


@dataclass
class Glb:
    doc: dict
    total_bytes: int
    bin_offset: int | None
    bin_bytes: int
    extra_chunks: list


def read_glb(stream: BinaryIO) -> Glb:
    stream.seek(0, io.SEEK_END)
    length = stream.tell()
    stream.seek(0)
    need(20 <= length <= MAX_GLB_BYTES, "GLB size outside bounded range")
    magic, version, declared = struct.unpack("<4sII", read_exact(stream, 12))
    need(magic == b"glTF" and version == 2 and declared == length, "invalid glTF magic/version/length")
    chunk_length, chunk_type = struct.unpack("<II", read_exact(stream, 8))
    need(chunk_type == JSON_CHUNK and 0 < chunk_length <= MAX_JSON_BYTES and chunk_length % 4 == 0,
         "invalid first GLB JSON chunk")
    need(20 + chunk_length <= length, "JSON chunk extends past GLB")
    try:
        doc = json.loads(read_exact(stream, chunk_length).decode("utf-8").rstrip(" \t\r\n\0"))
    except (ValueError, UnicodeError, RecursionError) as exc:
        raise AuditError(f"malformed glTF JSON: {exc}") from exc
    need(isinstance(doc, dict), "GLB JSON root not an object")
    need(str(doc.get("asset", {}).get("version")) == "2.0", "glTF asset version not 2.0")
    pos = stream.tell()
    bin_offset = None
    bin_bytes = 0
    extras = []
    while pos < length:
        need(length - pos >= 8, "truncated GLB chunk header")
        chunk_length, chunk_type = struct.unpack("<II", read_exact(stream, 8))
        start = stream.tell()
        need(chunk_length % 4 == 0 and start + chunk_length <= length, "GLB chunk bounds/alignment invalid")
        if chunk_type == BIN_CHUNK:
            need(bin_offset is None, "duplicate GLB BIN chunk")
            bin_offset = start
            bin_bytes = chunk_length
        else:
            need(chunk_type != JSON_CHUNK, "duplicate GLB JSON chunk")
            extras.append([chunk_type, start, chunk_length])
        stream.seek(start + chunk_length)
        pos = stream.tell()
    buffers = doc.get("buffers", [])
    need(isinstance(buffers, list), "malformed buffers list")
    if bin_offset is not None:
        need(bool(buffers) and isinstance(buffers[0], dict) and "uri" not in buffers[0], "GLB BIN buffer invalid")
        count = integer(buffers[0].get("byteLength"), "buffers[0].byteLength")
        need(count <= bin_bytes <= count + 3, "BIN size differs from declared buffer")
    elif buffers and isinstance(buffers[0], dict) and "uri" not in buffers[0]:
        need(buffers[0].get("byteLength") == 0, "missing BIN chunk")
    return Glb(doc, length, bin_offset, bin_bytes, extras)


def image_data(stream: BinaryIO, glb: Glb, image: dict) -> tuple[bytes, str]:
    need(isinstance(image, dict), "malformed image")
    if "bufferView" in image:
        need("uri" not in image and glb.bin_offset is not None, "image has conflicting or missing BIN source")
        views = glb.doc.get("bufferViews", [])
        idx = bounded_index(image["bufferView"], len(views), "image.bufferView")
        view = views[idx]
        need(isinstance(view, dict) and view.get("buffer") == 0, "image refers to an external buffer")
        offset = integer(view.get("byteOffset", 0), "image bufferView offset")
        count = integer(view.get("byteLength"), "image bufferView length")
        declared = integer(glb.doc["buffers"][0].get("byteLength"), "BIN length")
        need(0 < count <= MAX_IMAGE_BYTES and offset + count <= declared, "image extent outside bounded BIN")
        stream.seek(glb.bin_offset + offset)
        return read_exact(stream, count), "bufferView"
    uri = image.get("uri")
    need(isinstance(uri, str) and uri.startswith("data:"), "external image URI is not an embedded runtime image")
    header, sep, payload = uri.partition(",")
    need(sep and header.endswith(";base64") and len(payload) <= ((MAX_IMAGE_BYTES + 2) // 3) * 4,
         "unsupported/oversized image data URI")
    try:
        data = base64.b64decode(payload, validate=True)
    except (ValueError, UnicodeError) as exc:
        raise AuditError("invalid image base64") from exc
    need(0 < len(data) <= MAX_IMAGE_BYTES, "empty or oversized image data URI")
    return data, "data_uri"


def png_info(data: bytes):
    need(len(data) >= 33 and data[12:16] == b"IHDR" and struct.unpack_from(">I", data, 8)[0] == 13,
         "invalid PNG IHDR")
    w, h, depth, color, comp, fil, interlace = struct.unpack_from(">IIBBBBB", data, 16)
    valid_depth = {0: (1, 2, 4, 8, 16), 2: (8, 16), 3: (1, 2, 4, 8), 4: (8, 16), 6: (8, 16)}
    need(color in valid_depth and depth in valid_depth[color] and comp == 0 and fil == 0 and interlace in (0, 1),
         "invalid PNG color/depth/compression")
    alpha = color in (4, 6)
    # Palette/truecolor/grayscale transparency can be encoded as tRNS.
    # Walk headers, never decompress zlib data, and bound the loop.
    pos = 8
    seen_idat = False
    ended = False
    chunks = 0
    while pos + 12 <= len(data):
        length = struct.unpack_from(">I", data, pos)[0]
        kind = data[pos+4:pos+8]
        next_pos = pos + 12 + length
        need(next_pos <= len(data), "PNG chunk extends outside source")
        chunks += 1
        need(chunks <= MAX_PNG_CHUNKS, "PNG chunk count exceeds cap")
        if kind == b"tRNS":
            need(not seen_idat, "PNG tRNS after IDAT")
            alpha = True
        if kind == b"IDAT":
            seen_idat = True
        if kind == b"IEND":
            need(length == 0, "PNG IEND length not zero")
            ended = True
            break
        pos = next_pos
    need(seen_idat and ended, "PNG missing IDAT/IEND")
    return w, h, alpha, "image/png"


def jpeg_info(data: bytes):
    pos = 2
    sof = {0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7, 0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf}
    markers = 0
    while pos < len(data):
        need(data[pos] == 0xff, "JPEG invalid marker before frame")
        while pos < len(data) and data[pos] == 0xff:
            pos += 1
        need(pos < len(data), "JPEG truncated marker")
        marker = data[pos]
        pos += 1
        markers += 1
        need(markers <= MAX_JPEG_MARKERS, "JPEG marker count exceeds cap")
        if marker in (0xd8, 0xd9, 0x01) or 0xd0 <= marker <= 0xd7:
            continue
        need(pos + 2 <= len(data), "JPEG truncated segment")
        size = struct.unpack_from(">H", data, pos)[0]
        need(2 <= size and pos + size <= len(data), "JPEG segment outside source")
        if marker in sof:
            need(size >= 8, "JPEG short SOF")
            h, w = struct.unpack_from(">HH", data, pos + 3)
            return w, h, False, "image/jpeg"
        if marker == 0xda:
            break
        pos += size
    raise AuditError("JPEG missing supported SOF")


def webp_info(data: bytes):
    need(len(data) >= 20 and struct.unpack_from("<I", data,4)[0] + 8 <= len(data), "invalid WebP RIFF extent")
    pos = 12
    alpha = False
    dims = None
    while pos + 8 <= len(data):
        kind, size = struct.unpack_from("<4sI", data, pos)
        start = pos + 8
        next_pos = start + size + (size & 1)
        need(next_pos <= len(data), "WebP chunk outside source")
        if kind == b"VP8X":
            need(size >= 10, "short VP8X header")
            alpha |= bool(data[start] & 0x10)
            dims = (1 + int.from_bytes(data[start+4:start+7],"little"),
                    1 + int.from_bytes(data[start+7:start+10],"little"))
            need(not (data[start] & 0x02), "animated WebP textures unsupported")
        elif kind == b"ALPH":
            alpha = True
        elif kind == b"VP8L":
            need(size >= 5 and data[start] == 0x2f, "invalid VP8L header")
            bits = int.from_bytes(data[start+1:start+5], "little")
            alpha |= bool(bits & (1 << 28))
            dims = dims or ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1)
        elif kind == b"VP8 ":
            need(size >= 10 and data[start+3:start+6] == b"\x9d\x01\x2a", "invalid VP8 frame")
            dims = dims or (int.from_bytes(data[start+6:start+8],"little") & 0x3fff,
                            int.from_bytes(data[start+8:start+10],"little") & 0x3fff)
        pos = next_pos
    need(dims is not None, "WebP missing image frame")
    return *dims, alpha, "image/webp"


def image_info(data: bytes) -> tuple[int, int, bool | None, str]:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        result = png_info(data)
    elif data.startswith(b"\xff\xd8"):
        result = jpeg_info(data)
    elif data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        result = webp_info(data)
    elif data.startswith(b"\xabKTX 20\xbb\r\n\x1a\n"):
        need(len(data) >= 80, "short KTX2 header")
        w, h = struct.unpack_from("<II", data, 20)
        result = (w, h, None, "image/ktx2")
    elif data.startswith(b"DDS "):
        need(len(data) >= 128 and struct.unpack_from("<I",data,4)[0] == 124, "short/invalid DDS header")
        h, w = struct.unpack_from("<II", data, 12)
        result = (w, h, None, "image/vnd-ms.dds")
    else:
        raise AuditError("unsupported embedded image container")
    need(0 < result[0] <= MAX_DIMENSION and 0 < result[1] <= MAX_DIMENSION, "invalid/absurd image dimensions")
    return result


def source_uses(doc: dict) -> dict[int, list]:
    """Map image sources to material use, including conservative extension roles."""
    images = doc.get("images", [])
    textures = doc.get("textures", [])
    need(isinstance(images, list) and len(images) <= MAX_IMAGES and isinstance(textures, list), "invalid image/texture tables")
    usage = defaultdict(list)
    texture_images = {}
    for tid, tex in enumerate(textures):
        need(isinstance(tex, dict), "invalid texture row")
        candidates = []
        if "source" in tex:
            candidates.append(bounded_index(tex["source"], len(images), "texture.source"))
        for v in tex.get("extensions", {}).values():
            if isinstance(v, dict) and "source" in v:
                candidates.append(bounded_index(v["source"], len(images), "texture extension.source"))
        texture_images[tid] = sorted(set(candidates))

    def walk(value, path, mat_index, alpha_mode, alpha_cutoff):
        if isinstance(value, dict):
            for key, obj in value.items():
                next_path = path + (key,)
                if key.endswith("Texture") and isinstance(obj, dict) and "index" in obj:
                    idx = bounded_index(obj["index"], len(textures), "material texture index")
                    role = key
                    if next_path == ("pbrMetallicRoughness", "baseColorTexture"):
                        role = "baseColor"
                    for source in texture_images[idx]:
                        usage[source].append({"material": mat_index, "role": role, "alpha_mode": alpha_mode,
                                              "texture": idx, "path": ".".join(next_path), "alpha_cutoff":alpha_cutoff if alpha_mode=="MASK" else None})
                walk(obj, next_path, mat_index, alpha_mode, alpha_cutoff)
        elif isinstance(value, list):
            for i, obj in enumerate(value):
                walk(obj, path + (str(i),), mat_index, alpha_mode, alpha_cutoff)

    for mid, material in enumerate(doc.get("materials", [])):
        need(isinstance(material, dict), "invalid material row")
        alpha_mode = material.get("alphaMode", "OPAQUE")
        need(alpha_mode in ("OPAQUE", "MASK", "BLEND"), "invalid material alphaMode")
        alpha_cutoff=material.get("alphaCutoff",0.5)
        need(type(alpha_cutoff) in (int,float) and 0<=alpha_cutoff<=1,"invalid material alphaCutoff")
        walk(material, (), mid, alpha_mode, alpha_cutoff)
    return dict(usage)


def texture_cap(relative_path: str, image_name: str) -> tuple[int, str]:
    # explicit policy: atlas and building textures can use 1024 except known
    # icon/prop groups, 512 for general model packs. Do not infer a 1024
    # allowance from observed oversize. Atlas declaration is a naming hint;
    # callers may supply reviewed per-image policy in V1 manifest.
    path = relative_path.lower()
    name = image_name.lower()
    if any(x in path.split("/") for x in ["icons", "map_icons", "props", "early_stock", "food_stocks", "food", "households", "wearables"]):
        return 256, "icon_or_prop_pack"
    if "/buildings/" in path or "atlas" in name:
        return 1024, "building_or_atlas"
    return 512, "standard_model"


def inspect_glb(stream: BinaryIO, relative_path: str) -> tuple[Glb, dict]:
    glb = read_glb(stream)
    usage = source_uses(glb.doc)
    rows = []
    for idx, image in enumerate(glb.doc.get("images", [])):
        raw, source_kind = image_data(stream, glb, image)
        w, h, alpha, mime = image_info(raw)
        declared = image.get("mimeType")
        need(declared is None or declared in (mime, "image/jpg" if mime == "image/jpeg" else mime),
             f"image {idx} MIME differs from binary header")
        name = str(image.get("name", f"image_{idx}"))
        cap, cap_class = texture_cap(relative_path, name)
        uses = usage.get(idx, [])
        pure_basecolor = bool(uses) and all(x["role"] == "baseColor" and x["alpha_mode"] == "OPAQUE" for x in uses)
        rows.append({"index": idx, "name": name, "source_kind": source_kind,
                     "buffer_view": image.get("bufferView"), "bytes": len(raw),
                     "sha256": hashlib.sha256(raw).hexdigest(), "width": w, "height": h,
                     "mime": mime, "alpha_channel_or_transparency": alpha, "uses": uses,
                     "opaque_albedo_png": mime == "image/png" and alpha is False and pure_basecolor,
                     "opaque_albedo_png_alpha_unverified": mime == "image/png" and alpha is True and pure_basecolor,
                     "dimension_cap": cap, "cap_class": cap_class,
                     "above_1024": max(w, h) > 1024, "above_class_cap": max(w,h) > cap})
    return glb, {"path": relative_path, "glb_bytes": glb.total_bytes, "image_count": len(rows),
                 "embedded_image_bytes": sum(x["bytes"] for x in rows), "images": rows,
                 "extra_chunks": len(glb.extra_chunks)}


def reconstruct_split(manifest_path: Path, destination: BinaryIO) -> tuple[str, int]:
    need(manifest_path.name.endswith(".glb.parts.json"), "not a GLB split manifest")
    need(not manifest_path.is_symlink() and manifest_path.stat().st_size <= (1 << 20), "unsafe split manifest")
    doc = json.loads(manifest_path.read_text(encoding="utf-8"))
    expected_name = manifest_path.name.removesuffix(".parts.json")
    need(doc.get("reconstruct_to") == expected_name, "split reconstruct target mismatch")
    size = integer(doc.get("size"), "split declared size")
    need(size <= MAX_GLB_BYTES and SHA_RE.fullmatch(str(doc.get("sha256",""))), "invalid split size/hash")
    parts = doc.get("parts")
    need(isinstance(parts, list) and 0 < len(parts) <= MAX_PARTS, "invalid split part list")
    total = 0
    digest = hashlib.sha256()
    seen = set()
    for part_index,part in enumerate(parts,1):
        name = part["path"]
        need(isinstance(name,str) and name not in seen and re.fullmatch(re.escape(expected_name)+r"\.part[0-9]+",name),
             "invalid/duplicate split part path")
        need(int(name.rsplit(".part",1)[1]) == part_index, "non-consecutive split part order")
        seen.add(name)
        path = manifest_path.parent / name
        count = integer(part.get("size"),"part size")
        need(path.is_file() and not path.is_symlink() and path.stat().st_size == count
             and total + count <= size and SHA_RE.fullmatch(str(part.get("sha256",""))), "missing/invalid split part")
        d = hashlib.sha256()
        with path.open("rb") as src:
            for block in iter(lambda:src.read(1<<20), b""):
                d.update(block)
                digest.update(block)
                destination.write(block)
        need(d.hexdigest() == part["sha256"], "split part hash mismatch")
        total += count
    need(total == size and digest.hexdigest() == doc["sha256"], "split reconstructed length/hash mismatch")
    destination.seek(0)
    return expected_name, total


def audit(root: Path, relative_prefix: str = "assets/runtime"):
    direct = sorted(root.rglob("*.glb"))
    splits = sorted(root.rglob("*.glb.parts.json"))
    rows = []
    failures = []
    split_paths = []
    def rel(path):
        return f"{relative_prefix}/{path.relative_to(root).as_posix()}".strip("/")
    for path in direct:
        try:
            need(not path.is_symlink() and path.is_file(), "not a regular GLB file")
            with path.open("rb") as f:
                _, row = inspect_glb(f, rel(path))
            rows.append(row)
        except (OSError, ValueError, TypeError, KeyError, RecursionError, struct.error) as e:
            failures.append({"path": rel(path), "error": str(e)})
    for manifest in splits:
        try:
            with tempfile.TemporaryFile("w+b") as f:
                name, _ = reconstruct_split(manifest, f)
                path = manifest.parent / name
                need(not path.exists(), "split package duplicates a direct GLB")
                _, row = inspect_glb(f, rel(path))
            row["split_manifest"] = rel(manifest)
            split_paths.append(rel(path))
            rows.append(row)
        except (OSError, ValueError, TypeError, KeyError, RecursionError, struct.error) as e:
            failures.append({"path": rel(manifest), "error": str(e)})
    all_images = [i for row in rows for i in row["images"]]
    return {"schema": 1, "direct_glb_count": len(direct), "split_manifest_count": len(splits),
            "logical_glb_count": len(rows), "failure_count": len(failures),
            "raw_glb_bytes": sum(r["glb_bytes"] for r in rows),
            "embedded_image_count": len(all_images), "embedded_image_bytes": sum(i["bytes"] for i in all_images),
            "texture_mimes": dict(Counter(i["mime"] for i in all_images)),
            "textures_above_1024": sum(i["above_1024"] for i in all_images),
            "textures_above_class_cap": sum(i["above_class_cap"] for i in all_images),
            "opaque_albedo_pngs": sum(i["opaque_albedo_png"] for i in all_images),
            "opaque_albedo_pngs_with_unverified_alpha": sum(i["opaque_albedo_png_alpha_unverified"] for i in all_images),
            "split_glbs": split_paths, "failures": failures, "packs": rows,
            "scope": "Embedded image header/container and material reference audit only, no image decompression. PNG is lossless compressed; opaque PNG conversion candidates need a separate derivative. Alpha-channel/tRNS potential is not pixel-level transparency. No claim of actual VRAM residency."}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root", type=Path, required=True, help="Runtime GLB directory, including split files")
    p.add_argument("--prefix", default="assets/runtime", help="Manifest path prefix for texture budget classification")
    p.add_argument("--report", type=Path, required=True)
    args = p.parse_args()
    need(args.root.is_dir(), "runtime GLB root missing")
    result = audit(args.root.resolve(), args.prefix.strip("/"))
    args.report.parent.mkdir(parents=True,exist_ok=True)
    args.report.write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    print("GLB_TEXTURE_AUDIT", json.dumps({k:v for k,v in result.items() if k not in ("packs","failures","scope")}, sort_keys=True))
    if result["failure_count"]:
        for row in result["failures"][:20]:
            print("AUDIT_FAILURE",row)
    return 1 if result["failure_count"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
