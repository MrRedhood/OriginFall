# First-person functional facility art queue

Updated 2026-12-29 23:42 IST. Initial interiors are restricted to useful public/agricultural facilities. Story-specific buildings, ordinary houses and general exterior-only assets are not part of this interior batch. Do not change existing OriginFall city-builder asset IDs, original meshes or default export. Create separate first-person derivatives.

## Verified source primary IDs

| Priority | Existing ID | Actual catalog name | Existing nominal footprint (m) | Initial upgrade |
|---:|---|---|---|---|
| 1 | PBL-000039 | General hospital exterior | 20 × 15 | Detailed exterior replacement variant; accessible ground-level reception, waiting, exam/triage, supplies, stairs and ward rooms. |
| 2 | PBL-000045 | Schoolhouse with exterior yard | 11.3 × 10 | Classrooms, teacher office, hallway, desks, chairs, board, storage, doors and outdoor yard. |
| 3 | PBL-000047 | University research campus exterior | 20 × 16 | Lecture spaces, offices, study/library spaces, circulation and practical teaching room. |
| 4 | PBL-000201 | Cattle barn with feed lane | 12.2 × 9.6 | Accessible stalls, feed lane, tools, water trough and storage. |
| 5 | PBL-000108 | Greenhouse exterior | 8.5 × 5.9 | Accessible crop beds, benches, aisles, irrigation props and glass structure. |

Verified originating files: `docs/assets/priority_commercial_status_003.md` (hospital/school/university); `docs/assets/priority_commercial_status_009_010.md` (cattle barn); `docs/assets/priority_commercial_status_005_006.md` (greenhouse). All five are existing IDs; no duplicate primary asset is authorized.

Actual GLB geometry audited from `assets/runtime/buildings/priority/Priority_Civic_003.glb`: PBL-000039_R0 Y-up bounds X [-10.15,10.15], Y [0,9.12], Z [-7.65,8.305]; PBL-000045_R0 X [-5.8,5.8], Y [0,5], Z [-5.15,5.20]; PBL-000047_R0 X [-10.15,10.15], Y [0,7.647], Z [-8.15,8.15]. These are original exterior-only shells and not interior-ready. Replace with connected hollow rooms as a separate derivative only; retain originals. First-person rooms and props must be sized in actual meters, not merely stylized fill.

## Verification

- Preserve old source and canonical IDs; each new interior scene references its parent visual ID and has separate first-person variant ID.
- Exterior openings and interior doors must align. No solid cube shell overlapping the rooms. Floor levels, doorways, transitions and stairs must be spatially traversable. No unsupported explorable floors.
- Bake controllable PBR materials and bounded textures, use original detailing (trim, window frames, doors, equipment) and separate static sector batches. Only enterable facilities load rooms; no global interior activation. Store independent source Blender and runtime GLBs, explicit triangle/material/texture counts, entry/room/collision metadata.
- Render exterior, actual eye-height interior and a cutaway; visually inspect door and floor alignment; import in Godot; validate collision candidates and path reachability before integrating gameplay. Physical Android benchmark remains separate.
- Status at initial audit: **5 prioritized original facility exteriors identified; 0 interior derivatives implemented or verified**. Character authoring and validation first. Begin PBL-000039 pilot only once initial character candidate stage passes.
