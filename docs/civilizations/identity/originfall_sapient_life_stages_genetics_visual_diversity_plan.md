# OriginFall — Sapient Life Stages, Genetics & Visual Diversity

Status: planning only. Scope: humans plus 14 previously established intelligent species. Android-first, exterior-visible characters, no indoor traversal.

## Canon
Five founders: Om (male, 18), Mira (28), Ananya (23), Kavya (25), Ishita (30). Love and mutual consent required for human reproduction. At Year 32, when Om turns 50, all five undergo the Great Ascension; living humans, not spirits, count toward extinction. Game over only at zero living humans. All five founder appearances are unique; later descendants are procedurally diverse.

## 1. Growth and aging
Use continuous normalized biological age and a species-specific growth curve, not sudden model swaps. Stages: newborn, infant, toddler, child, preteen, adolescent, young adult, mature adult, middle-aged, elder. Birth, childhood, adolescence and adulthood must have distinct proportions, locomotion, expressions, voices and social roles. Puberty-related anatomy is never sexualized; sexual secondary characteristics are only emphasized in adult models. Some species hatch, undergo metamorphosis or develop feathers, gills, scales, symbiotic traits, etc.; not every species follows human childhood stages. Each species defines lifespan distribution, growth rate, reproductive maturity, aging curve, fertility windows and elder capabilities. Chronological age is not the same as biological maturity.

## 2. Procedural human appearance
Independent-but-correlated genotype-derived axes: stature, limb ratios, shoulder breadth, torso length, skeletal frame, muscle distribution, adiposity, body-fat distribution, bust volume for adult female bodies, hips, glutes, waist, abdominal volume, neck, hands, feet, posture, skin undertone, pigmentation, hair density/texture/color, eye color, facial proportions (jaw, cheeks, nose, brows, eyes, lips, ears, forehead), facial hair, voice, gait, handedness. Shape parameters must be anatomically constrained, not independently randomized to implausible extremes. Body size and proportions vary across very slim, slim, average, athletic, muscular, stocky, chubby and heavyset. Age, pregnancy, nutrition, activity and health modify presentation over time. Distinguish inherited genotype from changing phenotype. Natural asymmetry, birthmarks, freckles, scars, wrinkles, sun exposure and personal grooming add identity. Attractiveness is a culturally and individually perceived trait, never a universal beauty stat. Adult bust and glute variation is anatomical, not an automatic personality or fertility indicator.

## 3. Identity and variation rules
Persistent character ID, hereditary seed, parent IDs, genotype vector, developmental curve, phenotype modifiers, style preferences, personality traits, life memories, voice identity and animation profile. Deterministic generation from world seed + character ID; appearance never rerolls on chunk reload. Within a visible settlement, use similarity checks on face/body/hair/clothing to avoid lookalike clusters; twins can intentionally resemble each other. Family members share some features without becoming clones. Don't create unlimited meshes: use a small set of shared species-specific skeletal rigs, blend shapes, texture masks, modular hair/clothing and instanced accessories. Distinctive silhouettes at distance matter more than tiny facial details.

## 4. Other sapient species
SPC-000001 Homo sapiens: human morphology, continuous aging.
SPC-000002 Neanderthal-inspired hominin: robust skeletal features, varied body proportions, individualized faces.
SPC-000003 Denisovan-inspired hominin: speculative morphology; avoid claiming scientifically certain appearance.
SPC-000004 Homo erectus-inspired hominin: speculative reconstruction, individualized features.
SPC-000005 Homo floresiensis-inspired hominin: smaller stature, adult vs juvenile proportions.
SPC-000006 Sylvan: forest-adapted body/skin/hair traits, distinct maturation and aging.
SPC-000007 Stonekin: dense frames, mineral-pattern skin, slow physical maturation.
SPC-000008 Marshborn: wetland-adapted features, skin and locomotion variants.
SPC-000009 Tidefolk: coastal/aquatic adaptations, age-specific swimming development.
SPC-000010 Dunewalkers: desert adaptations, pigmentation and thermoregulation variants.
SPC-000011 Frostbound: cold adaptations, body-shape and insulation variants.
SPC-000012 Aerie: feather pattern inheritance, egg/hatchling stages, juvenile wing development; gliding/flight capability constrained by anatomy.
SPC-000013 Noctari: low-light adaptations, sensory growth and elder changes.
SPC-000014 Verdant Mycari: live-born sapients with symbiotic fungi; fungal spores are not their reproductive mechanism; symbiosis changes over life.
SPC-000015 Astral Nomads: low-/variable-gravity adaptations, age and gravity-dependent physique.
Each species gets distinct face morphs, skeleton/rig family, silhouette range, sex- and individual-level variation where biologically appropriate, age texture sets, movement sets, vocal identity, clothing conventions, fertility rules, family resemblance, cultural beauty preferences and disability/accessibility representation. No universal human template stretched across all species. Cross-species hybridization off by default.

## 5. Reproduction and relationships
Only consenting, reproductively mature adults in mutual romantic love can intentionally conceive under the established human rule. Attraction, romance, partnership, marriage, fertility and parenthood are separate systems; love does not guarantee conception, and no character is forced to reproduce. Nonhuman species have their own biologically appropriate mating and social systems; define explicitly rather than applying human rules blindly. Pregnancy/gestation or egg incubation, childbirth/hatching, care, family bonds, adoption and mentorship affect the world. Child development is nonsexual. Genetic relatedness, population health and inherited disorders are tracked without stigmatizing individuals.

## 6. Five-founder bottleneck
Five founders are insufficient for a healthy realistic long-term human gene pool. Proposed fiction: OriginFall's ambient biofield introduces controlled de novo allelic diversity in embryos and corrects harmful recessive combinations without changing parentage or eliminating family resemblance. This is a worldbuilding mechanism, not real genetics. Make it discoverable gradually; it does not create additional founding humans. Reproduction still requires mutual love and adult consent. This protects long-term play while preserving the exact five-founder premise.

## 7. Personality and individualization
Inheritable tendencies are weak influences, not destiny. Temperament, openness, sociability, caution, curiosity, empathy, persistence, humor, ambitions, fears, habits, preferences and learned skills evolve with upbringing, culture, experiences and relationships. Clothing, hairstyle, posture, voice, gait, gestures, facial expression, scars, equipment and profession create recognizable individuals. Beauty and attractiveness are subjective; don't equate body size with personality or moral worth.

## 8. Android implementation plan
Near camera: full shared rig, GPU skinning if budget permits, blendshape/texture-driven facial/body detail. Mid distance: reduced bones, fewer morph channels, simplified clothing and animation. Far distance: impostors/billboards or aggregated crowd agents; distant simulated populations remain statistical until streamed in. Cache deterministic appearance recipes and bake meshes/material combinations only for active entities. Atlas materials, limit draw calls, pool NPCs, avoid unique textures for every character. Target memory and frame time by profiling low-end Android 7+ devices with 3 GB RAM; no unsupported FPS guarantee. Exterior-only settlement simulation.

## 9. Asset production checklist
Per species: reference anatomy sheet; newborn/juvenile/adult/elder silhouettes; rig/animation family; face morph library; body morph constraints; skin/fur/scale/feather materials; hair/crest/horn variants; adult dimorphism where relevant; pregnancy/incubation variations where relevant; injury/scar/aging masks; clothing and accessory fit rules; voice sets; LODs; test crowd with 100+ generated individuals; sibling and multi-generation family tests; deterministic save/load tests; performance budgets.

## 10. Acceptance criteria
- 100 randomly generated adults in one settlement are visibly distinguishable at gameplay camera distance.
- Siblings have detectable but non-identical family resemblance.
- Each species' child, teen, adult and elder silhouettes are age-appropriate and distinct.
- Character appearances persist through saving, streaming and aging.
- Adult anatomy diversity includes broad weight, stature, muscularity and body proportions without sexualizing minors.
- No character is forced into romance or reproduction.
- Human extinction triggers game over only when living human count reaches zero.
- Character rendering fits measured Android performance budgets.
