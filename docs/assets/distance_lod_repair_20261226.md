# Controlled R2 repair, asset-only payload

Base 2f72b225598171e22c424a787772ba19c23e059f. No new primary assets. Copy payload paths only, preserving unrelated original registry entries. Source MASTER, other R0/R1/R2/states and atlas streams independently verified exact; all 410 names imported in actual Godot 4.8 GL Compatibility; no physical Android FPS claim. All 16 repaired R2s meet <=250 triangles.

|Pack|Asset|Before|After|Min IoU|Max RGB error|
|---|---|---:|---:|---:|---:|
|004|BLD-000033|750|244|0.91427|0.02833|
|035|BLD-000345|302|246|0.99938|0.00092|
|035|BLD-000347|266|250|0.99973|0.00072|
|035|BLD-000348|276|246|1.0|0.00107|
|036|BLD-000351|270|246|0.99973|0.00063|
|036|BLD-000353|254|246|1.0|3e-05|
|036|BLD-000357|306|250|1.0|0.00017|
|036|BLD-000358|360|226|0.99271|0.00918|
|036|BLD-000360|262|250|1.0|0.00063|
|037|BLD-000370|348|246|0.99621|0.00624|
|038|BLD-000378|292|246|0.99658|0.00476|
|038|BLD-000380|364|248|0.99537|0.00598|
|039|BLD-000390|268|244|0.9984|0.00305|
|040|BLD-000391|288|248|0.99813|0.00194|
|040|BLD-000392|266|250|1.0|2e-05|
|040|BLD-000400|288|250|0.99959|0.00103|

Exact original and replacement Git blobs:

|File|Original|Replacement|
|---|---|---|
|Settlement_Infrastructure_004.glb|c210d86aa54538fdaa309be7e85a04fbb5495a41|f284523b438ad60cbb1ec83a792b5112e16be238|
|Settlement_Infrastructure_004.blend|33df8de05e784b68a34beb7bbee83d3058365123|c89f5c07a4bca4735197530c2aace78d95408728|
|settlement_infrastructure_004_manifest.json|03040275de2d71d0521548b30552c52a8a4e6c0f|63597ead5cf338148abfbb41b54b09264a4e5ae4|
|Crop_Food_Packaging_Works_035.glb|7b8983f5b7d297c78a01a9c2cbc148874c61355e|0fedbeaa8b7992e22b9d2e2fba83b8ab25c1ac43|
|Crop_Food_Packaging_Works_035.blend|c745ddc4997457296c0a087ff01f4a81a7aeacba|d174e4799e116d9e51f2e89b3377b1ffaa247bb7|
|crop_food_packaging_works_035_manifest.json|6bdb7bdbef201f0922f2eac5d220eabda774a67d|4e032bf0548fa433e69a1b2a0aa145019a548eb3|
|Animal_Processing_Shelters_036.glb|7a1f4d4ca0eaf8490c612ee29ec058b3cbf8d37d|1f501812be019231a1de26a7b2fdded037d96029|
|Animal_Processing_Shelters_036.blend|491dc3d1f29d79c9704c773848e9125b07986981|c08d4b65c28e546b43403bd781a6cbe0571d1fe2|
|animal_processing_shelters_036_manifest.json|5fa045cf5b4ddc5016faa220d827361c6590269d|4bf8240c4d334ea2d84f8c6a7758e48dad257c2c|
|Animal_Preservation_Houses_037.glb|404b2c62d345323ed233cc3953328d6f781f127d|3984d7db46a7f62e950b0c74968ad18c9db9da93|
|Animal_Preservation_Houses_037.blend|61f49dce89b010765213e5788e9fd552f167460b|4a8e289781e8213f04ba20ec54793b0e40323560|
|animal_preservation_houses_037_manifest.json|19edd33751ce4c57fbf98fbc6ea5858f2a0d90c5|4add9e37475061c8c9d599d3d41c6459e5f1750a|
|Animal_Fat_Oil_Works_038.glb|8425794a9b86ba620d11aad02d918b9e320bbc33|434f4e931116a611ec8ce9c5061a0d200271f0e8|
|Animal_Fat_Oil_Works_038.blend|771a11f69ee92d1e34ad427261f79a89cc84ad82|3402454aaaf4003609707c8bfbbb6b010528a1c1|
|animal_fat_oil_works_038_manifest.json|40bc9966794bb8ff2412d5dc1d33c4af0b66dff0|ecb61c74b5a1360d2aa3e021dd6a5f840915d835|
|Animal_Protein_Processing_Works_039.glb|1c278d98ea78964ad9de1ec21b15553911beff4c|83b19a813546d7e5859a2296f61967587353bcdb|
|Animal_Protein_Processing_Works_039.blend|fe744fa38cf0f20fd866c1f0f235af8a634a4675|90cf1d5b87447de35fc3ea3890d1a51d9dfd38de|
|animal_protein_processing_works_039_manifest.json|74b03831ead3401fbb76cdae989508c68f4e7222|1f037640a32ea5375293468810ef10ed369193ec|
|Animal_Byproduct_Workshops_040.glb|aad478963ee34ce07c3369ee8b6f90a092a29d3c|7e447dc88080f9dc96245bcc078dfbf580d46abd|
|Animal_Byproduct_Workshops_040.blend|b1c4f743e3c8f6cf22b9f0a3403d0cfb9f66bd98|6c884a05c76b756d9206151e2d09ee60e95d1890|
|animal_byproduct_workshops_040_manifest.json|846459c4283f0c9d93b3ac827b1363592443302b|906f16e8dbcc9fdc4c4dcf4f0c02c2d5fc85407a|

The parent verified all 21 exact current old and replacement Git blob hashes against the repository tree before publication.
