# Founders: original close-tier garment and silhouette refinement

This visual-only revision preserves the five canonical identities and published face pass (`a70648ce46f4542b5265233bc6bc8717f2f2d09a`). It does not change founder traits, age, names, simulation, the creator's primary asset count, or distant mobile geometry. Ancestry/biological metadata is not inferred from these artistic silhouettes.

- Om: broader upper silhouette and practical shorter overgarment.
- Mira: tailored waist, rounded garment drape and longer hem.
- Ananya: leaner silhouette and short practical overgarment.
- Kavya: relaxed broad lower drape, longer hem and continuous restrained trim.
- Ishita: taller athletic silhouette, offset practical garment seam.

These are deliberately subtle fully clothed adult art choices. Body mesh fairing and sleeve clearance remove previously observed torso/sleeve interpenetration without modifying the armature, motion or resting skin weights; the inherited garment remains one shared-edge surface. Each founder has an original subtle woven textile albedo and normal texture (256 × 256), shared among their close cloth materials. Colors remain within the existing palette. The coat uses neither additional hair nor extra high-poly ornaments. This is original detailed strategy-game art, not a photoreal human scan. It is not a physical cloth solver.

## Exact provenance and the Android budget

`founder_body_refinement_manifest.json` ties each current runtime and editable Blender source to its exact first-face-pass runtime and source hashes. The original first-face manifest/source remains historical evidence. The five old face primitives, native image bytes, R1 mesh, armature/rest matrices and native animation arrays remain exactly equal. Updated R0 triangles are unchanged (Om 8,552; Mira 8,712; Ananya 8,412; Kavya 8,604; Ishita 8,444), and R1 is 500 triangles each. No new appearance ID, simulation entity or primary asset. Only the original founder close meshes change. Raw runtime increment for all five packs: 558,016 bytes; the ten new repeat-sampled mipmapped ETC2 texture files occupy 437,560 bytes when actually imported. 73 managed citizen packs total 73,501,052 raw bytes. These are host package/texture measurements, not device RAM, FPS or APK performance. Existing selected/near actor budgets and stage-appropriate tiers still apply.

## Reproduction and checks

Use a separate complete checkout of the exact first-face revision, with its original GLBs, registry, face manifest and sources. The authoring scripts are in `assets/authoring/citizens/founder_body_refinement/`. The current registry updater checks the exact first-face manifest, prior source and current payload hashes; it preserves face metadata and edits only the five already registered appearances. Rebuild the normalized citizen registry using the existing builder after updating the source registry.

The independent binary and source validators take that historical baseline checkout as the positional input. For the native comparison test, stage the five original GLBs under `res://before/`, current five under `res://after/` and copy the current body manifest to `res://manifest.json` (see script exact path). Use actual Godot import and execute `verify_founder_body_import.gd`; retain the separate historical face-pass QA. Actual source diagnostic reports sample every 24-fps walk frame (25) and 5 idle frames for each of five founders, with nonadjacent garment triangle overlap and garment/trouser checks on their evaluated geometry. Excluded shared/contact topology is not counted as a self-collision. This diagnostic does not establish absence of intersections in every physically possible pose. Render galleries compare the same models, lighting and camera rather than concept art.

See `founder_body_refinement_qa.json`, `founder_body_geometry_metrics.json`, `founder_body_source_pose_report.json` and `founder_body_test_evidence.txt` for measured results. Physical low-end Android frame rate remains unverified.
