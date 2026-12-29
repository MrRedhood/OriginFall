# OriginFall V1 cold archive

This index is **outside the active Godot project**. It retains the exact
source repository paths and Git blob SHA-1 values of the audited asset
baseline. No original source or runtime file has been deleted, moved, or
silently modified. The V1 Android staging allowlist chooses only named packs
from `world_generation/game/data/v1_core_manifest.json`; the source tree
`assets/` is not the staged Android export tree.

- `v1_archive_index.json`: 4,243 exact checked primary IDs, 32 non-primary age
  variants and 7,596 original tracked asset paths. It includes 119 split
  groups (source Blender packages and the original split runtime package).
- 3,709 primary IDs and 22 age variants are outside the V1 selected roster.
  Original visuals not approved for gameplay are not silently unlocked.
- For every 2,161 building visual ID, the index records known GLB bounds,
  LOD/source binding, art-context biome/era where known, and authoritative
  archetype/footprint **only** when such a mechanic is verified. An archived
  visual with a footprint reference remains non-placeable.
- The 143 selected GLBs and 24 real resource-icon PNG files are flagged as active export dependencies, not cold files. All inactive pack paths are preserved. A shared active GLB may still
  include archived mesh nodes: selection is authoritative per ID; raw file
  totals are **not** proof of a repack or resident GPU memory.

## Exact backup and recovery (optional)

No physical duplicate of the entire multi-gigabyte library is required for the
isolated V1 build. To make a separate actual cold payload copy, first checkout
the exact source files (including any split chunks), create an external storage
folder outside the Godot project, and use:

```bash
python world_generation/tools/v1_archive_payload.py \
  --index assets_archive/v1_archive_index.json \
  --source-root . --destination-root /path/to/archive \
  --all-cold
```

This verifies a plan without writing. Add `--execute` to create the copy at
`/path/to/archive/payload/assets/...`. Use explicit repeatable
`--path assets/.../file` arguments instead of `--all-cold` for a small
selection; any split part automatically selects the whole split group and its
`.parts.json` metadata. For restoration, create a separate recovery folder:

```bash
python world_generation/tools/v1_archive_payload.py \
  --index assets_archive/v1_archive_index.json \
  --source-root /path/to/archive --destination-root /path/to/recovery \
  --operation restore --path assets/.../file --execute
```

The command preflights every selected source's recorded Git blob hash,
rejects path escapes/symlinks/active packs and refuses to overwrite differing
files. It never deletes the original. A copy/restore test on one actual
44,543-byte original QA manifest matched bytes exactly; five independent
archive safety tests passed, including split metadata and tamper rejection.
The entire cold payload has **not** been duplicated or physically moved into
the index folder. Keep canonical authoring assets available for future biome
and era expansions.
