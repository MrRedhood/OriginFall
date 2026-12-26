# OriginFall — Hereditary Personality, Traits and Behavior System

Status: planning only. Applies to humans and all 14 other sapient species. Does not change the five founders' names, ages, or the extinction-only game-over rule.

## Core model
Every person has (1) inherited predispositions, (2) developing personality, (3) learned skills, (4) acquired memories and habits, and (5) current emotional state. Predispositions influence probabilities, never dictate fate. Two siblings may differ substantially. Non-biological caregivers influence upbringing but do not transmit DNA.

## Inheritable personality dimensions
Store continuous 0–100 tendencies for curiosity, sociability, caution/risk appetite, empathy, patience, discipline, emotional reactivity, resilience, creativity, independence, cooperation, trust, ambition, openness to novelty, and affection expression. Scores are internal simulation parameters, not moral rankings. Traits can change gradually through experience, maturation and relationships.

## Other inheritable traits
- Appearance: height potential, proportions, facial morphology, hair, pigmentation, species-specific features.
- Physiology: stamina potential, metabolism, sensory acuity, sleep pattern, aging tendencies and species-appropriate biological constraints.
- Aptitudes: spatial reasoning, motor coordination, memory tendencies, language aptitude, pattern recognition, music sensitivity; no inherited profession or automatic expertise.
- Temperament: sensitivity to novelty, activity level, stress responsiveness and attention style.
- Preferences: soft predispositions for social environments, activities and aesthetic choices, modifiable by experience.

## Inheritance and development algorithm
1. Generate a persistent genome from two biological parents, using many loci per complex trait, recombination and bounded mutation.
2. Calculate polygenic predispositions with family resemblance and variation; never clone a parent by averaging traits alone.
3. Apply species-specific maturation curves and individual developmental variance.
4. Update expressed personality with caregiver relationships, peers, education, nutrition, safety, culture, opportunities, major events and age.
5. Build learned skills only through practice, teaching and experience.
6. Save genome seed, expressed trait values, major memories and lineage references persistently.
7. Keep adult body-shape and attractiveness variation separate from personality, worth, fertility, consent or capability. Apply age-appropriate morphology for minors.

## Personality-to-behavior simulation
Traits influence weighted choices in exploration, cooperation, dispute handling, work preferences, education, romance, parenting, leadership and risk responses. Current needs, context, values and consent override predisposition-based suggestions. No trait guarantees loyalty, love, aggression or reproductive decisions.

## Love, partnership and reproduction
Romantic attraction and mutual love emerge from reciprocal interactions, compatibility, values, trust and personal agency. Parenthood requires mutual consent, adult status, reproductive compatibility/capacity and a successful birth. In OriginFall's fictional rule, mutual romantic love is necessary for reproduction, but does not guarantee a baby. A character can remain single or child-free. Never predetermine founder couples.

## Families and generations
Show family trees, inherited similarities, diverging sibling personalities, mentorship, adoptive caregiving, family traditions, lineage histories, and generational cultural change. The initial five-human genetic bottleneck requires a clearly fictional world-specific diversity mechanism; it must be separately specified rather than presented as realistic population genetics.

## All 15 sapient species
Use the same underlying model with species-specific genome templates, lifespans, developmental stages, social structures, sensory systems and reproductive rules. Avoid simply copying human traits to nonhuman species: express species-relevant analogues and cultural interpretations. Cross-species genetic inheritance is disabled unless independently designed.

## Android performance
Persist small numeric trait vectors and genome seeds, not unique full meshes per person. Near-camera NPCs use detailed decision-making; distant populations use event-driven or statistical updates. Cache derived appearance and behavior; update personality on meaningful events rather than every frame. Reuse optimized rigs, LODs, material variants and blendshapes.

## Founder examples (illustrative predispositions, not fixed descendants)
- Om: curiosity, inventiveness, risk-taking; may pass related tendencies but descendants need not be adventurous.
- Mira: compassion, discipline, vigilance; descendants can be carefree or independent.
- Ananya: curiosity, expressiveness, persistence; descendants may favor other pursuits.
- Kavya: analytical habits, independence, precision; engineering knowledge is learned, not inherited.
- Ishita: patience, empathy, social perceptiveness; descendants may have contrasting temperaments.

## Canon invariants
The five founders are Om (18), Mira (28), Ananya (23), Kavya (25), Ishita (30). At Year 32, when Om reaches 50, all five die simultaneously and become Worldbound; the Great Renewal doubles original resource capacity and enables continual replenishment. Worldbound spirits do not count as living humans. Game over occurs **only when the living human population is zero**; no reproduction in a generation is not itself game over.

## Further design tasks (not implementation)
Define species trait distributions, gene-locus representation, mutation bounds, childhood milestones, cultural influence weights, relationship decision policies, interface for family resemblance and personality evolution, and simulation tests for diversity and performance.
