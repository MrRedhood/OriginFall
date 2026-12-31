# OriginFall seamless-map host acceptance — 2027-01-01

## Scope and reproducibility

Tested on Godot 4.8 official, `gl_compatibility`, developer/legacy imported stage, with separate temporary XDG data/config/cache directories. Local code candidate: `d134739fac4d438048def249347a06eb0c12f3c6`, tree `9613fd2bede917fc130d863164581ea449a6b2ab`; the integrating owner identifies the same tree as published `70bf32a`. The reused stage is labeled `1c437def9371851a2f5d57dc90778aed2e0ae541` (legacy). An independent byte comparison of 417 comparable runtime sources found only the expected staged `project.godot` addition of the PreviewRuntimeProbe autoload. All ten virtual-world scripts, all six virtual suites, camera and priority suites, and `planet_preview.gd` matched the current code byte-for-byte. This is host acceptance for the same map engine, not an independent current V1 APK or V1 citizen-LOD test.

On a freshly imported developer stage, run from an isolated temporary XDG directory (use a unique empty directory per run, since actual game-entry tests create and reopen a deterministic test save):

```sh
STAGE=/absolute/path/to/imported/developer-stage
QA_TMP=$(mktemp -d)
export XDG_DATA_HOME="$QA_TMP/data" XDG_CONFIG_HOME="$QA_TMP/config" XDG_CACHE_HOME="$QA_TMP/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
for suite in verify_virtual_world verify_virtual_region_state verify_virtual_region_scale verify_virtual_multimesh_buckets verify_virtual_structure_markers verify_real_camera_gestures verify_virtual_game_entry; do
  godot --headless --path "$STAGE" --script "res://game/tests/$suite.gd"
done
godot --headless --path "$STAGE" --script res://tests/verify_chunk_stream_priority.gd
```

Review exit codes plus `FAIL:`, `SCRIPT ERROR:`, `Parse Error:` and `ERROR:` diagnostics; capture machine-readable suite markers.

## Exact observed results

| Test marker | Passed | Failed |
|---|---:|---:|
| VIRTUAL_WORLD_QA | 46,091 | 0 |
| VIRTUAL_REGION_STATE_QA | 2,774 | 0 |
| VIRTUAL_REGION_SCALE_QA | 49,714 | 0 |
| VIRTUAL_MULTIMESH_QA | 16 | 0 |
| VIRTUAL_STRUCTURE_MARKERS_QA | 34 | 0 |
| REAL_CAMERA_GESTURES | 54 | 0 |
| VIRTUAL_GAME_ENTRY_QA | 196 | 0 |
| CHUNK_STREAM_PRIORITY | 6,061 | 0 |
| **Total** | **104,940** | **0** |

The deterministic world test addressed every one of 22,500 regions, found all 15 biome classes for its seed and 625/625 height differences under a different seed; the compact 256×256 overview used 196,608 image bytes. The 8 km window requested at most 16 coarse sectors. The 12 km setting used 36 coarse 2 km sectors and 18,432 coarse triangles; larger requests including 16 km were clamped to the current hard 12 km maximum. The far opposite-edge sweep evicted all 36 old sectors and published 36 replacements, leaving zero pending; exact final bounds [0, 1,488,000, 12,000, 1,500,000] m and maximum observed host upload 2.558 ms.

The full game-entry suite established the 30-resident settlement, tested actual camera pan/origin shift (five exact overlapping detailed mesh nodes retained), 8 km selection, 16 km request clamping, far-edge map jump and return, save/reopen, no citizen or stock gain/loss when jumping, and a completed regional math/calendar day. At the final sampled host state: 25 detailed 128 m chunks + 36 coarse sectors = 61 loaded holders, 18,432 coarse triangles and 68,678 total resident visible geometry triangles, 181 visible mesh nodes, 132 unique mesh resources, 37 coarse evictions/73 publications, zero pending, coarse upload maximum 12.303 ms, detailed upload maximum 17 ms, and occupied-region math tick 15 microseconds. The chunk priority suite observed three deferrals, maximum waited run one.

At synthetic 22,500-region scale, 225,000 synthetic population, 22,500 resource records and two simulated days, frame work budget 128 gave 705 calls, p95 1.261 ms, p99 2.313 ms and maximum 12.018 ms; serialized save was 6,754,665 bytes. The comparison budget 2,048 gave 45 calls and identical deterministic state hash `6f925609542b533f02181b4016fc54f383e14ffc2059bdce2c4b9d63c8919a22`. Synthetic work is not a claim that this population was rendered or individually simulated.

## Boundaries

The 1,500 × 1,500 km domain is addressable; only a 12 × 12 km **coarse** terrain window plus up to 25 detailed 128 m chunks is materialized around the camera. Outside this window terrain is generated deterministically as needed, while recorded/occupied regions advance through the coarse mathematical owner; untouched regions do not allocate invented population or stock. This is not 12 km of full-detail geometry or proof of seamless GPU frame times. Host geometry counters are not GPU primitive submissions, and host upload/tick durations are not physical Android frame rates, PSS, thermal or VRAM readings. No physical 3 GB Android certification was performed. No reproducible map-streaming defect was found and no runtime/source changes were needed.
