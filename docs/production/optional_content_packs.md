# Optional biome, era, mod and OriginAI reference-pack contract (schema 1)

This is a deliberately narrow, offline, opt-in **reference catalog extension
hook**. It groups existing checked asset IDs for browsing in the World Guide.
It does not add new terrain generation, new GLBs, gameplay buildings, resource
stock, recipes, technologies, save entities, native code or executable mods.
Existing playability / era / research / construction rules remain authoritative.
It does not change the active V1 roster or its memory ceilings. Disabled is
the default: no extra selector is shown, and all original references remain
available.

The separate existing OriginAI native canonical mode is not activated by this
mechanism. An OriginAI-reference pack must declare the exact currently supported
ABI (20 at implementation); this only checks compatibility with existing local
bridge metadata. It cannot deliver or load a module or change simulation
authority. Any actual future biome/era geometry or native-module extension must
pass its own code review, asset, API, save and Android gates. These hooks must
not be described as arbitrary mod execution or new gameplay implementation.

## Local authoring and verification

Create a directory with explicit local JSON manifests. Files are named
`<namespace.pack>.json`; no directories, paths or assets are loaded from a pack
manifest other than its single exact name. Example (all IDs must already exist
in the pinned base profile search index):

```json
{"schema":1,"id":"local.woodland","version":"1.0.0","kind":"biome","scope":"reference_only","title":"Woodland designs","description":"Browse existing woodland design references.","dependencies":[],"asset_ids":["BLD-001280","BLD-001281"]}
```

Kinds are `biome`, `era`, `mod`, `originai`. A manifest of kind `originai`
adds exactly `"originai_abi":20`. Every kind uses the same bounded existing-ID
collection semantics. A dependency is an exact `{"id":"local.woodland","version":"1.0.0"}`
record. Dependency resolution is stable and rejects missing, self, duplicate,
version-mismatched or circular dependencies; it never enables a dependency
unless explicitly included in the lock.

Build a local lock, outside the source checkout, with exact Git HEAD, the chosen
content tier, the SHA-256 of
`world_generation/game/data/asset_profiles/search_index.json`, and the SHA-256
of each exact selected manifest byte sequence:

```json
{"schema":1,"source_commit":"<40 lowercase Git hex digits>","content_tier":"legacy","catalog_sha256":"<64 lowercase hex digits>","enabled":[{"id":"local.woodland","version":"1.0.0","manifest_sha256":"<64 lowercase hex digits>"}]}
```

Use `git rev-parse HEAD` and `sha256sum <file>` to obtain actual values; the
placeholders above are not a valid lock. Verify offline (no remote fetches or
downloads by this compiler):

```sh
python world_generation/tools/optional_content_packs.py \
  --project world_generation --pack-root /your/local/packs --lock /your/local/lock.json \
  --source-commit "$(git rev-parse HEAD)" --content-tier legacy
```

Standalone verification checks the supplied source claim, catalog bytes,
manifest pins and schema; only the ordinary stage tool additionally verifies
the actual checked Git tree. The lock is explicit local opt-in, not a trusted
publisher signature. Never use a third-party lock or manifest without examining
its contents and reviewing the pinned checksums.

Stage a new isolated export using the existing verified staging procedure and
its normal sparse-checkout source inputs:

```sh
python world_generation/tools/stage_android_preview.py \
  --repo-root . --source-commit "$(git rev-parse HEAD)" --content-tier legacy \
  --optional-pack-root /your/local/packs --optional-pack-lock /your/local/lock.json \
  --output /your/new/isolated-stage
```

V1 additionally requires its existing verified geometry derivative options; pack
metadata does not bypass those checks. No new engine dependency is needed.
The output must not exist. Omit both optional CLI switches (or explicitly lock
zero enabled packs) for disabled behavior. Disabling is a fresh export, not
deleting a save or source file. There is no runtime install/replace path and
no pack-specific persistent world state.

The stage manifest records the external lock SHA, exact ordered manifest pins,
compiled index hash/size and member count separately from the original Git
source hash of the disabled index. Android APK verification checks the actual
compiled index bytes. Runtime uses only the staged hash-bound
`res://game/data/optional_content_index.json`, validates the exact catalog hash,
tier, group/member bounds, order and IDs, and fails closed to normal browsing.
The World Guide's Assets mode offers an additional optional collection filter;
All reference packs and direct asset inspection remain available.

## Bounds and safety

- At most 16 manifests; each contains 1–256 existing IDs; at most 1,024 total
  memberships and a 128 KiB compiled index.
- 16 KiB lock, 32 KiB per manifest, 1 MiB base search index.
- Exact versions and SHA-256; duplicate JSON fields, unknown fields, malformed
  ID/version/display text, unknown assets, repeated members and unsupported
  ABI values are rejected. Local symlinks, nonregular and oversized input files
  are rejected. There is no archive extraction, dynamic import or script lookup.
- No user:// scanning, network access, external asset loading, save migration,
  gameplay permission grant, resource production or native invocation. Pack
  UI labels are plain display text. Pack filtering intersects the existing
  asset category, group, gameplay status and text filters; a direct ID jump
  resets the optional filter, preserving accessibility.

## Verification

```sh
python world_generation/tools/test_optional_content_packs.py
godot --headless --path /your/new/isolated-stage --script res://game/tests/verify_optional_content_profiles.gd -- --optional-enabled
```

The Godot regression is QA-only. Copy its tracked file into the isolated stage
test directory; production exports do not include it. For disabled stage tests,
omit `--optional-enabled`. Existing guide and catalog regressions remain required.
Physical Android UI performance and third-party executable/native mod support
are not claimed.

The self-contained host QA helper creates a fresh explicit four-kind fixture
lock, stages from the exact source commit, compares every core pack and source
receipt against the existing ordinary imported legacy stage, and verifies the
actual enabled World Guide. It reuses copies of the existing import cache,
fetches no new art, and produces no APK:

```sh
python world_generation/tools/verify_optional_content_stage.py \
  --repo-root . --base-stage /your/ordinary/imported/legacy-stage \
  --workdir /your/new/optional-stage-qa --godot /path/to/godot
```
