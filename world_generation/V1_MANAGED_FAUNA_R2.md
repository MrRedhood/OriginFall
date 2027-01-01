# Verified existing search-only managed animal far geometry (checkpoint A)

Later managed bird admission is documented in `V1_MANAGED_BIRD_R2.md`;
this report records the earlier four-role checkpoint.

This is a visual-only admission to the compact Android V1 profile, **not** a new
species, livestock unlock, increased ecological population, or new standalone
asset pack. All four adults were already searchable, deliverable and rendered
through the existing managed animal owner; their original animation/species
bindings and biological juvenile assets remain unchanged.

| Adult | Existing animated/static R1 | New static far R2 |
|---|---:|---:|
| Domestic donkey PAN-000024 | 418 | 148 |
| Mule PAN-000025 | 420 | 149 |
| Draft buffalo PAN-000027 | 296 | 148 |
| Domestic cat PAN-000050 | 327 | 149 |
| **Total, one of each** | **1461** | **594** |

Far triangle reduction is 59.34% (867 triangles for one of each). These are
reduced actual mesh counts, not measured device FPS. Near calls always use
the existing animated low-poly R1 (even if the caller omits low_poly), mid calls
use a static R1, and far calls use the verified static R2 MultiMesh. Neither
the 96-model native V1 fauna roster nor its spawn/lifecycle authority expands.

The four exact original GLBs remain unchanged. Blender 4.3.2 reproduced
Antigravity AG-A09 animal R2 cohort 1 (three roles) and cohort 2 (one role)
byte-for-byte. JSON overlay and exact generated hashes admit one append-only
R2 per pack, preserving original R0/R1 binary buffers, UVs, textures, rig,
skins and all 15 native clips per species. The historical generator metadata
`future_reference_only=true` is retained for reproducibility; the new explicit
V1 stage-only admission is the runtime art authority. Original legacy/developer
staging retains original paths/hash and no new R2 activation.

The compact stage target count remains 179; canonical selected budget is
269,974,308 bytes (below 300 MiB). The actual four texture-prepared GLBs total
4,344,696→4,414,444 bytes (+69,748); no new textures were imported. All 16 ETC2
textures have identical actual compressed files/hashes, 1,748,672 bytes before and
after. Source GLB byte delta is +69,768 solely for appended far geometry.

Evidence: exact deployed-style geometry generation wrapper 4/4,
Godot 4.8 importer 100 checks/0 failures, headless runtime presenter 49 checks/0
failures and actual Mesa OpenGL ES 3.2 runtime presenter 53 checks/0 failures.
Tests check actual imported meshes, rig and pose samples, far static batching,
near animated native walking, unchanged mid R1, actor buffer transforms on
GLES and removal. Full stage CI also runs the real wilderness search/capture
path and verifies the four exact roles, all other managed adults and juvenile
dependencies. Source hashes and actual ETC2 receipt are in
`V1_MANAGED_FAUNA_R2_receipt.json`. Host software rendering is not a physical
3 GB Android GPU/RAM/FPS certification.

The 19 previous future-only vehicle R2 assets remain staged only as generator
receipts until exact paid haul owners exist; existing paid sledge/barrow already
own validated V1 geometry. No inactive art forcibly enters Android export.
