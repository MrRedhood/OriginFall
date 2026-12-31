#!/usr/bin/env python3
"""Read-only follow-up to AG-A03 keyword triage; never promotes runtime plans."""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys
from ag_a03_reference_triage import build_triage_and_batch1, sha256_file

MANIFEST = "world_generation/tests/fixtures/city_playability_manifest.json"
PROFILE_DIR = "world_generation/game/data/asset_profiles"
ID = re.compile(r"^[A-Z]+-[0-9]+$")
SHA = re.compile(r"^[a-f0-9]{64}$")
DISPOSITIONS = {"accepted_playable", "reviewed_reference_blocked"}

def require(condition, message):
    if not condition:
        raise ValueError(message)

def read_json(path):
    def unique(pairs):
        out = {}
        for k, v in pairs:
            require(k not in out, f"Duplicate JSON key {k}")
            out[k] = v
        return out
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique)

def exactly(obj, fields, context):
    require(isinstance(obj, dict) and set(obj) == set(fields), f"Invalid {context} fields")

def digest_profile(record):
    return hashlib.sha256(json.dumps(record, sort_keys=True, ensure_ascii=False,
                                      separators=(",", ":"), allow_nan=False).encode()).hexdigest()

def pinned_file(root, path, sha):
    require(isinstance(path,str) and isinstance(sha,str) and SHA.fullmatch(sha), "Invalid evidence path or SHA")
    rel = Path(path)
    require(not rel.is_absolute() and ".." not in rel.parts, f"Unsafe reviewed evidence path {path}")
    source = (root / rel).resolve()
    require(source.is_relative_to(root.resolve()) and source.is_file(), f"Missing reviewed evidence {path}")
    require(sha256_file(source)==sha, f"Stale reviewed evidence SHA: {path}; explicit re-review required")
    return source

def id_set(items, context):
    require(isinstance(items,list) and all(isinstance(x,str) and ID.fullmatch(x) for x in items), f"Invalid IDs in {context}")
    out = set(items)
    require(len(out)==len(items), f"Duplicate plan IDs in {context}")
    return out

def load_profiles(profiles_dir):
    """Same profile identity as legacy triage, but reject ambiguous records."""
    profiles={}
    for shard in sorted(profiles_dir.glob("*.json")):
        if shard.name in {"index.json","search_index.json"}:continue
        records=read_json(shard).get("records",{})
        require(isinstance(records,dict),f"Invalid profile shard {shard.name}")
        for pid,row in records.items():
            require(pid not in profiles,f"Duplicate profile ID {pid}")
            if isinstance(row,dict):profiles[pid]={**row,"_shard":shard.name}
    return profiles

def load_reviewed(root, ledger_file):
    ledger=read_json(ledger_file)
    exactly(ledger,{"schema","kind","batches"},"ledger")
    require(type(ledger["schema"]) is int and ledger["schema"]==1 and ledger["kind"]=="ag_a03_exact_plan_review_ledger","Unsupported review ledger schema/kind")
    require(isinstance(ledger["batches"],list),"Invalid review batches")
    manifest=read_json(root/MANIFEST)
    domains=manifest["domains"]["buildings"]
    playable=id_set(domains["playable_ids"],"playable manifest")
    refs=id_set(domains["reference_only_ids"],"reference manifest")
    require(not playable & refs,"Conflicting compiler domain statuses")
    profiles=load_profiles(root/PROFILE_DIR)
    reviewed={};batch_ids=set()
    for batch in ledger["batches"]:
        base_fields={"batch_id","proposal_path","proposal_sha256","evidence_path","evidence_sha256","reviews"}
        require(isinstance(batch,dict),"Invalid batch")
        exactly(batch,base_fields|({"additional_evidence"} if "additional_evidence" in batch else set()),"batch")
        bid=batch["batch_id"]
        require(isinstance(bid,str) and bid and bid not in batch_ids,f"Invalid or duplicate batch {bid}")
        batch_ids.add(bid)
        proposal=read_json(pinned_file(root,batch["proposal_path"],batch["proposal_sha256"]))
        pinned_file(root,batch["evidence_path"],batch["evidence_sha256"])
        extra=batch.get("additional_evidence",[])
        require(isinstance(extra,list),f"Invalid additional evidence {bid}")
        for item in extra:
            exactly(item,{"path","sha256"},"additional evidence")
            pinned_file(root,item["path"],item["sha256"])
        proposed=id_set([r["id"] for r in (proposal if isinstance(proposal,list) else proposal["proposed_plans"])],f"proposal {bid}")
        require(isinstance(batch["reviews"],list),f"Invalid review list {bid}")
        local_ids=set()
        for row in batch["reviews"]:
            exactly(row,{"id","disposition","profile_sha256","reason"},"review row")
            pid=row["id"];d=row["disposition"]
            require(isinstance(pid,str) and ID.fullmatch(pid),f"Invalid review ID {pid}")
            require(pid not in reviewed,f"Duplicate reviewed ID {pid}")
            require(pid in playable or pid in refs,f"Unknown reviewed ID {pid}")
            require(pid in proposed,f"Review ID not in pinned proposal {pid}")
            require(d in DISPOSITIONS,f"Unknown disposition {pid}: {d}")
            require(isinstance(row["reason"],str) and row["reason"].strip(),f"Missing exact review reason {pid}")
            require(pid in profiles and row["profile_sha256"]==digest_profile(profiles[pid]),f"Stale profile claim {pid}; explicit re-review required")
            require((pid in playable)==(d=="accepted_playable"),f"Stale disposition {pid}; compiler disagrees")
            reviewed[pid]={**row,"batch_id":bid,"evidence_path":batch["evidence_path"],
                           "compiler_status":"playable" if pid in playable else "reference_only"}
            local_ids.add(pid)
        require(local_ids==proposed,f"Incomplete reviewed batch {bid}: {sorted(proposed-local_ids)}")
    return reviewed,manifest

def build_queue(root,ledger_path,batch_size=40):
    require(type(batch_size) is int and 0<=batch_size<=10000,"Invalid batch size")
    reviewed,manifest=load_reviewed(root,ledger_path)
    summary,candidates=build_triage_and_batch1(root,batch_size=len(manifest["domains"]["buildings"]["reference_only_ids"]))
    all_hypotheses=candidates["proposed_plans"]
    blocked_reviewed={p for p,r in reviewed.items() if r["disposition"]=="reviewed_reference_blocked"}
    accepted={p for p,r in reviewed.items() if r["disposition"]=="accepted_playable"}
    suppressed=[c for c in all_hypotheses if c["id"] in blocked_reviewed]
    pending=[c for c in all_hypotheses if c["id"] not in reviewed]
    require(not accepted & {c["id"] for c in all_hypotheses},"Accepted playable ID re-entered reference queue")
    require(len(pending)+len(suppressed)==len(all_hypotheses),"Candidate partition mismatch")
    return {
        "schema":1,"kind":"ag_a03_unreviewed_hypotheses","scope":"read_only_hypotheses_not_promotions",
        "source_manifest":summary["source_manifest"],"source_manifest_sha256":summary["source_manifest_sha256"],
        "live_full_report_sha256":summary["live_full_report_sha256"],"review_ledger_sha256":sha256_file(ledger_path),
        "total_reference_only_plans":summary["total_reference_only_plans"],
        "raw_keyword_hypotheses":len(all_hypotheses),"reviewed_accepted_playable":len(accepted),
        "reviewed_reference_blocked":len(blocked_reviewed),"reviewed_blocked_keyword_suppressions":len(suppressed),
        "unreviewed_keyword_hypotheses":len(pending),"batch_size":min(batch_size,len(pending)),
        "reviewed_dispositions":[reviewed[p] for p in sorted(reviewed)],
        "suppressed_reference_hypothesis_ids":[c["id"] for c in suppressed],
        "unreviewed_hypothesis_ids":[c["id"] for c in pending],"proposed_plans":pending[:batch_size],
    }

def main(argv=None):
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo-root",type=Path,default=Path("."))
    p.add_argument("--review-ledger",type=Path,required=True)
    p.add_argument("--batch-size",type=int,default=40)
    p.add_argument("--out",type=Path,help="New external report file; stdout by default")
    args=p.parse_args(argv);root=args.repo_root.resolve()
    ledger=args.review_ledger if args.review_ledger.is_absolute() else root/args.review_ledger
    try:
        out=args.out.resolve() if args.out else None
        if out:
            require(not out.is_relative_to(root),"Report cannot overwrite repository history")
            require(not out.exists(),"Report already exists; choose a new output")
        result=build_queue(root,ledger,args.batch_size)
        payload=json.dumps(result,indent=2,sort_keys=True,ensure_ascii=False)+"\n"
        if out:
            with out.open("x",encoding="utf-8") as f:f.write(payload)
        else:print(payload,end="")
        print(f"AG_A03_REVIEW_QUEUE refs={result['total_reference_only_plans']} hypotheses={result['raw_keyword_hypotheses']} accepted={result['reviewed_accepted_playable']} blocked={result['reviewed_reference_blocked']} suppressed={result['reviewed_blocked_keyword_suppressions']} unreviewed={result['unreviewed_keyword_hypotheses']} batch={result['batch_size']}",file=sys.stderr)
    except (ValueError,KeyError,TypeError,OSError) as exc:
        print(f"AG_A03_REVIEW_QUEUE rejected: {exc}",file=sys.stderr)
        return 2
    return 0

if __name__=="__main__":raise SystemExit(main())
