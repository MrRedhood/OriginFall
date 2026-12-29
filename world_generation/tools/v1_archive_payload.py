#!/usr/bin/env python3
"""Materialize/restore the V1 cold archive without moving or deleting originals.

The active Godot stage is an explicit pack allowlist.  Canonical assets/ remain
outside that stage; this optional utility creates verified cold copies on a
storage location chosen by the asset owner.
"""
from __future__ import annotations
import argparse, hashlib, json, os, re, shutil, tempfile
from pathlib import Path

PART = re.compile(r"^(.*)\.part(?:\d+|s\.json)$")

def safe_relative(value: str) -> Path:
    p=Path(value)
    if p.is_absolute() or not p.parts or ".." in p.parts or "\\" in value or p.as_posix()!=value:
        raise ValueError("Unsafe archive path: "+value)
    return p

def confined(base: Path, rel: str) -> Path:
    p=base/safe_relative(rel)
    # Reject any symlink component; even harmless symlinks are not an exact
    # ordinary blob copy and can change underneath the caller.
    cur=base
    for item in Path(rel).parts:
        cur=cur/item
        if cur.is_symlink():raise ValueError("Archive path contains symlink: "+str(cur))
    if not p.resolve().is_relative_to(base.resolve()):raise ValueError("Archive path escapes root")
    return p

def git_blob_hash(path: Path) -> str:
    if path.is_symlink() or not path.is_file():raise ValueError("Missing ordinary source file: "+str(path))
    size=path.stat().st_size
    h=hashlib.sha1(f"blob {size}\0".encode())
    with path.open("rb") as f:
        for block in iter(lambda:f.read(1024*1024),b""):h.update(block)
    return h.hexdigest()

def load_index(index: Path) -> dict[str,dict]:
    d=json.loads(index.read_text())
    if d.get("schema")!=1 or d.get("kind")!="reversible_archive_inventory":raise ValueError("Invalid V1 archive index")
    out={}
    for row in d["files"]:
        path=row["original_path"]
        if safe_relative(path).parts[0]!="assets" or row["archive_relative_path"]!="payload/"+path or not re.fullmatch("[0-9a-f]{40}",row["git_blob_sha1"]) or path in out:
            raise ValueError("Invalid/duplicate inventory file: "+path)
        if not isinstance(row["selected_pack"],bool) or ("active_export_dependency" in row and not isinstance(row["active_export_dependency"],bool)):raise ValueError("Invalid selection flag")
        out[path]=row
    return out

def selection(index: dict[str,dict], paths: list[str], all_cold: bool) -> list[dict]:
    if all_cold and paths:raise ValueError("Choose --all-cold or explicit --path, not both")
    if all_cold: chosen={p for p,r in index.items() if not r["selected_pack"] and not r.get("active_export_dependency",False)}
    else:
        chosen=set(paths)
        if not chosen:raise ValueError("Explicit --path or --all-cold is required")
    for path in tuple(chosen):
        if path not in index:raise ValueError("Unknown archive source: "+path)
        match=PART.fullmatch(path)
        if match:
            # Saving just one split part is not a restorable model; retain all
            # sibling pieces and their .parts.json metadata in the operation.
            group={p for p in index if PART.fullmatch(p) and PART.fullmatch(p).group(1)==match.group(1)}
            if match.group(1)+".parts.json" not in group or len(group)<2:raise ValueError("Incomplete split group "+path)
            chosen.update(group)
    for path in chosen:
        if index[path]["selected_pack"] or index[path].get("active_export_dependency",False):raise ValueError("Selected active dependency cannot be cold-archived: "+path)
    return [index[path] for path in sorted(chosen)]

def preflight(rows: list[dict], source: Path, dest: Path, operation: str):
    planned=[]
    for row in rows:
        src_rel=row["original_path"] if operation=="copy" else row["archive_relative_path"]
        dst_rel=row["archive_relative_path"] if operation=="copy" else row["original_path"]
        src=confined(source,src_rel);dst=confined(dest,dst_rel)
        if src==dst:raise ValueError("Archive source and destination identical")
        if git_blob_hash(src)!=row["git_blob_sha1"]:raise ValueError("Source differs from exact inventory: "+str(src))
        if dst.exists() and git_blob_hash(dst)!=row["git_blob_sha1"]:raise ValueError("Refusing to overwrite differing file: "+str(dst))
        planned.append((src,dst,row["git_blob_sha1"]))
    return planned

def transfer(planned):
    copied=0;size=0
    for src,dst,blob in planned:
        if dst.exists():continue
        dst.parent.mkdir(parents=True,exist_ok=True)
        fd,tmp=tempfile.mkstemp(prefix=".archive-",dir=dst.parent);os.close(fd)
        try:
            shutil.copyfile(src,tmp)
            if git_blob_hash(Path(tmp))!=blob:raise ValueError("Archive copy digest mismatch")
            # link atomically fails rather than replacing a concurrent target.
            try:os.link(tmp,dst)
            except FileExistsError:
                if git_blob_hash(dst)!=blob:raise ValueError("Concurrent destination mismatch")
            else:copied+=1;size+=src.stat().st_size
        finally:Path(tmp).unlink(missing_ok=True)
    return copied,size

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--index",type=Path,required=True)
    ap.add_argument("--source-root",type=Path,required=True,help="canonical repository root for copy; archive root for restore")
    ap.add_argument("--destination-root",type=Path,required=True,help="archive root for copy; separate recovery workspace for restore")
    ap.add_argument("--path",action="append",default=[],help="original assets/... relative path; groups split parts")
    ap.add_argument("--all-cold",action="store_true")
    ap.add_argument("--operation",choices=("copy","restore"),default="copy")
    ap.add_argument("--execute",action="store_true",help="without this flag verify and print plan, not write")
    args=ap.parse_args()
    src=args.source_root.resolve();dst=args.destination_root.resolve()
    if not src.is_dir() or not dst.is_dir():raise ValueError("Both roots must exist as directories")
    if args.operation=="copy" and ((src/"world_generation").exists() and dst.is_relative_to(src/"world_generation") or any(p.name=="world_generation" for p in (dst,*dst.parents))):
        raise ValueError("Cold archive must be outside the Godot project")
    index=load_index(args.index)
    rows=selection(index,args.path,args.all_cold)
    planned=preflight(rows,src,dst,args.operation)
    copied,bytes_written=transfer(planned) if args.execute else (0,0)
    print(json.dumps({"status":"verified","operation":args.operation,"planned_files":len(planned),"source_bytes":sum(p.stat().st_size for p,_,_ in planned),"copied_files":copied,"bytes_written":bytes_written,"executed":args.execute}))

if __name__=="__main__":main()
