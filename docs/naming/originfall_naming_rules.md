# OriginFall — Citizen Naming Rules (Planning)

## Files
- `originfall_first_names_500000.csv`: 500,000 unique romanized first-name strings.
- `originfall_surnames_50000.csv`: 50,000 unique romanized surname strings.

## Provenance and authenticity
`attested_seed` is a small manually assembled set of recognizable real-world examples, **not an authoritative or linguistically verified database**. `synthetic_phonetic` is algorithmically invented from syllable pools inspired by broad language families. **Do not present synthetic names as authentic names from the tagged culture.** Some generated combinations may accidentally resemble existing words or names; review before public release. `culture_group` is a gameplay grouping, not a statement about a person's identity. All generated entries are marked `unisex` rather than guessing gender from invented names.

## Birth selection
1. Pick naming convention based on household and settlement culture, with player-configurable mixing.
2. If culture-specific authentic-only mode is on, filter `name_type=attested_seed`; expand the curated dataset before shipping.
3. Choose first name with weighted random sampling; avoid sibling duplicates optionally.
4. Inherit surname according to household custom; allow patronymics, matronymics, compound surnames, surname-free systems, and chosen surnames.
5. Store `citizen_id`, `first_name_id`, optional `surname_id`, and rendered display name; never use display name as a unique identifier.
6. Use deterministic world-seeded RNG for reproducible simulation. Cache a compact per-culture index and load only relevant subsets on Android.

## Cultural caution
`Indian_Hindu` and `Muslim_Traditions` are broad planning buckets, not language families. Real naming customs vary substantially by region, language, religion, lineage, and individual choice. Chinese, Japanese, Korean, and many other cultures also need native-script forms and culture-specific surname order in a later curated phase. Avoid applying Western-style hereditary surnames universally.

## Performance
Do not load 550,000 CSV rows into every citizen. Import once into compressed indexed binary tables; store small IDs per citizen.
