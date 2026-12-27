# Checked art lookup across all canonical visual assets

Use the developer-only map before implementing future visual integration. The current checked register contains 4,050 distinct visual primaries, plus 32 separately counted dedicated juvenile variants, not 4,082 biological or gameplay entities. Source-backed building and nonbuilding indexes cover every checked primary with zero unresolved selected visual paths.

- [Building visual index](building_visual_index/README.md): 2,146 BLD/PBL primaries, 202 runtime GLB paths, 6,438 exact named R0/R1/R2 nodes, 49 lazy shards and active 95-definition parity. Real binary node inspection for 47 available packs; other packs linked to exact observed manifests, not a fresh complete binary import.
- [Nonbuilding visual index](nonbuilding_visual_index/README.md): 1,904 checked primaries, 223 selected packs, 7,394 observed owned mesh names including additional states, 222 original selected paths matched actual immutable tree evidence (187 matched local bytes, 35 observed remote GLB mesh names with unchanged Git SHA); new EST pack validated from exact local Blender/Godot bytes. The previous 30 additive seasonal tags are published; current EST icon additions are explicitly tracked as candidate overlay until the same atomic commit. No existing geometry/path changed. Seven previously missing advanced civilian status pages restored for the 49 already counted APE records, not new assets.

From actual repository root:

```sh
python assets/authoring/visual_lookup.py --lookup BLD-003176
python assets/authoring/visual_lookup.py --lookup HUT-000032
python assets/authoring/visual_lookup.py --lookup JUV-FAU-000009
python assets/authoring/visual_lookup.py --verify-coverage
```

The coverage command validates the exact register, both index partitions, unique indexed LOD ownership and dedicated juvenile parent IDs. Actual union result: 4,050/4,050 primary IDs, no unresolved mapping, 32 dedicated juvenile variants and 12,198 unique indexed LOD-role nodes (additional states excluded from that count). The union check does **not** independently inspect each binary; use the two dedicated verifiers for source/pack/node proof in a complete authorized checkout. These developer indexes and tools are **not shipped in the Android active runtime stage**.

Keep each source-backed ID and exact path. Choose the one required visual and LOD, not all named objects in a shared GLB; independent occupancy, movement, production, building availability and ownership require actual separately validated systems. Use [integration readiness](../production/originai_integration_readiness.md) before native adapter work.
