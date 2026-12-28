# Revision 8: exact seasonal seed stock and finite herb cultivation
Independent OriginFall only. This explicit immutable flora/gather access revision adds **no geographical species, primary models, duplicated seed IDs or new production recipes**. Physical seed terrain, terrestrial vegetation and floating freshwater sources remain the exact revision-7 arrangement. Existing revisions 0–7, source identities, gather digests and saved inventories retain their previous behavior; new generated worlds may use revision 8. No automatic old-world migration.

## Direct mature source access
| Existing natural source | Existing exact distinct seed resource | Existing separate leaf resource |
|---|---|---|
| PLT-000042 Nettle leaf (generic nettle form) | nettle_seed | nettle_leaf |
| PLT-000061 Plantain leaf (herb, not banana) | plantain_herb_seed | plantain_leaf |

The generic Nettle source is not separately aliased to stinging_nettle_seed. Seeds and leaves are separate biological stock organs; collecting one does not also grant the other. The existing authoritative seed bank has a maximum of 3 units; the existing mature seed scheduling interval is 100 in-game days for these profiles, with a viable growth check, not a guaranteed 100-day stock grant. A depleted seed bank can limit local natural regeneration. Initial/procedural and later seed stock remain owned by the plant until an exact transactional player credit.

Require actual mature viable plant with positive finite seed bank, reached through existing local gather access. Collection only during suitable local warm summer/autumn or wet season, sufficient daylight/moisture, no freezing, severe dryness, or storms; these game-balanced envelopes are deliberately not real-world botanical collection instructions. Old leaf-gather access remains unchanged. Save validation checks exact season against deterministic historical weather, finite cumulative chronological seed upper bounds and per-day bank capacity, original mapping, receipt order, source generation and existing production conservation. No historical claims about specific undocumented individual seed anatomy.

Elderberry fruit contains seed-bearing material; no additional direct elderberry_seed gather lane is introduced here because it would risk duplicate fruit/seed yield. Owned raw fruit processing is a separate reviewed recipe-owner task. Other named seed resources not exactly mapped to viable generated sources and Neolithic cultivated-only seeds remain unavailable through this lane.

## Exact owned seed crop use
| New local trial | Exact debit (one owned unit) | Existing growth in suitable game days | Exact first crop | Collection window |
|---|---|---:|---|---:|
| Nettle plot | nettle_seed | 100 (germination 10) | nettle_leaf × 12 | 30 days |
| Herb plantain plot | plantain_herb_seed | 100 (germination 10) | plantain_leaf × 12 | 30 days |

The new crop menu uses exact seed stock, not raw harvested leaves or automatic seed grants. Site must satisfy the established native regional habitat and actual fertility, clear dry stable ground and suitable planting weather. Daily climate checks remain budgeted and weather/season dependent. The existing active plot/history bounds apply, first crop only, and unripe attempts expire at 730 game days. No crop seed multiplication, medical preparation, repeat harvest, artificial farming output, or new irrigation semantics. Hand irrigation remains the separately verified berry-only trial. Existing hazel and berry rows keep their precise historic input/output and timing.

Original imported nettle seedling/mature art (Wild_Herbs_Flora_005.glb) and herb plantain art (Botanical_Herbs_Flora_006.glb) are reused with progress-driven growth. New seed crop nested schema 4 records an explicit exact_herb_seed_suitable_days_v1 policy; when seed rows are absent, prior schemas 1–3 remain the exact formats. Existing irrigation receipts can coexist without replacement; original production inventory and plant source remain authoritative.

## Actual verification and known limits
- Contract8: ce72f7d0e3809b5cb37f863c02c3c3bc8d54b28c8203b6761bc9fde0df3b6f1e. Gather digest8: de4a70c9699149fd8fab6e76aa5b12e7980c8c676359f897afe5299d55603a34. Revision7 contract/digest preserved.
- Actual signed seeds 1234567 and -987654321 preserve existing terrestrial and floating source rows (1,652 compared). Actual seed1234567 Nettle source PLANT:1234567:43242792:19989456 and Herb plantain source PLANT:1234567:43242798:19989473 first eligible seed season game day140. Exact owned seed crops sow day140, reach actual 100 suitable growth days on day240, each returns 12 existing leaves once. Direct leaf stock and seed stock conserved; natural finite seed recovery does not grant inventory automatically. Final genuine source/crop test left 24 leaves and 1 seed of each type after initial collection, seed debit and single crop harvest.
- Existing genuine revision7 progressed irrigation save restored using its old mapping and exact water ledger; revision8 did not reinterpret it.
- Actual loaded-world UI verified distinct leaf/seed actions, finite stock and exact seed crop debit, observed seed-bank/season guidance, actual original seedling projection at germination day10, no instant leaf yield. The tiny actual streamed mesh was selected via the profile helper when headless camera-ray selection was unavailable; not physical touchscreen acceptance.
- Exact distinct stock prop/icon assets for nettle_seed and plantain_herb_seed are genuinely pending (source and lifecycle meshes already exist). Request separate modest named seed-stock art via the active creation queue, not an unrelated species alias, and assign new primary art IDs only after Blender-lane duplicate review and QA. No checked asset count increase from this code.
- Host QA only. No claim of physical Android FPS or all agriculture systems completed.
