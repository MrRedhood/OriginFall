# V2 supplemental flora revision 9

A new explicit generation revision for newly started **1,500 × 1,500 km V2
virtual worlds**. The spherical and V1 worlds retain the preceding generation
contract. Existing V2 saves use the recorded exact flora revision and prior
mapping; no existing saved plant, species, stock, or receipt is reinterpreted.

The new sparse 9% candidate pass evaluates only dry terrestrial 16m grid
cells left empty by all prior generation passes. It reuses original archived
authored PLT assets and exact existing lifecycle profiles; no new pack or
per-tile entity system is introduced. Automatic ecology admission places new
candidates after all previously supported candidates, within existing bounds.

| Exact existing visual | Finite mapped raw stock | Representative habitat gate |
|---|---|---|
| PLT-000023 guava | guava | Warm tropical woodland / savanna |
| PLT-000048 watercress | watercress | Moist dry freshwater bank ≤12m, never submerged |
| PLT-000050 purslane | purslane | Warm drained meadow / woodland |
| PLT-000051 lambsquarters | lambsquarters | Fertile temperate meadow / woodland edge |
| PLT-000166 cork oak | cork_oak_acorn | Mild warm woodland; raw acorn only, not cork stripping |
| PLT-000170 sandalwood | sandalwood_heartwood | Seasonal tropical woodland |
| PLT-000194 coast redwood | coast_redwood_log | Moist coastal forest soil, not beach |
| PLT-000197 alder | alder_log | Moist alluvial woodland within 96m of freshwater |
| PLT-000198 aspen | aspen_log | Cool temperate / boreal woodland |
| PLT-000202 neem | neem_tree_log | Warm dry tropical woodland |

Habitat temperature, soil, elevation, moisture and fertility bounds are
conservative **game envelopes**, not calibrated botanical ranges. The winter
bound incorporates V2's deterministic seasonal amplitude and maximum weather
perturbation. Exact life-cycle profiles are unchanged, and the model does
not simulate sandalwood host interactions, human ingestion, food preparation,
safe watercress sourcing for real-world consumption, cork bark stripping,
or unimplemented organs. The stock lane represents finite abstract raw game
units. Existing felling, regrowth, seed reserve, occupation, access and
production ledger validation remain authoritative.

Five of the ten assets use already-existing raw gather bindings. Five new
exact lanes are recorded in `data/gather_bindings_rev9.json` with its
immutable parent digest, not inserted into historic mapping files.

## Verification

- `verify_v2_flora_revision9.gd`: **3,151 checks passed**. V2 seed 20261230:
  all ten actual species discovered and collected, 2,518 original revision-8
  rows bit-identical, 261 new rows each checked as formerly empty and
  habitat-qualified. Exact biological depletion and day-one recovery without
  automatic player stock; real felling; save/reload on day one; old and new
  worlds reject cross-revision state.
- A genuine revision-8 V2 source was collected; normalized canonical
  snapshot hash before and after reload was identical:
  `e7616b8c5aefc705b38cec89449ee15d1dcde9c0c5a563792d01811ffbdc2358`.
  Godot JSON reads numbers as float variants, so the hash normalizes both
  snapshots through JSON; incidental raw int/float tags are not asserted
  to be lexically identical.
- `verify_flora_profile_truth.gd`: **2,516 checks passed**, 102 wild
  habitat/biological growth identities and 69 with finite current gather
  routes (80 current actions), rather than only 92/59/70 before this cohort.
- Historical flora-8 generation hash remains
  `ce72f7d0e3809b5cb37f863c02c3c3bc8d54b28c8203b6761bc9fde0df3b6f1e`;
  historical gather binding digest is
  `de4a70c9699149fd8fab6e76aa5b12e7980c8c676359f897afe5299d55603a34`.
  Revision-9 resource mapping digest is
  `db9fc46a031ad6fad50e7c80ec5ea716cae594550e5c4924151d65c4eff0c67c`.
- No physical Android FPS or memory target has been verified by these
  headless Linux tests. The remaining natural profile audit explicitly
  separates wild growth, field-growth proxy visualization, unspawned aquatic
  candidates, catalog-only flora and geological/resource visual references.
