# Verified animal juvenile age-model register

20 dedicated newly authored juvenile age variants (11 wild and 9 domestic). Listed separately from 3,946 earlier primary asset IDs and 156 earlier animal models; these are not new species. All actual mobile R0/R1 GLBs, native clip checks, editable Blender source and visual QA validated. Full domestic optional master originals are not duplicated in the repository; mobile editable source preserves exact R0/R1/rig/textures/actions.

| Status | Age variant ID | Adult ID | Model | Runtime GLB |
|---|---|---|---|---|
| ✅ age variant | JUV-FAU-000001 | FAU-000001 | African elephant calf | [assets/runtime/fauna/juveniles/African_Elephant_juvenile.glb](../../assets/runtime/fauna/juveniles/African_Elephant_juvenile.glb) |
| ✅ age variant | JUV-FAU-000002 | FAU-000002 | Asian elephant calf | [assets/runtime/fauna/juveniles/Asian_Elephant_juvenile.glb](../../assets/runtime/fauna/juveniles/Asian_Elephant_juvenile.glb) |
| ✅ age variant | JUV-FAU-000003 | FAU-000003 | African lion cub | [assets/runtime/fauna/juveniles/African_Lion_juvenile.glb](../../assets/runtime/fauna/juveniles/African_Lion_juvenile.glb) |
| ✅ age variant | JUV-FAU-000004 | FAU-000004 | Bengal tiger cub | [assets/runtime/fauna/juveniles/Bengal_Tiger_juvenile.glb](../../assets/runtime/fauna/juveniles/Bengal_Tiger_juvenile.glb) |
| ✅ age variant | JUV-FAU-000006 | FAU-000006 | Grey wolf pup | [assets/runtime/fauna/juveniles/Grey_Wolf_juvenile.glb](../../assets/runtime/fauna/juveniles/Grey_Wolf_juvenile.glb) |
| ✅ age variant | JUV-FAU-000007 | FAU-000007 | Red fox kit | [assets/runtime/fauna/juveniles/Red_Fox_juvenile.glb](../../assets/runtime/fauna/juveniles/Red_Fox_juvenile.glb) |
| ✅ age variant | JUV-FAU-000008 | FAU-000008 | Brown bear cub | [assets/runtime/fauna/juveniles/Brown_Bear_juvenile.glb](../../assets/runtime/fauna/juveniles/Brown_Bear_juvenile.glb) |
| ✅ age variant | JUV-FAU-000014 | FAU-000014 | Giraffe calf | [assets/runtime/fauna/juveniles/Giraffe_juvenile.glb](../../assets/runtime/fauna/juveniles/Giraffe_juvenile.glb) |
| ✅ age variant | JUV-FAU-000015 | FAU-000015 | Zebra foal | [assets/runtime/fauna/juveniles/Zebra_juvenile.glb](../../assets/runtime/fauna/juveniles/Zebra_juvenile.glb) |
| ✅ age variant | JUV-FAU-000028 | FAU-000028 | Reindeer calf | [assets/runtime/fauna/juveniles/Reindeer_juvenile.glb](../../assets/runtime/fauna/juveniles/Reindeer_juvenile.glb) |
| ✅ age variant | JUV-FAU-000030 | FAU-000030 | Red deer fawn | [assets/runtime/fauna/juveniles/Deer_juvenile.glb](../../assets/runtime/fauna/juveniles/Deer_juvenile.glb) |
| ✅ age variant | JUV-PAN-000023 | PAN-000023 | Domestic horse foal | [assets/runtime/fauna/Foal_mobile.glb](../../assets/runtime/fauna/Foal_mobile.glb) |
| ✅ age variant | JUV-PAN-000024 | PAN-000024 | Domestic donkey foal | [assets/runtime/fauna/DonkeyFoal_mobile.glb](../../assets/runtime/fauna/DonkeyFoal_mobile.glb) |
| ✅ age variant | JUV-PAN-000026 | PAN-000026 | Domestic cattle calf | [assets/runtime/fauna/CattleCalf_mobile.glb](../../assets/runtime/fauna/CattleCalf_mobile.glb) |
| ✅ age variant | JUV-PAN-000027 | PAN-000027 | Domestic water buffalo calf | [assets/runtime/fauna/BuffaloCalf_mobile.glb](../../assets/runtime/fauna/BuffaloCalf_mobile.glb) |
| ✅ age variant | JUV-PAN-000049 | PAN-000049 | Domestic dog puppy | [assets/runtime/fauna/Puppy_mobile.glb](../../assets/runtime/fauna/Puppy_mobile.glb) |
| ✅ age variant | JUV-PAN-000050 | PAN-000050 | Domestic cat kitten | [assets/runtime/fauna/Kitten_mobile.glb](../../assets/runtime/fauna/Kitten_mobile.glb) |
| ✅ age variant | JUV-PAN-000051 | PAN-000051 | Domestic sheep lamb | [assets/runtime/fauna/Lamb_mobile.glb](../../assets/runtime/fauna/Lamb_mobile.glb) |
| ✅ age variant | JUV-PAN-000052 | PAN-000052 | Domestic goat kid | [assets/runtime/fauna/GoatKid_mobile.glb](../../assets/runtime/fauna/GoatKid_mobile.glb) |
| ✅ age variant | JUV-PAN-000053 | PAN-000053 | Domestic piglet | [assets/runtime/fauna/Piglet_mobile.glb](../../assets/runtime/fauna/Piglet_mobile.glb) |

[Wild juvenile source/QA mapping](../../assets/qa/wild_juveniles_mapping.json) · [Livestock source/QA mapping](../../assets/qa/juvenile_livestock_manifest.json) · [Mobile editable source receipt](../../assets/qa/juvenile_mobile_source_manifest.json).
Eight prior verified PAN juvenile variants (chick, poult, duckling, gosling, quail chick, keet, squab, wild boar) remain unchanged. Dedicated age art now covers 28 such visuals; remaining modeled species may use explicitly flagged scaled adult art until dedicated baby anatomy exists.

## Twelve further independently sculpted wildlife age variants
32 dedicated age variants total (23 wild, nine domestic). Primary count remains 4,011; no new biological species. 12 new editable compressed Blender sources with exact part manifests, 24 skinned mobile LOD tiers, 199 native animations, 2,786 sampled Blender tier poses, all exact Godot import/skin and independent GLB roundtrip passed. Minimum roundtrip IoU 0.99994775; max RGB MAE 0.00011287. Four body forms re-sculpted before voxel union to remove mature horn geometry, with actual tiny young horn buds. Native nursing/play motions available as optional visual gestures only, not claimed as scheduled parental feeding. Actual root 32 variant presenter checks: 258 supported +94 explicit fallbacks, zero failures. Actual 76 lifecycle integration checks preserve old fallback saves and stable identity, select new genuine model on initialization and switch to original adult only at elapsed maturity. 40 measured growth ratio records including existing young PAN primaries. No specific physical-device performance measurement.

| Status | Age visual ID | Parent visual | Name | Verified runtime |
|---|---|---|---|---|
| ✅ age variant | JUV-FAU-000009 | FAU-000009 | Polar bear cub | [assets/runtime/fauna/juveniles/PolarBearCub_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/PolarBearCub_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000010 | FAU-000010 | Giant panda cub | [assets/runtime/fauna/juveniles/GiantPandaCub_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/GiantPandaCub_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000016 | FAU-000016 | Wildebeest calf | [assets/runtime/fauna/juveniles/WildebeestCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/WildebeestCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000017 | FAU-000017 | Cape buffalo calf | [assets/runtime/fauna/juveniles/CapeBuffaloCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/CapeBuffaloCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000018 | FAU-000018 | Hippopotamus calf | [assets/runtime/fauna/juveniles/HippopotamusCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/HippopotamusCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000019 | FAU-000019 | White rhinoceros calf | [assets/runtime/fauna/juveniles/WhiteRhinoCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/WhiteRhinoCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000020 | FAU-000020 | Bactrian camel calf | [assets/runtime/fauna/juveniles/BactrianCamelCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/BactrianCamelCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000021 | FAU-000021 | Dromedary camel calf | [assets/runtime/fauna/juveniles/DromedaryCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/DromedaryCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000022 | FAU-000022 | Yak calf | [assets/runtime/fauna/juveniles/YakCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/YakCalf_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000023 | FAU-000023 | Mountain goat kid | [assets/runtime/fauna/juveniles/MountainGoatKid_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/MountainGoatKid_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000024 | FAU-000024 | Alpine ibex kid | [assets/runtime/fauna/juveniles/AlpineIbexKid_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/AlpineIbexKid_juvenile_mobile.glb) |
| ✅ age variant | JUV-FAU-000027 | FAU-000027 | Moose calf | [assets/runtime/fauna/juveniles/MooseCalf_juvenile_mobile.glb](../../assets/runtime/fauna/juveniles/MooseCalf_juvenile_mobile.glb) |

The 12 new age variants now have actual bounded mother-linked reserve-care and play scheduling when eligible, verified in 105 actual root checks (including 12 real native nurse/play clips and finite transfers). Optional motion-only limitation in the preceding entry is superseded for these exact eligible wild juveniles. Other species use existing normal survival; this is abstract normalized animal reserve care, not a milk inventory or scientifically validated age schedule. Primary count has advanced to 4,042 from new civilian art; dedicated age count remains32. See [care verification](../../world_generation/JUVENILE_PARENTAL_CARE.md).
