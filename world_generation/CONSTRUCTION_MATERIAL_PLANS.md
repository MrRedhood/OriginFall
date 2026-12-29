# Explicit early construction material designs

Seven existing independent Stone Age building blueprints offer a simple player-selected material alternative. No new resource or building identity, visual pack, native OriginAI command, automatic conversion, global equivalence table, or removal of earlier construction recipes is introduced. Quantities are fictional abstract game stock, not real structural engineering instructions.

| Existing blueprint | Original first stage | Explicit local-cobble choice |
|---|---|---|
| Lean-to Branch Shelter (BLD-000001) | 6 river pebbles | 8 cobble units |
| Brushwood Dome Hut (BLD-000004) | 4 river pebbles | 5 cobble units |
| Herbal Drying House (BLD-000116) | 3 river pebbles | 4 cobble units |
| Timber Drying Shelter (BLD-000132) | 20 oak logs, 5 river pebbles | 20 oak logs, 6 cobble units |
| Primitive Wood Splitting Yard (BLD-000133) | 3 river pebbles | 4 cobble units |
| Raised Basket Cache (BLD-000021) | 8 oak branches, 2 river pebbles | 8 oak branches, 3 cobble units |
| Basket Weaving Hut (BLD-000118) | 4 river pebbles | 5 cobble units |

Only these seven exact original authored stage designs are recognized. Later stages, ordinary Stone Age technology gate, dimensions, labor hours, art, facility function, condition and repair recipe remain unchanged. The different quantities are game-balanced authored design assumptions. A cobble is never converted into a river pebble, and local supplies are not fabricated or credited simply because a player selects a different design. Generic substitutions and the fire hearth are expressly unsupported.

## Choice, quote and authority

The existing independent Build panel shows a Materials selector only for supported building IDs. It defaults to the existing original design, and selecting an alternative shows its exact stage and total material quantities and available/missing stock. Explicit choice invalidates the prior reviewed site and caution ticket. The normal authoritative placement command validates the named plan and remains subject to the original site, footprint, technology and crew checks. No user-specified material amount can overwrite the authored requirements.

Planning is allowed to wait for actual materials as before. The selected plan is fixed at placement; there is no change-plan command or automatic fallback to the other material. A project with missing chosen cobble waits for cobble even when other materials are owned. The ordinary reservation, consumption, cancellation/refund, project-progress and management-shortage paths use the exact same selected material requirements. A canceled partial stage refunds only its actual unconsumed reserved materials, once; consumed stages remain consumed. The existing visual building identity does not change.

## Project supplies

Open Projects and scroll below the crew controls to see current and future shortages across all active sites, including requested repairs. The list puts current blockers first. It sums unreserved stage requirements across projects before subtracting available inventory once per material. Future needs include the current stage. Reserved stages, completed work, canceled projects and prospective production outputs do not contribute to the calculation. Local basket contents remain separate until withdrawn.

Select a material to see its catalog source and acquisition method. Find in World guide opens its existing resource entry even at zero stock. The list is informational and never creates stock, places orders or sends workers. A partially processed day withholds estimates.

## Persistence

The standard construction catalog and its fingerprint are unchanged. Old construction save schemas 1–3 remain supported, and the ordinary default design continues writing the exact existing nested schema3 record structure. Only if an actual record has an explicit alternative is nested construction schema4 written, with the pinned `early_cobble_anchors_v1` policy and the immutable valid named design on that record. The existing top-level independent save envelope and production/inventory schemas do not change.

Detached restore rejects unknown or incompatible material selections, arbitrary quantity substitutions, new choices concealed by a legacy nested schema, incorrect policy or inconsistent exact stage receipts. The selected requirements are validated against the original specific stage contract; if future authored stage semantics change, a future explicit migration would be needed instead of silent substitution. Standard records continue using original exact requirements. Existing route orientation rules remain supported in schema4.

## Verification

The actual Godot gameplay test uses a real seeded independent world, original player Build panel/preview dispatch, actual finite material stock and existing construction authority. Actual host test passed 168/168 checks, game day23, five historical construction records (including canceled plans), 30 genuine external receipts, actual finite cobble source SITE:1234567:25217481:98113946:cobble. The test verifies ordinary schema3 save/read shape; explicit original and alternate player quote; stale material-review refusal; missing chosen cobble blocking without debiting branches; exact partial alternative escrow; safe cancellation/refund once; immutable alternative recipe after placement and after completed escrow; invalid or forged material choice, policy, legacy downgrade, and wrong-stage restoration rejection. Both actual existing structures were completed with the different exact cobble requirements, and an existing weaving recipe operated as before. Final actual inventory held two cobble and seven river-pebble units, with original catalog fingerprint and art identities unchanged. Original construction599/599, site clarity32/32, cardinal orientation66/66, recipe workflow1,084/1,084 and actual save recovery55/55 also passed. The isolated test used the same current 522 catalog; no new recipes or resource definitions were added. No physical Android runtime performance claim is made by the host test.
