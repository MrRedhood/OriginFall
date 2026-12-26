# OriginFall — Canonical Reproduction, Pregnancy, Birth & Family System

**Status:** Planning canon; not implemented.  
**Scope:** Humans and all 15 planned sapient species.  
**Core mission:** SURVIVE. The game ends **only** when the number of living humans reaches zero. Failure to reproduce in a generation does not itself end the game.

## 1. Core design rules

1. Human reproduction requires **two consenting adults in mutual romantic love** who both willingly choose to pursue parenthood. Attraction alone, friendship alone, or one-sided love does not qualify. A romantic relationship never guarantees pregnancy.
2. Private intimacy is represented **off-screen**, with no explicit sexual animations. Buildings have **no explorable interiors**; private activities are simulated abstractly.
3. The simulation separately evaluates biological reproductive compatibility, fertility, health, timing, and environmental factors. Reproductive technology may become available through research and appropriate resources.
4. No forced relationships, pregnancy, or reproduction. Players may facilitate social opportunities and support family welfare, but cannot override NPC consent.
5. All children are unique individuals, with inherited appearance and predispositions plus development shaped by upbringing and experience.
6. Births, deaths, and family relationships persist in the world save, including while a settlement is unloaded.
7. No game-over event is triggered by infertility, childlessness, the death of a founder, or an apparent inability to recover the population while at least one human remains alive.

## 2. Human reproduction lifecycle

| Stage | Simulation behavior | Key conditions |
|---|---|---|
| Meeting | Adults encounter each other at work, travel, events, and daily life | Proximity, schedules, culture |
| Friendship / attraction | Affinity and romantic interest may develop independently | Preferences, interactions, trust |
| Mutual love | Both adults reciprocate romantic feelings | Bilateral choice, relationship history |
| Partnership | Optional commitment, cohabitation, or marriage | Personal preference and cultural rules |
| Family planning | Each partner independently decides whether to pursue parenthood | Mutual consent, circumstances |
| Private intimacy | Abstract off-screen event; no indoor scene or sexual animation | Adult consent, privacy, relationship |
| Conception check | Probabilistic conception based on biological conditions | Compatibility, fertility, timing, health |
| Pregnancy | Gradual gestational development and changing needs | Species-specific physiology |
| Childbirth | Birth event with appropriate medical and environmental risks | Gestation progress, care access |
| Parenting | Ongoing feeding, protection, socialization, teaching | Parents, guardians, community |

For humans, gestation is approximately nine months with natural variation. Pregnancy is not an automatic result of intimacy. Twins and other multiple births are uncommon possible outcomes. Fertility and pregnancy outcomes are modeled probabilistically rather than by deterministic quotas.

## 3. Pregnancy and childbirth

- Pregnancy changes nutritional requirements, stamina, health needs, appearance, and preferred tasks over time; it does not automatically exclude a character from normal life.
- Maternal health, prenatal care, nutrition, sanitation, infectious disease, environmental exposure, and access to skilled assistance influence outcomes.
- Pregnancy complications and loss can occur but should be handled sensitively, with optional reduced-detail presentation settings.
- Childbirth occurs as an abstracted event, not an explicit scene. The game records date, place, parentage, newborn health, and relevant family events.
- Infants need appropriate care, food, shelter, and protection. Children develop through newborn, baby, toddler, child, preteen, teenager, young adult, adult, middle-aged, and elderly stages, with species-specific maturation schedules.

## 4. Inheritance and individuality

**Genotype:** Persistent inherited parameters for physical characteristics and biological predispositions. Traits include stature potential, body proportions, pigmentation, hair texture, facial geometry, and other species-appropriate morphology. Adult body diversity includes slim, very slim, muscular, stocky, chubby, and heavyset forms, with varied adult chest, hip, and fat distribution. Minors use age-appropriate non-sexualized forms.

**Temperament and aptitude:** Children can inherit statistical tendencies in curiosity, sociability, patience, emotional sensitivity, risk tolerance, creativity, coordination, and learning aptitudes. These are **predispositions, not fixed destinies**.

**Development:** Nutrition, illness, education, parenting, friendships, culture, hardship, practice, and choices shape actual appearance, personality, and skills. Siblings can be substantially different. Similarity checks and persistent appearance seeds prevent villages from looking like clones while maintaining recognizable family resemblance.

**Kinship:** Maintain persistent family trees, parent/guardian roles, siblings, cousins, ancestors, descendants, family names where cultures develop them, and cultural traditions. Disallow close-kin reproductive pairings according to the game's biological compatibility and kinship safety rules.

**Founding-population challenge:** Five human founders represent a severe real-world genetic bottleneck. OriginFall requires an explicitly **fictional, discoverable genetic-diversity mechanism** to permit long-term healthy population growth; its precise implementation remains a planning decision. Do not claim five founders alone suffice under ordinary human genetics.

## 5. Relationship mechanics

- Distinguish familiarity, friendship, attraction, mutual love, partnership, commitment, and parenthood.
- Affection, trust, compatibility, shared experiences, values, memories, and culture affect relationship formation.
- Attraction can be one-sided; mutual love is not guaranteed. Characters can remain single, decide not to have children, separate, or form new consensual relationships.
- A loving relationship does not obligate characters to become parents.
- Personality and upbringing affect romantic expression and parenting styles; no single gender is assigned a fixed role.
- The player influences opportunities and conditions, **not private consent or personal autonomy**.

## 6. Species-specific reproduction

The system supports the existing 15-species roster, preserving their distinct biology:

| Species / group | Reproductive design |
|---|---|
| Humans | Adult mutual-love rule, conception, pregnancy, live birth, parenting |
| Neanderthal-, Denisovan-, *H. erectus*-, *H. floresiensis*-inspired sapients | Speculative hominin-specific fertility, live birth, maturation |
| Sylvan | Fictional live birth and species-specific development |
| Stonekin | Fictional live birth; slower growth where appropriate |
| Marshborn | Fictional wetland-adapted reproductive ecology |
| Tidefolk | Fictional aquatic-adapted gestation and birth |
| Dunewalkers | Fictional desert-adapted fertility and care |
| Frostbound | Fictional cold-adapted gestation and parenting |
| Aerie | Egg laying, incubation, hatching, and juvenile feather/wing development |
| Noctari | Fictional nocturnal species-specific reproduction |
| Verdant Mycari | Live birth; fungal spores belong to symbiosis, **not reproduction** |
| Astral Nomads | Live birth with gravity and life-support considerations |

The mutual-love requirement is **explicitly canonical for humans**. Whether other sapient species use the same romantic prerequisite is configurable per species and should not be silently assumed. Cross-species hybrids are disabled by default unless separately authorized in future canon.

## 7. Gameplay and AI integration

**Character AI:** Social drives, compatibility, consent, reproductive intentions, schedules, health, parenting responsibilities, and emotional memories influence decisions. Avoid rigid reproduction scripts or automatic population targets.

**Population simulation:** Nearby families use detailed events and visible age-appropriate animation. Distant/unloaded populations use aggregated demographic updates with persistent named-character records and deterministic event reconciliation.

**Economy and ecology:** Family size influences food demand, housing capacity (abstracted interiors), sanitation, medical services, schooling, labor supply, inheritance, and settlement growth. Resource scarcity and environmental conditions can delay parenthood but never forcibly remove consent.

**Player UI:** Relationship panel, family tree, pregnancy/parenting status where appropriately known, household overview, births/deaths history, lineage statistics, and population trends. Respect character privacy in how intimate events are represented.

**Android performance:** Shared species rigs, procedural morph parameters, mesh/texture LOD, distant animation simplification, cached genealogy summaries, and event-driven demographic updates. Do not render interiors or detailed private interactions.

## 8. Founder story integration

The five human founders are **Om (male, 18), Mira (female, 28), Ananya (female, 23), Kavya (female, 25), and Ishita (female, 30)**. They arrive as strangers; no romantic pairings are predetermined. Any relationships and children arise through the simulation's mutual-love, consent, and reproductive rules.

**Great Ascension canon:** Exactly 32 years after arrival, when Om reaches 50 (Mira 60, Ananya 55, Kavya 57, Ishita 62), the five founders die simultaneously and become one with OriginFall, initiating the Great Renewal: **2× original resource capacity plus ongoing regeneration**, with local scarcity still possible. The narrative must reconcile this fixed shared event with other gameplay mortality risks; that interaction remains an open design question.

Worldbound consciousnesses do **not** count as living humans. Descendants and other living humans carry on the SURVIVE mission. **Only zero living humans triggers GAME OVER.**

## 9. Outstanding design decisions

1. Define the fictional genetic-diversity mechanism and its discovery path.
2. Finalize reproductive biology, gestation, and maturity ranges for each fictional species.
3. Define treatment of early founder deaths versus the fixed Year-32 Ascension.
4. Tune demographic probabilities using playtesting rather than fixed birth quotas.
5. Decide player-facing privacy controls and sensitive-event presentation options.

---
**Status:** Canonical planning reference; no implementation has been started by this document.
