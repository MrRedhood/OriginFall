# Canonical checked building visual index

Developer-side, offline visual lookup for checked BLD/PBL primary IDs in the completed-asset register. This is **not** a gameplay availability list, a construction recipe registry or a runtime asset preload. Keep the existing `world_generation/game/data/building_asset_manifest.json` authoritative for currently configured gameplay building assets. No OriginAI integration or change to that manifest is made here.

## Use
- Stable ID: existing `BLD-xxxxxx` or `PBL-xxxxxx`; never infer from display name.
- Read the lightweight `index.json`, compute the shard as prefix plus the zero-padded floor of numeric ID / 100, then read only its listed JSON file. Example: `BLD-000185` → `BLD-0001.json`.
- Record `runtime` identifies the actual repository GLB, **not** a Godot resource path. Select only the exact `lod_nodes.R0/R1/R2` node for that building. Do not instantiate all independent sibling nodes in a shared pack at the same origin. Pack metadata identifies the QA manifest, exact node-evidence document and checked status page. Use current game staging, cache limits and LOD policy when later adding a selected visual to Godot.
- `status: unresolved` means no exact source-backed renderer binding is available; never synthesize paths or node names, and never treat this as playable content.
- An absent ID is not a checked primary; an alias, condition state, animation or LOD does not increment primary count.

From the repository root:

```sh
python assets/authoring/building_visual_index.py --lookup BLD-002486
python assets/authoring/building_visual_index.py
python -m unittest discover -s assets/authoring -p test_building_visual_index.py
```

The strict verifier checks checked-register membership and duplicate IDs/JSON keys, safe and exact source paths, manifest IDs and node evidence, actual GLB named mesh nodes, unique ownership of nodes within a pack, and active gameplay parity. For incomplete development fixture copies only, `--allow-unavailable-glb` and `--allow-unavailable-status` explicitly report missing files rather than claiming all binary verification. Use neither switch for a complete repository audit.

## Maintenance
When new BLD/PBL primary art passes existing creation QA, first update the canonical checked register and per-pack status/QA. Then add its exact record to the appropriate shard (and exact pack metadata if newly encountered), update shard count and overall resolved/unresolved counts. Do not edit the active gameplay manifest merely to make this index look complete. Run the strict verifier after every update. If a checked primary's exact visual evidence is unavailable, retain its stable ID/name/status-document as unresolved and explain why; replace this only once exact evidence exists. Selection for future gameplay defines collision, dimensions, construction, transaction and operational behavior separately. OriginAI's state/identity should refer to canonical gameplay building IDs; this developer index is merely a mapping to visual art.

## Snapshot audit
Source commit: `9ca9cdbe8ccd710f461c313deb2c2a27eb42d093`. The civic late-era status document was fetched explicitly at this commit.
- 2,146 unique checked primary visuals: 1,942 BLD and 204 PBL.
- 202 actual pack paths, each with source-backed node evidence, 6,438 R0/R1/R2 bindings; 49 small lazy shards. No unresolved records in this snapshot.
- Original 1,830 BLD primary bindings sourced from 183 fetched repository QA manifests and their explicit linked runtime GLB paths. Legacy, priority and late-era entries use their exact local/published manifest and independently validated geometry named-node evidence, including both new eight-primary civilian late-era packs.
- Local validation of the evidence snapshot checked all 202 QA manifests and all 2,146 checked IDs; all 95 existing active gameplay model IDs matched exact runtime pack and all three LOD names. It directly checked named mesh nodes in 47 present GLBs. The other 155 binary packs were unavailable in the local snapshot; this is not a fresh full 202-pack binary-import test.
- Seven executable validator regression tests pass, including wrong-node evidence, duplicate register/JSON keys, wrong active manifest, unsafe path and unresolved behavior. No physical Android performance claim.
