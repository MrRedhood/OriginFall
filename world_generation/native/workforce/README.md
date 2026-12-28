# Optional OriginAI workforce for Godot 4.8

From world_generation on Linux x86_64 with Rust, a C compiler and Godot 4.8 installed, run

    GODOT=/path/to/godot sh native/workforce/build.sh /path/to/OriginAI
    /path/to/godot --headless -s game/tests/verify_originai_workforce.gd

Use OriginAI main with the workforce session API. The generated libraries and descriptor are local build products. For Android use the export preparation below.

After loading construction, call create_workforce on the construction owner with a hub [latitude, longitude] in radians, region number, resident count, district assets and inventory. Keep the returned object. A null result means the provider could not start. This creates a synthetic population for one district. Do not also advance another simulation for these residents.

Use professions() to obtain the persistent IDs. Call advertise(instance_id, profession_id, places, via) for each vacancy, using a completed compatible building and optional intermediate route points. The default is a direct trip from the hub. Supply walkable routes up to 2 km. Use advertise_by_road for a supplied road graph. Call tick() once per day and check ok. Read residents(offset, limit) in pages of at most 1024 for position_rad, occupation, phase and completed shifts. These are simulation positions for a renderer to consume.

Save checkpoint() alongside the matching construction save. After restoring construction, instantiate originai_workforce.gd and call restore(owner, planet, checkpoint). The headless test demonstrates the lifecycle. This provider is opt-in and the preview does not spawn workers automatically.

## Integrated magic and technology

In an independent session call start_district(hub, region, residents, assets, stores) once with a real starting roster size and separate reserves. Construction then advances the district once per completed day and the session includes it in checkpoints. Do not tick it a second time. A standalone workforce still supports manual ticking.

CampusCatalog expands the original 95 construction definitions by 15 during session setup. These buildings have independent construction and separate careers, with existing approved exterior kits, icons and animated roof markers. The presentation does not own inventory. Completed campuses automatically offer up to eight seats within the district. Use advertise_by_road before the first automatic posting for a surveyed path. The route uses indexed two-way edges, must include the hub and entrance, and is saved. Automatic postings otherwise use direct trips. Existing paths do not dynamically replan.

A single world now has two persistent research tracks. Spellbook IDs 1–216 correspond to four spells for each profession from 664 through 717. Call spellbook() for all entries and known IDs. Entry fields specify the caster, resource effect, arcane and technological requirements, cost, base power and minimum interval. The staff of each profession coordinate one cast. They attempt the strongest usable spell, accounting for supplies, patients, active work, cooldown and mana. One cast slot per profession is shared across the district. Spells share 13 effect types. A working clinic and a restoration infirmary have different job lists.

The Arcane University advances research and the Ley Observatory supplies mana. Introductory study and collection require no prior research. Practice opens at 16 research. Subsequent thresholds are 48, 112 and 224, with technology requirements of 24 and 80 for the last two tiers. The University of Applied Science advances technology. Technology increases output from active wells, farms and workshops at 24, 48 and 80 respectively. These are district bonuses, separate from the spatial expedition research system.

Spending builds strain. At 60 strain a surge drains reserves, disperses spirits and opens a hostile rift. Battle spells and tended spirits counter rifts. Otherwise tended spirits help gather food. Legacy magic posts at ordinary buildings are retired on load. Ordinary jobs are remapped and retained.

    /path/to/godot --headless -s game/tests/verify_originai_magic.gd

## Android export preparation

On Linux x86_64 install the Android NDK, CMake, and Rust targets aarch64-linux-android, armv7-linux-androideabi and x86_64-linux-android. Set ANDROID_NDK_HOME and GODOT, then run sh native/workforce/build_android.sh /path/to/OriginAI. This regenerates the editor descriptor with Android entries. Build and test on devices before shipping. Running build.sh again resets the descriptor to Linux only.

## Attached district calendar and checkpoint v3

Standalone synthetic district sessions continue using manual `tick()` and
v1/v2 checkpoint compatibility. Attach explicitly through the independent
construction owner; direct ticks on an attached district now refuse.
Construction dispatches exactly one native daily step per committed local
day, checking the actual native completed day before/after the call. The
construction owner binding revision prevents a reused owner object from
silently accepting a stale district. Wrong receipts fail closed rather than
retrying a possibly advanced native day.

Attached checkpoints v3 include local/native start day and exact completed
owner/native day. Restore checks chronology alongside existing seed, route
and workplace checks before replacing the session. Legacy attached v1/v2
checkpoints are accepted only with a provable zero-offset chronology
(native day == owner day). A late-start legacy save with no recorded offset
cannot be reconstructed safely; preserve the original backup rather than
inventing dates or silently resetting it. The v3 binding guards chronology;
it is not a cryptographic same-day whole-world identity or unified inventory.
The independent preview and synthetic native district still retain separate
reserves and no automatic cross-crediting.

On a staged Linux project, build the host bridge and run the three actual
native regressions together:

    python tools/run_independent_regression.py --project . --godot /path/to/godot --output /tmp/originfall-native-qa --suite native

This explicit suite fails if the compiled extension is missing. Default
`--suite all` is the existing independent app gate, and records native
suites as not run. `--suite complete` requires both independent and native
coverage. The controlled chronology regression is part of the independent
core gate. Do not claim native success from the independent run.
