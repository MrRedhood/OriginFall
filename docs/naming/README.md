# OriginFall — Citizen naming dataset and import contract

**Planning only; no game or import code is implemented.** The large CSVs here are proposed design inputs rather than a verified authentic names database.

## Files and structural verification

| File | Rows | Stable ID | Provenance |
|---|---:|---|---|
| [Naming rules](originfall_naming_rules.md) | — | — | Original owner-supplied design rules; preserved verbatim |
| [First names CSV, losslessly gzip-compressed](data/originfall_first_names_500000.csv.gz) | 500,000 | `FN000001`–`FN500000` | OriginFall Library version 1; located by the exact filename referenced in the supplied rules |
| [Surnames CSV](data/originfall_surnames_50000.csv) | 50,000 | `SN00001`–`SN50000` | Original owner-supplied CSV, preserved byte-for-byte |

The two submitted surname files were identical by SHA-256, so only one is stored. Both datasets were read in full: all IDs are unique and sequential, all NFKC-normalized, case-folded, whitespace-normalized name strings are unique within their respective dataset, no required cells are missing, all weights are positive, and both contain 24 gameplay culture-group labels. These checks establish data integrity, not cultural authenticity.

| Dataset | Attested seed examples (unverified) | Synthetic phonetic | Total |
|---|---:|---:|---:|
| First names | 272 | 499,728 | 500,000 |
| Surnames | 231 | 49,769 | 50,000 |

All first names are marked `unisex` in the dataset. First-name and surname groups are separate, and names need not be unique across the two datasets or across citizens.

## Reproducible source identity

- First names original UTF-8 CSV: 31,066,878 bytes; SHA-256 `e5ce9091228fdec8ab3365ef617af39c29fc0cb008eceb81c7920075c15cb6e2`. The gzip archive is 5,308,138 bytes; SHA-256 `ee20d4109dfebd0b36e48666422b248ec0f06058e6d9d5b8882d28edacb65fac`. A full round-trip decompression was checked byte-for-byte against the source; unpack it to the filename in the original rules when an uncompressed CSV is needed.
- Surnames original UTF-8-with-BOM CSV: 3,391,238 bytes; SHA-256 `3434e5bd488458df9b4ee5a7d6a7acf9e60606b9bd7f6adc83cd74c7a7928b8b`. Use a BOM-aware CSV parser.
- Original naming rules: 2,194 bytes; SHA-256 `41ed31de3088de68ebafffa85b1ccf348da848bb455ab1055a61bbb7617b959e`.

## Future use (after explicit authorization to develop the game)

- First-name CSV fields: `name_id,name,culture_group,gender_usage,name_type,weight`. Surname CSV fields: `surname_id,surname,culture_group,surname_type,inheritance_rule,weight`. In a curated-only mode use `name_type` for first names and `surname_type` for surnames; filter the respective field to `attested_seed` only after cultural review. Do not confuse the two fields.
- Runtime citizen identity is a separate stable `citizen_id`. Persist first-name ID, optional surname ID and/or household-specific rendered name. Display names are not unique keys.
- Naming systems vary across cultures. Model surname-free names, patronymics, matronymics, chosen/compound names, household inheritance and ordering through configurable cultural conventions, never solely by a broad culture label. These labels are gameplay groups, not authoritative ethnicity, religion or language identity. Do not infer gender, leadership, relationships, abilities or worth from a name.
- Use stable seeded random selection with validated positive weights and optional sibling-duplicate avoidance. Preserve identity and lineage when characters migrate or display names change. Do not renumber or reuse IDs in future saves.
- Do not treat the `attested_seed` rows as independently verified, and do not describe synthetic phonetic combinations as authentic historical or real-world names. Curate cultural and language examples, evaluate accidental offensive strings, add native scripts and era-aware naming conventions before public release. Do not label the whole dataset as realistic verified names.
- During a future data build, stream CSV/gzip once, validate schema and unique IDs, produce compact indexed per-culture/provenance tables and measure memory; load only relevant subsets. Store compact IDs per citizen. Do not load 550,000 rows into each citizen or put these raw planning files directly in every scene.
- Acceptance tests: ID integrity and versioned migration, deterministic selection, correct field filters, tested naming-order conventions, surname-free/compound/inherited cases, sibling behavior, persistence across save/load, and Android memory/frame-time measurements.

**Do not implement these runtime systems or import data into Godot yet.** Follow the repository [implementation guide](../../INSTRUCTIONS.md) after the owner explicitly requests game development.
