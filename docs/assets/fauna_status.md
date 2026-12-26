# OriginFall — Wildlife primary asset status
Only actual Blender source and runtime-validated primary assets count. A species profile still needs its other age/sex/health variants and game behavior integration.
| Status | Profile | Primary asset | Master triangles | Near mobile R0 | District R1 | Optional close HQ | Bones/clips |
|---|---|---|---:|---:|---:|---:|---|
| ✅ | FAU-000001 | Adult male African elephant | 226848 | 1388 | 398 | 7556 | 21 / 15 |
| ✅ | FAU-000002 | Adult male Asian elephant | 229608 | 1400 | 402 | 7622 | 21 / 15 |
| ✅ | FAU-000003 | Adult male African lion | 454452 | 1328 | 446 | 7630 | 23 / 15 |
| ✅ | FAU-000004 | Adult Bengal tiger | 338764 | 1191 | 353 | 7231 | 23 / 15 |
| ✅ | FAU-000005 | Adult African leopard | 314268 | 1253 | 347 | 7373 | 23 / 15 |
| ✅ | FAU-000006 | Adult Grey wolf | 289440 | 1168 | 322 | 6744 | 23 / 15 |
| ✅ | FAU-000007 | Adult Red fox | 284356 | 1126 | 306 | 6346 | 23 / 15 |
| ✅ | FAU-000008 | Adult Brown bear | 220752 | 1202 | 312 | 6396 | 23 / 15 |
| ✅ | FAU-000009 | Adult Polar bear | 207100 | 1124 | 292 | 6008 | 23 / 15 |
| ✅ | FAU-000010 | Adult Giant panda | 260352 | 1328 | 360 | 7018 | 23 / 15 |
| ✅ | FAU-000011 | Adult Gorilla | 210848 | 1458 | 307 | 6742 | 24 / 15 |
| ✅ | FAU-000012 | Adult Chimpanzee | 191912 | 1376 | 313 | 6926 | 24 / 15 |
| ✅ | FAU-000013 | Adult Baboon | 182172 | 1268 | 302 | 6074 | 28 / 15 |
| ✅ | FAU-000014 | Adult giraffe | 148700 | 1178 | 280 | 5788 | 26 / 15 |
| ✅ | FAU-000015 | Adult zebra | 191012 | 1404 | 414 | 7912 | 25 / 15 |
| ✅ | FAU-000016 | Adult Wildebeest | 222840 | 1399 | 395 | 7335 | 25 / 15 |
| ✅ | FAU-000017 | Adult Cape buffalo | 221572 | 1296 | 292 | 7072 | 25 / 15 |
| ✅ | FAU-000018 | Adult Hippopotamus | 281288 | 1406 | 342 | 7636 | 24 / 15 |
| ✅ | FAU-000019 | Adult Rhinoceros (white representative) | 218412 | 1359 | 321 | 7323 | 25 / 15 |
| ✅ | FAU-000020 | Adult Camel (Bactrian representative) | 226488 | 1421 | 332 | 7768 | 27 / 15 |
- [Master sculpt](../../assets/blender/fauna/African_Elephant_MASTER.blend), [rigged source](../../assets/blender/fauna/African_Elephant_RIGGED.blend), [mobile GLB](../../assets/runtime/fauna/African_Elephant_mobile.glb), [optional close detail GLB](../../assets/runtime/fauna/African_Elephant_HQ.glb).
- [Actual model comparison](../../assets/qa/african_elephant_contact.jpg), [actual pose test sheet](../../assets/qa/african_elephant_poses.jpg), [map icon](../../assets/runtime/map_icons/African_Elephant_map.png), [validation manifest](../../assets/qa/african_elephant_manifest.json).
- All 15 named clips imported and moved actual skeleton bones in Godot, 21 joints; normalized weights, zero degenerate triangles and exact triangle totals checked. Near R0 at normal city-camera scale; R1 only at small projected district size. Optional HQ separate from baseline file. Physical Android performance and gameplay behavior not measured.
- Adult female, juvenile, health and seasonal variants remain pending. Gameplay movement, terrain IK and collision later, once authorized.

## Asian elephant
- [Master sculpt](../../assets/blender/fauna/Asian_Elephant_MASTER.blend), [rigged source](../../assets/blender/fauna/Asian_Elephant_RIGGED.blend), [mobile GLB](../../assets/runtime/fauna/Asian_Elephant_mobile.glb), [optional close HQ](../../assets/runtime/fauna/Asian_Elephant_HQ.glb).
- [Actual model comparison](../../assets/qa/asian_elephant_contact.jpg), [actual pose sheet](../../assets/qa/asian_elephant_poses.jpg), [map icon](../../assets/runtime/map_icons/Asian_Elephant_map.png), [validation](../../assets/qa/asian_elephant_manifest.json).
- Real alternative anatomy and smaller ears, visually distinct from African elephant; retargeted compatible 21-joint elephant skeleton. Both exported packages passed 15 animation movement tests in Godot. Remaining variants and game integration pending.

## African lion
- [Editable master and rigged Blender source (lossless parts index)](../../assets/blender/fauna/African_Lion_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/African_Lion_mobile.glb), [optional HQ](../../assets/runtime/fauna/African_Lion_HQ.glb).
- [Actual source and LOD comparison](../../assets/qa/african_lion_contact.jpg), [actual GLB roundtrip](../../assets/qa/african_lion_glb_roundtrip.jpg), [actual pose sheet](../../assets/qa/african_lion_poses.jpg), [transparent map icon](../../assets/runtime/map_icons/African_Lion_map.png), [verification manifest](../../assets/qa/african_lion_manifest.json).
- Original anatomically inspired continuous sculpt with directional mane, pale muzzle, whisker detail and baked diffuse/normal atlases. 23-bone rig, 15 real clips all passed both actual Godot imports; separate HQ for close viewing. City-scale representative adult male only. Other sex/age/health/seasonal variants, distant animated impostor, game terrain/behavior integration and actual Android FPS remain pending. No claim of close-up photorealism.

Lion Blender source is split losslessly into ordered parts because the repository connection cannot upload the full file in a single request. Download the parts from the index and run the authoring join script to reconstruct byte-identical African_Lion_RIGGED.blend before opening. Mobile and HQ GLB files are intact.

## Bengal tiger
- [Editable master/rigged Blender source (lossless parts index)](../../assets/blender/fauna/Bengal_Tiger_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Bengal_Tiger_mobile.glb), [optional HQ](../../assets/runtime/fauna/Bengal_Tiger_HQ.glb). Join source parts using assets/authoring/fauna/tiger/join_blender_source.py.
- [Source and LOD comparison](../../assets/qa/bengal_tiger_contact.jpg), [actual GLB roundtrip](../../assets/qa/bengal_tiger_glb_roundtrip.jpg), [pose sheet](../../assets/qa/bengal_tiger_poses.jpg), [transparent map icon](../../assets/runtime/map_icons/Bengal_Tiger_map.png), [verification manifest](../../assets/qa/bengal_tiger_manifest.json).
- Independent tiger anatomy and irregular stripe paint, no mane or tuft; shared compatible retargeted feline skeleton (extended tail). 23 bones, 15 real clips checked in both actual Godot imports, HQ kept separate. Authoring and validation scripts under assets/authoring/fauna/tiger. Other variants, animated distant impostor, game integration and physical FPS pending.

## African leopard
- [Editable source parts index](../../assets/blender/fauna/African_Leopard_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/African_Leopard_mobile.glb), [optional HQ](../../assets/runtime/fauna/African_Leopard_HQ.glb). Join using assets/authoring/fauna/leopard/join_blender_source.py.
- [Source comparison](../../assets/qa/african_leopard_contact.jpg), [actual GLB roundtrip](../../assets/qa/african_leopard_glb_roundtrip.jpg), [actual poses](../../assets/qa/african_leopard_poses.jpg), [map icon](../../assets/runtime/map_icons/African_Leopard_map.png), [validation](../../assets/qa/african_leopard_manifest.json).
- Original smaller leopard body with long banded tail and open rosette material. Actual 23-bone and 15-clip movement checks on both mobile and HQ. City-camera representative adult, no claim of close-up photorealism; other variants, distant animated impostor, gameplay integration and physical FPS pending.

## Grey wolf
- [Editable source parts index](../../assets/blender/fauna/Grey_Wolf_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Grey_Wolf_mobile.glb), [optional HQ](../../assets/runtime/fauna/Grey_Wolf_HQ.glb). Join using assets/authoring/fauna/wolf/join_blender_source.py.
- [Source comparison](../../assets/qa/grey_wolf_contact.jpg), [actual GLB roundtrip](../../assets/qa/grey_wolf_glb_roundtrip.jpg), [actual poses](../../assets/qa/grey_wolf_poses.jpg), [map icon](../../assets/runtime/map_icons/Grey_Wolf_map.png), [validation](../../assets/qa/grey_wolf_manifest.json).
- Independent canine shape with grizzled grey guard hairs, longer muzzle, upright ear, brush tail and retargeted canine joint endpoints. Actual 23-bone and 15-clip movement checks on both mobile and HQ. City-camera representative adult, no claim of close-up photorealism; other variants, distant animated impostor, gameplay integration and physical FPS pending.

## Red fox
- [Editable source parts index](../../assets/blender/fauna/Red_Fox_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Red_Fox_mobile.glb), [optional HQ](../../assets/runtime/fauna/Red_Fox_HQ.glb). Join using assets/authoring/fauna/fox/join_blender_source.py.
- [Source comparison](../../assets/qa/red_fox_contact.jpg), [actual GLB roundtrip](../../assets/qa/red_fox_glb_roundtrip.jpg), [actual poses](../../assets/qa/red_fox_poses.jpg), [map icon](../../assets/runtime/map_icons/Red_Fox_map.png), [validation](../../assets/qa/red_fox_manifest.json).
- Independent smaller fox shape with long full cream-tipped brush, red coat, dark legs and large ears. Fox joint endpoints, listen, sniff and cache-dig poses. Actual 23-bone and 15-clip movement checks on both mobile and HQ. City-camera representative adult, no claim of close-up photorealism; other variants, distant animated impostor, gameplay integration and physical FPS pending.

## Brown bear
- [Editable source parts index](../../assets/blender/fauna/Brown_Bear_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Brown_Bear_mobile.glb), [optional HQ](../../assets/runtime/fauna/Brown_Bear_HQ.glb). Join using assets/authoring/fauna/bear/join_blender_source.py.
- [Source comparison](../../assets/qa/brown_bear_contact.jpg), [actual GLB roundtrip](../../assets/qa/brown_bear_glb_roundtrip.jpg), [actual poses](../../assets/qa/brown_bear_poses.jpg), [map icon](../../assets/runtime/map_icons/Brown_Bear_map.png), [validation](../../assets/qa/brown_bear_manifest.json).
- Original shoulder hump, broad trunk, integrated rounded ears, short muzzle, plantigrade feet, dark brown natural coat, tiny tail and bear-specific 23 joint endpoints. All 15 clips imported with actual motion in both mobile and HQ; 14 sampled pose states reviewed. R0 1202 and district R1 312, optional HQ 6396. Representative adult city-camera art; other biological variants and distant impostor still pending; no gameplay or measured physical Android FPS.

## Polar bear
- [Editable source parts index](../../assets/blender/fauna/Polar_Bear_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Polar_Bear_mobile.glb), [optional HQ](../../assets/runtime/fauna/Polar_Bear_HQ.glb). Join using assets/authoring/fauna/polar_bear/join_blender_source.py.
- [Source comparison](../../assets/qa/polar_bear_contact.jpg), [actual GLB roundtrip](../../assets/qa/polar_bear_glb_roundtrip.jpg), [actual poses](../../assets/qa/polar_bear_poses.jpg), [map icon](../../assets/runtime/map_icons/Polar_Bear_map.png), [validation](../../assets/qa/polar_bear_manifest.json).
- Original streamlined body, elongated lower neck, narrow muzzle, small ears, broadened pale paws and ivory coat, polar-specific 23-joint endpoints, separate paddling motion. Paddling is a visual in-place clip with no game water physics. All 15 clips imported with actual motion in both mobile and HQ; 14 sampled pose states reviewed. R0 1124 and district R1 292, optional HQ 6008. Representative adult city-camera art; other biological variants and distant impostor still pending; no gameplay or measured physical Android FPS.

## Giant panda
- [Editable source parts index](../../assets/blender/fauna/Giant_Panda_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Giant_Panda_mobile.glb), [optional HQ](../../assets/runtime/fauna/Giant_Panda_HQ.glb). Join using assets/authoring/fauna/panda/join_blender_source.py.
- [Source comparison](../../assets/qa/giant_panda_contact.jpg), [source detail](../../assets/qa/giant_panda_source_detail.jpg), [actual GLB roundtrip](../../assets/qa/giant_panda_glb_roundtrip.jpg), [actual poses](../../assets/qa/giant_panda_poses.jpg), [map icon](../../assets/runtime/map_icons/Giant_Panda_map.png), [validation](../../assets/qa/giant_panda_manifest.json).
- Independent broad compact body/skull, short muzzle, black shoulder saddle and limbs, natural ivory coat, panda-specific bamboo forage in-place clip. 23 joints, actual 15 moving clips, R0 1328, R1 360, optional HQ 7018. Source SHA256 verified after reassembly of four parts; all actual 14 sampled poses reviewed. Adult representative; other biological variants, game behavior and physical-device FPS unverified.

## Gorilla
- [Editable source parts index](../../assets/blender/fauna/Gorilla_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Gorilla_mobile.glb), [optional HQ](../../assets/runtime/fauna/Gorilla_HQ.glb). Join using assets/authoring/fauna/gorilla/join_blender_source.py.
- [Source comparison](../../assets/qa/gorilla_contact.jpg), [detail](../../assets/qa/gorilla_source_detail.jpg), [actual GLB roundtrip](../../assets/qa/gorilla_glb_roundtrip.jpg), [poses](../../assets/qa/gorilla_poses.jpg), [map icon](../../assets/runtime/map_icons/Gorilla_map.png), [validation](../../assets/qa/gorilla_manifest.json).
- Distinct adult silverback silhouette, broad gorilla brow and jaw, long knuckle-walking arms, greying dorsal coat, no tail. 24-bone ape-specific rig, 15 actual moving imported clips including chest_display. R0 1458/R1 307, HQ6742, 8 packed images, verified source part SHA. Other age/sex variants and troop/feeding behavior pending; no physical FPS.

## Chimpanzee
- [Editable source parts index](../../assets/blender/fauna/Chimpanzee_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Chimpanzee_mobile.glb), [optional HQ](../../assets/runtime/fauna/Chimpanzee_HQ.glb). Join using assets/authoring/fauna/chimpanzee/join_blender_source.py.
- [Source comparison](../../assets/qa/chimpanzee_contact.jpg), [detail](../../assets/qa/chimpanzee_source_detail.jpg), [actual GLB roundtrip](../../assets/qa/chimpanzee_glb_roundtrip.jpg), [poses](../../assets/qa/chimpanzee_poses.jpg), [map icon](../../assets/runtime/map_icons/Chimpanzee_map.png), [validation](../../assets/qa/chimpanzee_manifest.json).
- Distinct adult slender trunk/low cranium/large ears/prognathic muzzle, long knuckle-walking arms, grasping feet, no tail. 24-joint rig, 15 actual moving clips incl abstract tool-use gesture. R0 1376/R1 313, HQ6926. Verified source/GLB hashes, actual pose/roundtrip/import; other biological variants, game behavior and physical FPS not measured.

## Baboon
- [Editable source parts index](../../assets/blender/fauna/Baboon_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Baboon_mobile.glb), [optional HQ](../../assets/runtime/fauna/Baboon_HQ.glb). Join using assets/authoring/fauna/baboon/join_blender_source.py.
- [Source comparison](../../assets/qa/baboon_contact.jpg), [detail](../../assets/qa/baboon_source_detail.jpg), [actual GLB roundtrip](../../assets/qa/baboon_glb_roundtrip.jpg), [poses](../../assets/qa/baboon_poses.jpg), [map icon](../../assets/runtime/map_icons/Baboon_map.png), [validation](../../assets/qa/baboon_manifest.json).
- Original olive-baboon silhouette, grizzled muted coat, tapered muzzle/cheek pouches, arched tail with four rig segments, 28 bones and 15 actual moving clips incl alarm_call, R0 1268/R1 302/HQ6074. Actual deformation QA over 13 R0 sampled poses lowered >8mm edges stretched >2× from 240 observations to 7; maximum sampled stretch 9.396×→2.269×, no claim perfect deformation. Source SHA verified reassembly, meshes and actual imports/roundtrip/poses reviewed. Adult only; other biological variants/gameplay and physical FPS pending.

## Giraffe
- [Editable source parts index](../../assets/blender/fauna/Giraffe_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Giraffe_mobile.glb), [optional HQ](../../assets/runtime/fauna/Giraffe_HQ.glb). Restore using assets/authoring/fauna/giraffe/join_blender_source.py.
- [Source comparison](../../assets/qa/giraffe_contact.jpg), [source detail](../../assets/qa/giraffe_source_detail.jpg), [GLB roundtrip](../../assets/qa/giraffe_glb_roundtrip.jpg), [poses](../../assets/qa/giraffe_poses.jpg), [map icon](../../assets/runtime/map_icons/Giraffe_map.png), [validation and skin deformation](../../assets/qa/giraffe_manifest.json).
- Distinct long neck, high withers, ossicones, cream reticulated coat, cloven hooves and hanging tail; 26-bone rig, 15 imported moving clips, low muzzle splayed drinking, browsing and fast walk. Actual R0 1178/R1 280/HQ5788, source 148700. Targeted 13 pose skin QA corrected >2x stretch from 13 to 5 observations and worst 5.297x to 2.320x for deeper drink posture, >25mm edges. Adult representative only; no game behavior or measured physical FPS.

## Zebra
- [Editable source parts index](../../assets/blender/fauna/Zebra_RIGGED.blend.parts.json), [mobile GLB](../../assets/runtime/fauna/Zebra_mobile.glb), [optional HQ](../../assets/runtime/fauna/Zebra_HQ.glb). Restore using assets/authoring/fauna/zebra/join_blender_source.py.
- [Source comparison](../../assets/qa/zebra_contact.jpg), [source detail](../../assets/qa/zebra_source_detail.jpg), [GLB roundtrip](../../assets/qa/zebra_glb_roundtrip.jpg), [poses](../../assets/qa/zebra_poses.jpg), [map icon](../../assets/runtime/map_icons/Zebra_map.png), [validation and skin deformation](../../assets/qa/zebra_manifest.json).
- Original adult equid anatomy and independently warped ivory-black stripe fields, upright mane, single hooves and tufted tail. 25 bones, 15 actual imported clips including graze_walk and rear defense motion, R0 1404/R1 414/HQ7912/master191012. Actual 13-pose deformation samples corrected >2x stretch observation count 10→2 and maximum 3.2415→2.5921 on >12mm edges. Adult representative only; game behavior and physical-device FPS unverified.

## Adult Wildebeest
- [Editable split source](../../assets/blender/fauna/Wildebeest_RIGGED.blend.parts.json) · [mobile GLB](../../assets/runtime/fauna/Wildebeest_mobile.glb) · [optional HQ](../../assets/runtime/fauna/Wildebeest_HQ.glb) · [contact](../../assets/qa/wildebeest_contact.jpg) · [source detail](../../assets/qa/wildebeest_source_detail.jpg) · [roundtrip](../../assets/qa/wildebeest_glb_roundtrip.jpg) · [poses](../../assets/qa/wildebeest_poses.jpg) · [map icon](../../assets/runtime/map_icons/Wildebeest_map.png) · [validation](../../assets/qa/wildebeest_manifest.json). Restore source through assets/authoring/fauna/wildebeest/join_blender_source.py.
- Original adult blue wildebeest with high shoulders, sloped rump, outward curved horns, hanging dark beard/mane, cloven hooves and blue-grey coat. Herd_scan and graze_walk actual clips; same-geometry 13-pose >12mm edge deformation: >2x stretch observations seven→one, maximum 2.752→2.021. Actual 25 bones/15 clips, master 222840/HQ 7335/mobile R0 1399/R1 395. Adult representative; other biological variants, gameplay and physical FPS unverified.

## Adult Cape buffalo
- [Editable split source](../../assets/blender/fauna/CapeBuffalo_RIGGED.blend.parts.json) · [mobile GLB](../../assets/runtime/fauna/CapeBuffalo_mobile.glb) · [optional HQ](../../assets/runtime/fauna/CapeBuffalo_HQ.glb) · [contact](../../assets/qa/capebuffalo_contact.jpg) · [source detail](../../assets/qa/capebuffalo_source_detail.jpg) · [roundtrip](../../assets/qa/capebuffalo_glb_roundtrip.jpg) · [poses](../../assets/qa/capebuffalo_poses.jpg) · [map icon](../../assets/runtime/map_icons/CapeBuffalo_map.png) · [validation](../../assets/qa/capebuffalo_manifest.json). Restore source through assets/authoring/fauna/capebuffalo/join_blender_source.py.
- Original mature dark bull, broad fused horn boss, crescent horns, drooping ears, deep muzzle, rounded croup and cloven hooves. R1 tiny redundant face details baked rather than detached. 14 actual pose samples >12mm edge stretch one >2x, max 2.131; earlier geometry and rig 21/max2.865 not controlled same-mesh. Source catalog calls aquatic; flag actual primarily terrestrial habitat without silently altering canon, wading visual only. Actual 25 bones/15 clips, master 221572/HQ 7072/mobile R0 1296/R1 292. Adult representative; other biological variants, gameplay and physical FPS unverified.

## Adult Hippopotamus
- [Editable split source](../../assets/blender/fauna/Hippopotamus_RIGGED.blend.parts.json) · [mobile GLB](../../assets/runtime/fauna/Hippopotamus_mobile.glb) · [optional HQ](../../assets/runtime/fauna/Hippopotamus_HQ.glb) · [contact](../../assets/qa/hippopotamus_contact.jpg) · [source detail](../../assets/qa/hippopotamus_source_detail.jpg) · [roundtrip](../../assets/qa/hippopotamus_glb_roundtrip.jpg) · [poses](../../assets/qa/hippopotamus_poses.jpg) · [map icon](../../assets/runtime/map_icons/Hippopotamus_map.png) · [validation](../../assets/qa/hippopotamus_manifest.json). Restore source through assets/authoring/fauna/hippopotamus/join_blender_source.py.
- Original adult semi-aquatic barrel-bodied hippo with wide muzzle, high eyes/nostrils, four-toed pillar legs, short tail and slate/umber hide. Actual movable lower jaw and visible blunt teeth in yawn clip, bottom_walk and surface_bob visuals only. Same geometry 14 sampled poses >12mm edges, 37→0 >2x observations, maximum 3.689→1.798. Actual 24 bones/15 clips, master 281288/HQ 7636/mobile R0 1406/R1 342. Adult representative; other biological variants, gameplay and physical FPS unverified.

## Adult Rhinoceros (white representative)
- [Editable split source](../../assets/blender/fauna/Rhinoceros_RIGGED.blend.parts.json) · [mobile GLB](../../assets/runtime/fauna/Rhinoceros_mobile.glb) · [optional HQ](../../assets/runtime/fauna/Rhinoceros_HQ.glb) · [contact](../../assets/qa/rhinoceros_contact.jpg) · [source detail](../../assets/qa/rhinoceros_source_detail.jpg) · [roundtrip](../../assets/qa/rhinoceros_glb_roundtrip.jpg) · [poses](../../assets/qa/rhinoceros_poses.jpg) · [map icon](../../assets/runtime/map_icons/Rhinoceros_map.png) · [validation](../../assets/qa/rhinoceros_manifest.json). Restore source through assets/authoring/fauna/rhinoceros/join_blender_source.py.
- Canonical unspecified rhinoceros representative adult square-lipped white phenotype: low long skull, two nasal horns, integrated ear cups, high shoulder/neck folds and three-toed feet, subtle dusty grey-brown skin mottling and pore normal. Actual close-detailed MASTER/HQ/R0 review, handcrafted art not photorealistic. 14 actual sampled pose edges >12mm: zero >2x, max1.724. Standard adult visual only. Actual 25 bones/15 clips, master 218412/HQ 7323/mobile R0 1359/R1 321. Adult representative; other biological variants, gameplay and physical FPS unverified.

## Adult Camel (Bactrian representative)
- [Editable split source](../../assets/blender/fauna/Camel_RIGGED.blend.parts.json) · [mobile GLB](../../assets/runtime/fauna/Camel_mobile.glb) · [optional HQ](../../assets/runtime/fauna/Camel_HQ.glb) · [contact](../../assets/qa/camel_contact.jpg) · [source detail](../../assets/qa/camel_source_detail.jpg) · [roundtrip](../../assets/qa/camel_glb_roundtrip.jpg) · [poses](../../assets/qa/camel_poses.jpg) · [map icon](../../assets/runtime/map_icons/Camel_map.png) · [validation](../../assets/qa/camel_manifest.json). Restore source through assets/authoring/fauna/camel/join_blender_source.py.
- Adult two-humped Bactrian representative distinct from Dromedary; seamless asymmetric fat humps, split lip, shortened ears, subtle lashes, padded paired toes, dark thawny throat/muzzle, natural sandy coat. 14 sampled pose >12mm: one >2x stretch max2.135 in shallow kneel; initial geometry changed, not controlled comparison. Close-view handcrafted game art; no gameplay. Actual 27 bones/15 clips, master 226488/HQ 7768/mobile R0 1421/R1 332. Adult representative; other biological variants, gameplay and physical FPS unverified.
