# Optional OriginAI workforce for Godot 4.8

From world_generation on Linux x86_64 with Rust, a C compiler and Godot 4.8 installed, run

    GODOT=/path/to/godot sh native/workforce/build.sh /path/to/OriginAI
    /path/to/godot --headless -s game/tests/verify_originai_workforce.gd

Use OriginAI main with the workforce session API. The generated libraries and descriptor are local build products. Android requires its own native build and descriptor entries.

After loading construction, call create_workforce on the construction owner with a hub [latitude, longitude] in radians, region number, resident count, district assets and inventory. Keep the returned object. A null result means the provider could not start. This creates a synthetic population for one district. Do not also advance another simulation for these residents.

Use professions() to obtain the persistent IDs. Call advertise(instance_id, profession_id, places, via) for each vacancy, using a completed compatible building and optional intermediate route points. The default is a direct trip from the hub. Supply walkable routes up to 2 km. The provider does not discover roads. Call tick() once per day and check ok. Read residents(offset, limit) in pages of at most 1024 for position_rad, occupation, phase and completed shifts. These are simulation positions for a renderer to consume.

Save checkpoint() alongside the matching construction save. After restoring construction, instantiate originai_workforce.gd and call restore(owner, planet, checkpoint). The headless test demonstrates the lifecycle. This provider is opt-in and the preview does not spawn workers automatically.
