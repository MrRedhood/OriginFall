# AG-A02 / A05 — Runtime reconciliation, 2027-01-01 IST

**Verified committed source:** `63038acf1770bda65e8b51ed5fcd5d1f965b2874`. Its `world_generation/` tree `36f364f5a9c58cc4115d1e4d9b53227d3ff4f353` is byte-identical to the isolated tested `eb62e99` candidate (`git diff --quiet ... -- world_generation`). Subsequent uncommitted runtime changes are not covered by this snapshot.

**Fresh Godot 4.8 compiler evidence:** two independent invocations of `verify_city_playability.gd -- --write-report`, each **13,691 checks, 0 failures**; both generated full reports are byte identical. Checked-in compact ledger SHA-256 `c802f0d88530697b289199eac9998a0aa8b228f321dfec091a227469cc05ca5e`; full report SHA-256 `d522693399b78298a7ba490abb399839c978bb45d8d18cdb215c1c98b524079b`. All five per-domain digests reproduce independently. Runtime source-input fingerprint `88f3acb154ba3a7c6e223b4f11a288f2184b7b0f96f29c320e6cd93d2d36d9da` (374 source inputs). The material visual resolver retrieved from the same Git revision hashes to `a05503acb5a89bf1dc9d82c1b0ecfd100d3fa551fbb98ccbeaf407efb12b7418`; visual file-presence checks otherwise reflect the sparse checkout, not archive completeness.

## A02: registrations are not functional buildings

| Actual V2 domain | Conditional playable | Reference-only |
|---|---:|---:|
| Building plans | 857 | 1507 |
| Recipes | 761 | 94 |
| Resources | 868 | 1715 |
| Research families | 88 | 5 |
| Technology tokens | 33 | 9 |

4,275 registered visual identities are classified separately: **851** playable building visuals, **1507** reference-only building visuals, **401** other visuals linked to at least one playable stock resource (not themselves certified playable), **133** linked to reference/unclassified stock, **448** living-registration-only and **935** outside the runtime classification domains. Six additional gameplay-only building IDs `BLD-920001`, `BLD-920010`, `BLD-930001`–`BLD-930004` explain the difference between 851 registered playable-building visuals and 857 functional plans. Historical `executable_witnessed` was a static registry/definition/workstation label, not evidence of current runtime effects.

## A05: five historical material concerns are no longer current stage blockers

All five are in the current playable domain, have exact runtime effects and no unwitnessed stage materials. Their contested input routes are finite external imports rather than domestic production.

| Plan | Runtime effect | Contested construction-stage input |
|---|---|---:|
| `LGT-000011` | Fuelled outdoor lighting | 2 cast bronze |
| `LGT-000019` | Fuelled outdoor lighting | 1 cast bronze |
| `LGT-000022` | Fuelled outdoor lighting | 2 cast bronze |
| `BLD-000928` | Research-speed bonus | 18 aluminum ingot |
| `BLD-000929` | Research-speed bonus | 18 aluminum ingot |

| Finite import | Initial offer | Stage units, one of each current playable plan | Commissioning units, one of each | Remaining theoretical initial allotment |
|---|---:|---:|---:|---:|
| cast_bronze | 12 | 5 | 0 | 7 |
| aluminum_ingot | 48 | 36 | 0 | 12 |
| solar_cell | 8 | 0 | 8 | 0 |
| transformer_core | 2 | 0 | 2 | 0 |
| insulated_cable | 64 | 0 | 37 max | 27 min |
| electric_motor | 1 | 0 | 1 | 0 |

All six have **zero executable domestic recipe producers** and exactly the finite external trade source. The first two require `currency_metal` (Bronze Age) and `currency_digital` (Modern), respectively. Four electrical imports require Modern, `currency_digital` and `family_8_industry`. The shared eligible endpoints are `PBL-000148`, `BLD-000030`, `BLD-000761`; the offer does not multiply across endpoints. Actual player stock, prices, research, construction and operational requirements still apply. Commissioning is separate from stage bills: `BLD-000718` requires eight solar cells, `PBL-000181` two cores and distance-priced cable (37 maximum direct-route estimate), `BLD-000139` one motor. None implies a general self-sufficient electrical or metal supply chain.

## Real remaining gaps

- **0** current playable plans have unwitnessed construction-stage material routes. **5** reference-only plans retain gaps: `BLD-000221` refined copper, `BLD-000223` copper ingot, `BLD-000225` and `BLD-000234` bronze ingot, `BLD-000298` gypsum rock. Do not count them as operational construction blockers.
- **234** playable resources lack an abstract source-chain witness; **325** playable recipes lack an abstract input-chain witness. In total **634** resource IDs have abstract source-chain witnesses, which include finite imports and do not prove quantities or complete domestic self-sufficiency.
- Bronze domestic closure still needs raw copper/tin and real refinery/furnace routes. Exact malachite and cassiterite concentrate sorting recipes are executable but both lack an upstream abstract witness; refined copper, copper ingot, tin ingot, bronze ingot and raw ore IDs are reference-only. Aluminum remains import-only: bauxite and space-grade aluminum panel are reference-only, with no executable domestic aluminum ingot producer.
- Botanical addendum: **one visual-form candidate, zero specifically named species profiles, zero exact living harvest lanes (0/7), all seven exact logs reference-only**. `PLT-000155` is named generic Pine, with a `scots_pine` model form and actual `pine_log` wood lane, not a verified Scots pine identity or `scots_pine_log` harvest. Other six target logs have no visual-form candidate in that audit. All seven exact-log `BLD-000139` powered plank recipes remain reference-only. Do not substitute generic oak/pine stock or promote artwork form labels into taxonomy.

## Audit enhancement and reproducibility

The new tools retain the original six historical artifacts byte-for-byte and emit separate `runtime_reconciled_*` outputs. They reject stale ID sets, duplicate/overlapping IDs, full and per-domain digest mismatches, contradictory runtime effects, and stale output/source fingerprints. Compact-only mode explicitly withholds material provenance. The botanical report distinguishes visual form, specific profile naming, exact wood binding, and runtime source witness. **25 audit tests passed** (A01 6, A02 3, A05 material 4, botanical 2, shared evidence 10), including deliberate invalid evidence. All three current reports were generated and checked against the independent second full report with identical results. No game/runtime file, asset, catalog or historical audit artifact was modified by this audit pass. See `antigravity/RUNTIME_AUDIT_CONTRACT.md` for the proposed CI acceptance lane; AG-A07 and A09 are outside this scope.
