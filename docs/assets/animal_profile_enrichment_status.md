# Source-specific animal and juvenile profile enrichment

This is a read-only UI/catalog metadata update. All existing visual IDs, name/category/era/search rows, authoritative animal species and lifecycle data, spawn rules, behavior code, animations, reproduction and stock accounting remain unchanged. No OriginAI integration, human actors, new auto-spawn rules, products, ownership rights or recipes are introduced.

## Exact scope

| Profile class | Records | Meaning |
|---|---:|---|
| FAU native real-wildlife visuals | 96 | All existing real-wildlife model IDs |
| PAN managed base visuals | 32 | Domestic/managed model appearances, including adult/young forms; receipt-bound admission only |
| PAN fictional native visuals | 24 | Explicit existing fictional terrain and domain gates |
| PAN natural pollinator proxies | 2 | Butterfly and bee colony; dry-land vegetation/temperature/moisture gates |
| PAN river-fish school proxy | 1 | Freshwater and depth gate |
| PAN wild-boar juvenile variant | 1 | Existing same-species seeded substitution / lifecycle variant, not an independent candidate |
| JUV dedicated age variants | 32 | Existing dedicated age art of corresponding adult biological species |
| **Total** | **188** | 156 base visual IDs, 144 biological species keys, 32 additional age visual references |

The audit snapshot is private main f5eacd5f87bc13e5bcf27c1398428179d20d2985. The actual 156 base + 32 juvenile binding files, all referenced local runtime GLB bytes, exact SHA-256 values and Git blob IDs were verified against the fixed repository tree. Source species records, lifecycle JSON, habitat rules, current ecology code and live observed-projection source were hash-checked. The dedicated validation documents all binary hashes and 188 changed IDs. Later legitimate animal-art revisions may update those historical binary hashes, but the stable source references in profile rows do not override authoritative runtime bindings.

## Player-visible improvements

- Actual source-specific exterior appearance descriptions distinguish representative real wildlife, domestic models, fictional forms, grouped colony/school proxies and dedicated juvenile shapes.
- The displayed **find** context now describes exact current native rules, including separate movement/domain gates, freshwater/coastal restrictions, real game temperature/elevation/moisture thresholds and specific depth thresholds. A suitable candidate never guarantees an admitted animal: seed selection and population budget still apply. The 24 fictional forms use actual province IDs and seed/domain constraints; they are not real species or scientific habitat estimates.
- The same wild-boar species owns PAN-000054. The current native cohort may select young art only after choosing an eligible adult wild boar; it does not appear as a separate candidate, nor a new biological species. Managed animals require the existing explicit validated admission receipt; no domestic materialization occurs in native wild cohorts. The adapter's domain/capacity checks are not a complete habitat/welfare system or a player purchase system.
- **Use** explains existing finite food/forage, water-domain, prey/carcass and ownership restrictions, distinguishing current game approximations from real-world diet. Owned animals consume limited receipt feed and do not independently prey on live wildlife. Broad aquatic food pools and insect/nectar role labels are game abstractions. No animal observation, placement or profile grants resources.
- Original real-species plan headings/old IDs (five-digit FAU source IDs, exact current normalized visual IDs preserved) are linked for 120 adult/young/boar-variant records. Proposed species-specialty behaviors are clearly identified as planning, not verified current implementation. Separate matched related husbandry-plan entries for 36 records retain original DOM IDs and intended adult services/products/shelter in text, explicitly non-authoritative and not current outputs; juvenile records do not gain adult work or inventory. Where exact planning identity was not established, no mapping is invented.
- Existing species maturity, lifespan, development, diet and lifecycle modes remain exact. All time values are in elapsed game days, not real-life waiting; source-anchored representative, provisional and fictional timing status remains explicit. Sterile mule lifecycle has no offspring. Dedicated age visual selection and marked adult fallback are preserved; a model ID/name cannot establish the live actor's biological sex, age or population.
- Only the 12 current exact mother-linked juvenile care models are described as having conditional nursing/play in the existing ecology (genuine birth linkage, living same-owner/same-species mother, safe conditions and finite reserves; no milk item generated). Remaining dedicated age models continue the existing general lifecycle/survival without claiming this specialized care feature.
- Actual observed age, life stage, activity, health and representative group count come from the live simulation projection, not from static profile descriptions. The profile remains a read-only encyclopedia; it does not create a living instance or change inventory/production.

## Verification

See animal_profile_enrichment_tests.log and animal_profile_enrichment_validation.json. The dedicated Godot check opens every updated profile and checks exact current identity, lifecycle data, source/managed context, all 123 native candidate IDs through the real native_candidates implementation under suitable explicit synthetic habitat inputs, no managed/direct wild-boar variant candidates, strict pollinator/river-school thresholds, exact juvenile lifecycle selection, care windows, live observed projection, no resource/recipe link or static spawn action and bounded three-shard cache.

Existing lifecycle/animal ecology/survival, mother-linked juvenile care, true age-model expansion, aquatic presentation, living view boundary and all profile/scene-reference regressions were run. This is not physical-phone FPS or scientific validation of the underlying representative animal biology.
