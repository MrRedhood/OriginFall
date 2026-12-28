# Additive close livestock inspection

The existing optional close-wildlife presentation gate now accepts exactly three additional approved adult model IDs, using unchanged original baseline packs and all existing simulation/animation policies:

| Existing adult model | Exact optional mesh | Triangles | GLB SHA-256 |
|---|---|---:|---|
| PAN-000026 Cattle | PAN-000026_R0C | 7,494 | 493af5330a1b0fc8ff16bea211c479cabff865d2810954ca8672d38c3343f592 |
| PAN-000051 Sheep | PAN-000051_R0C | 8,360 | 608708f7355f568bd48b170ed6fa306541bb6e9086374715442ae8c49e2ecd5f |
| PAN-000052 Domestic Goat | PAN-000052_R0C | 8,360 | cc25dd6a475897b1ac3356b928f611252f85a73baab331833a550bf6818222d8 |

Six approved optional close models total (the original deer, boar, rabbit unchanged). Only one actual selected living adult may use R0C, with explicit requested/effective Detail, existing near actor, visible profile card, and existing distance/zoom gates. Startup, normal strategic views, young/dead/far individuals, or lowered quality never eagerly request an optional model. The same existing regular R0/R1 asset packs, population, ecology, action resolution, animation clips and authored fallbacks remain unchanged. These are additional close-only visual tiers, not new species, primary assets, husbandry mechanics or player stock.

Actual host Godot 4.8 staged imports of exact GLBs and baseline ordinary packs: **132/132** livestock presenter checks, including actual sampled 25-bone walk motion on every close asset; all 8 existing living action/clip/source mappings matched ordinary vs R0C; async races, cancellation, deselection, far/juvenile/dead exclusion, zero eager close requests and one resident close rig. Original wildlife regression **57/57**. Separate QA-only actual seeded-world fixture **29/29**: existing validated managed admission boundary admitted one cattle under explicit test receipt (not a canonical gameplay stock acquisition); actual published actor M:20261227:1 was ray-selected and opened in profile. Selected high Detail loaded exact R0C; quality/zoom/profile/map exits released it, paused ecology and projection unchanged. State hash `46ca229a6b892a264787697eb8da04eaead4772a00960a537a27f86227aab554`; first host load observed 252 ms, not an Android performance claim. Actual renderer-specific ETC2/visual checks are in the corresponding art QA manifest. No physical Android performance claim.

Tests: `character_qa/verify_close_livestock_runtime.gd`, `character_qa/verify_close_livestock_scene.gd`, existing `character_qa/verify_close_wildlife_runtime.gd`.
