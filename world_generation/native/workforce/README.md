# Optional OriginAI workforce for Godot 4.8

From world_generation on Linux x86_64 with Rust, a C compiler and Godot 4.8 installed, run

    GODOT=/path/to/godot sh native/workforce/build.sh /path/to/OriginAI
    /path/to/godot --headless -s game/tests/verify_originai_workforce.gd

Use OriginAI main with the workforce session API. The generated libraries and descriptor are local build products. For Android use the export preparation below.

After loading construction, call create_workforce on the construction owner with a hub [latitude, longitude] in radians, region number, resident count, district assets and inventory. Keep the returned object. A null result means the provider could not start. This creates a synthetic population for one district. Do not also advance another simulation for these residents.

Use professions() to obtain the persistent IDs. Call advertise(instance_id, profession_id, places, via) for each vacancy, using a completed compatible building and optional intermediate route points. The default is a direct trip from the hub. Supply walkable routes up to 2 km. Use advertise_by_road for a supplied road graph. Call tick() once per day and check ok. Read residents(offset, limit) in pages of at most 1024 for position_rad, occupation, phase and completed shifts. These are simulation positions for a renderer to consume.

Save checkpoint() alongside the matching construction save. After restoring construction, instantiate originai_workforce.gd and call restore(owner, planet, checkpoint). The headless test demonstrates the lifecycle. This provider is opt-in and the preview does not spawn workers automatically.

## Magic and road routing

For new districts, create_workforce takes a final mode argument. Use low_fantasy (default), high_fantasy or realistic. Legacy saves load as realistic. Mode belongs to the district save. Run the integration test with

    /path/to/godot --headless -s game/tests/verify_originai_magic.gd

Call advertise_by_road(id,role,places,junctions,edges) to find a route across surveyed two-way roads. Include the exact district hub and building entrance in junctions. Edges contain two junction indices. Disconnected or overly long routes fail. The chosen path is saved. Changes to roads after posting do not replan existing commutes.

Advertise positions 664 and 665 at compatible research sites. Each worked shift adds one research point until discovery at 16 points in low fantasy or 4 in high fantasy. Thereafter each working observer charges 4 or 12 mana per day up to 60 or 240. Advertise 666–672 after discovery. Realistic mode rejects all nine positions. The returned magic record holds district reserves and spells reports today's effects.

| Role | Work performed on site |
|---|---|
| 666 restoration mage | Treat fatigue using a stored dose or 3 mana |
| 667 harvest druid | Spend 3 mana per worked farm for 3 extra food |
| 668 water conjurer | Spend 4 mana for 4 water |
| 669 rune smith | Spend 4 mana per worked workshop for one extra tool |
| 670 ward keeper | Spend 5 mana under strain to reduce overload risk while staffed |
| 671 spirit warden | Summon a grove spirit for 6 mana with active tree workers. Up to eight assist food production and disperse without care |
| 672 elixir brewer | Reserve one excess water and 2 mana per dose, up to 32 doses |

Emergency wards and treatment have priority. Other spells rotate daily. Strain dissipates by three daily. At 60 strain, a surge halves mana, disperses spirits and resets strain. Services require attended shifts. Stores, wards and spirits are simulated quantities, independent of rendering.

## Android export preparation

On Linux x86_64 install the Android NDK, CMake, and Rust targets aarch64-linux-android, armv7-linux-androideabi and x86_64-linux-android. Set ANDROID_NDK_HOME and GODOT, then run sh native/workforce/build_android.sh /path/to/OriginAI. This regenerates the editor descriptor with Android entries. Build and test on devices before shipping. Running build.sh again resets the descriptor to Linux only.
