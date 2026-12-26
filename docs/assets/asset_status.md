# OriginFall — Asset production status

**Asset creation only authorized on 26 December 2026. Game implementation remains planning-only.**

**Verified primary exterior models: 10.** 50 runtime named meshes (three finished LODs, one frame proxy, one damaged proxy per primary). Mesh/visual/import checks passed; complete game integration, specialized source-specific alternate states, colliders and physical Android FPS not yet verified. Count each primary asset once; do not inflate with LODs, alternative states or source/reference copies. The 18,024 source profile IDs are not necessarily 18,024 distinct physical meshes; some map to shared archetypes or abstract representations.

## ✅ Created primary exterior shells (Batch 001)

| Status | ID | Name | Android R0 triangles | R1 | R2 | Remaining variants / scope |
|---|---|---|---:|---:|---:|---|
| ✅ | BLD-000001 | Lean-to Branch Shelter | 814 | 280 | 188 | Dedicated collapsed cover/ruin state still needs review; generic damaged proxy included. |
| ✅ | BLD-000002 | Reed Windbreak | 1876 | 440 | 316 | Dedicated weathered version review pending; damaged reed proxy included. |
| ✅ | BLD-000003 | Hide Tent | 539 | 299 | 139 | Packed and snow-covered tent variants pending. |
| ✅ | BLD-000004 | Brushwood Dome Hut | 1392 | 964 | 224 | Detailed staged rib/brush assembly pending; frame proxy included. |
| ✅ | BLD-000005 | Grass-Thatch Roundhouse | 1167 | 762 | 368 | Daub/wattle intermediate state refinement pending; frame/damaged proxies included. |
| ✅ | BLD-000006 | Pit House | 723 | 429 | 361 | Excavation and flooded variants pending; roof-frame proxy included. |
| ✅ | BLD-000007 | Rock Overhang Enclosure | 852 | 428 | 248 | Requires actual terrain rock overhang; attachment only. Site integration pending game creation. |
| ✅ | BLD-000008 | Timber Post Shelter | 688 | 412 | 240 | Additional damage/repair state refinement pending. |
| ✅ | BLD-000009 | Snow Shelter | 598 | 478 | 94 | Melted/collapsed variant pending; partial construction/damaged proxies included. |
| ✅ | BLD-000010 | Raised Wetland Hut | 1026 | 376 | 212 | Specific pile, platform, flood/rot state variants pending; frame/damaged proxies included. |

[Full per-profile checklist (gzip CSV)](asset_checklist.csv.gz) — status column first; ✅ denotes a verified primary exterior model only, not the full source profile feature. PENDING_REVIEW for other entries; update only after actual asset proof.

## Batch 001 files and usage

- [Editable Blender source pack](../../assets/blender/buildings/Primitive_Shelters_001.blend): ten named collections, MASTER plus optimized meshes.
- [Game-ready GLB pack](../../assets/runtime/buildings/Primitive_Shelters_001.glb): actual 50 named meshes; one shared atlas material; instantiate only requested profile/LOD/state, never the whole library scene at one origin. No game code.
- [Contact sheet](../../assets/qa/primitive_shelters_001_contact.jpg): actual Blender MASTER and R0 renders for comparison.
- [Validation manifest](../../assets/qa/primitive_shelters_001_manifest.json): dimensions, exported vertex and triangle counts, source roles, unique mesh hashes, 0 degenerate triangles.
- [Blender authoring script](../../assets/authoring/primitive_shelters_001.py): reproducible original asset geometry and shared textures; development throughput aid, never a replacement for visual review.

## Verification and next step

All ten distinct exterior models inspected in contact sheet, each has 539–1,876 R0 triangles, one material shared within pack, R1/R2 reduced detail; 50 unique mesh digests and zero degenerate triangles, genuine headless Godot 4.8 Compatibility-project import with exact per-mesh triangle matching. The GLB has shared 1024 base color/512 normal textures. Android 7/3GB framerate cannot yet be measured without the actual game and physical device. User explicitly wants detailed realistic art, so iterate on natural source textures, silhouettes and appropriate construction/weather variants; no claims beyond actual validated models. Next BLD-000011 onward plus source-specific state refinements, follow production playbook. Notify only after 100 completed primary assets, deeper audit at 1,000.
