# Exact construction station expansion

This is a tested additive development slice, not complete utility/civilization simulation, and not asset creation. No OriginAI code is involved. All 49 previous construction definition rows and their original top-level catalog metadata are unchanged. The 46 new definitions use canonical station IDs from the expanded production catalog and checked private-repository exteriors.

| Measure | Verified |
|---|---:|
| Construction definitions | 95 |
| Prior rows preserved | 49 |
| New terrestrial definitions | 46 |
| Exact terrestrial recipe station types | 73 |
| Recipes with a matching terrestrial definition | 453 / 457 |
| New stations with explicit operation-service blockers | 28 |
| Recipes linked to these blocked new station types | 97 |
| New stations with manual/abstract recipe path | 18 |
| True off-world/sealed-environment definitions excluded | 4 |
| Existing canonical GLB packages | 30 |
| Selected runtime mesh roles | 451 |
| Source GLB bytes | 73,185,628 |

Station coverage is not recipe readiness, actual power supply, industrial throughput, researched technology, NPC labor or physical Android performance. The existing shared stock/crew model is an abstract game fixture. Root preview's actual earned technology/era authorization remains authoritative. In particular, power-dependent sawmills, kilns, industrial factories, modern labs, dairies, tanning/dye wastewater and water treatment cannot execute new station recipes without their modeled services. An operational exterior condition alone does not imply any of these systems exist; operation_blockers are checked by the construction recipe quote/start boundary and the restore validator, and exposed to UI.

## Canon and resource provenance

Each new row references the exact canonical building ID, checked GLB repository path, checked node names, source planning file, original source site requirement, terrain rule, exact abstract resource IDs, era plus technology prerequisites, finite stage labor and maintenance stock. SHA256 and Git blob SHA1 for selected packages are in the additive asset manifest. Site clearance is based on the actual largest applicable source mesh extent. PBL-000135 and PBL-000155 reuse checked R0/R1/R2 geometry with labeled proxy tint for unavailable frame/damage shapes, not additional art.

The source-specific construction materials and finite labor are game balancing, not real construction or industrial instructions. Earlier canonical source era takes precedence over a recipe's lower minimum era; Early modern is conservatively mapped to Industrial because the current era ladder lacks a separate Early modern stage. Exact source labor where provided is retained; compact sources without hours use footprint-based balancing. No station construction consumes its own supported recipe output, avoiding a direct bootstrap dependency.

The following exact stations retain their checked art and source identity but are not buildable on terrestrial terrain:
- BLD-001161 Orbital Fabrication Module and BLD-001181 Orbital Life Support Module require a proper engineered orbital site.
- BLD-001167 Vacuum Fabrication Module requires a verified sealed vacuum environment.
- BLD-001170 Closed Loop Fabrication Module requires an authoritative closed-loop environment.
The report records exact GLB identifiers, original planning source/site and blocker, without misleadingly presenting them as land buildings.

BLD-000661 and BLD-000662 are buildable only on dry ground within the existing world's accessible freshwater margin. This is a terrain check, not verification of river-versus-lake source type, potable water quality, actual hydraulic infrastructure, power, intake permissions or ecological water withdrawal; these remain operation blockers. Existing food/medical stock data are fictional game abstractions and not real safety or treatment procedures.

## Additive save compatibility

The existing 49 rows remain an exact prefix. Current catalog records explicit predecessor counts 49 and 91. Restore recomputes the exact predecessor fingerprint from the actual prefix and prior metadata, not an arbitrary hash allowlist, and verifies every saved building belonged to that predecessor. Any changed prior row invalidates the prior hash. Every existing stage/repair/job/escrow/footprint validation remains in place. The next save emits the current fingerprint. Production catalog compatibility remains its independently verified recipe-owner implementation.

Construction save v2 uses a canonical signed decimal string for world_seed, preserving the entire signed 64-bit range through JSON. The v1 reader accepts only finite integral legacy numeric values with abs ≤ 9007199254740991 and exact world identity; ambiguous large numeric seeds are rejected instead of rounded. Construction command and catalog schema remain version 1. No OriginAI, parent-world schema or canonical founder change is made here.

## Actual verification

Godot 4.8 Compatibility actual headless tests:
- Existing expanded construction regression: 599 checks, zero failures. All 30 canonical GLBs imported and all 451 exact authored roles located; all previous construction, ledger, site, presenter, UI and real geographic checks reran.
- Separate station expansion, compatibility and exact seed suite: 184 checks, zero failures. Constructed exact wheat mill with finite stage receipts, reserved 10 grain and delivered 8 flour +1 bran, with audited loss. Constructed electric sawmill and correctly blocked production pending electricity even with input and technology. Validated freshwater placement, blocked off-world IDs, restored new saves, migrated actual 49-definition/364-recipe legacy saves with equal continuation ledger, rejected changed predecessor rows and forged prior fingerprint with new definition IDs. Both full signed 64-bit seed extremes and safe/unsafe JSON legacy boundary passed.

No physical Android frame rate, device memory, actual industrial machinery, real water treatment quality or full NPC economy is claimed. Existing asset packages remain in their original private repository paths. Staging copies only checked manifest packs; no new primary assets or duplicate GitHub art binaries are added.
