# Verified cyclic citizen presentation clips

Original exact Godot 4.8 actor-local presentation reproduced four one-shot failures: Om R0 and R1 idle and walk both had default loop mode NONE, length 1.0416666 seconds and stopped when advanced 1.2 cycles. This caused the already-authored cyclic movement or breathing animation to freeze, independent of the authoritative NPC simulation.

The presenter now tests the **actor-local duplicated animation** after track pruning and path rebasing. Only the existing recognized idle, walk and infant-rest clip names qualify. Supported transform tracks must have nonempty finite keys, matching first/last transforms, and equivalent normalized quaternion orientation (including opposite signs). A clip with an unknown name, nonmatching endpoint, empty track or unsupported event/method track is not newly enabled for looping. This ensures newly introduced one-shot/event clips do not silently repeat. The original pack-owned animation resource is not mutated. No native NPC movement, names, age, physiology, task authority or asset ID is added or changed. No additional geometry, images, clips or pack residency are added.

## Verified evidence

- Independently read 352 distinct registered clip/pack combinations from the actual raw GLBs, 18,864 actual transform channels. Maximum component discrepancy of authored first/last endpoint was 4.408649326e-18.
- Real Godot 4.8 runtime: 6,216 assertions passed across 276 actual rendered tiers, 464 actor-tier clip instances (352 distinct package clips), including eight infant resting/breathing clips. Each checked clip physically advanced to a different bone pose, completed one and two more cycles without stopping, and repeated the expected bone pose. 40 static tiers remained static. Imported shared source resources remained unchanged. Seven explicit positive/negative cycle guards passed.
- Original citizen render and identity regression: 2,572/2,572 across 138 existing appearance archetypes, 68 groups, 276 tiers, 464 sampled clips; 21/21 active render-budget assertions.
- Host import used exact source-matching previously imported 68 unchanged GLBs (SHA256 and Godot source MD5 checked), 239 embedded texture files, and fresh imports for five body-refined founder packs. This is a native Godot application test, not an Android frame-rate or physical-phone test.

Run the raw endpoint verifier from `assets/authoring/citizens/verify_citizen_motion_endpoints.py <repo-root>`. After the normal exact citizen asset staging and actual Godot import, run the actual regression at `world_generation/character_qa/verify_citizen_motion_cycles.gd` using the project's existing headless test procedure. That test exercises current registry clips and fails if an actor can no longer continue beyond two cycles.
