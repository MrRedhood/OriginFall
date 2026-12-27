# OriginFall main menu and save selection

The standalone Android-friendly menu has exactly three home actions: **Play**, **Settings**, **Exit**. Play opens saved worlds and **Start New**, with a generated or exact user-supplied nonzero signed integer seed. Zero is reserved for the reference developer preview. It never overwrites an existing seed-named world silently. Saved-world listing validates small sidecar metadata against exact existing canonical save filenames, checks nonempty file size only, and leaves the actual save validation to the world loader. Files without trustworthy sidecar metadata remain visible, clearly identified as such. It scans at most 4,096 directory entries and presents at most 256 saved worlds; truncation is displayed. Metadata is limited to 4 KiB.

The menu uses no textures, animation loops, shaders, or 3D objects. Buttons have a minimum 60 logical-pixel height and focus treatment; all pages scroll vertically. Menu text scales to 100%, 125%, or 150%. The master-volume preference applies to Godot's actual Master bus (including mute), not a fake quality control. Both preferences are persisted via flushed temporary file then rename, with invalid/corrupt preferences restoring defaults. No graphics or simulation setting is exposed until it is actually implemented.

## Wiring the existing world preview

Do not introduce a second simulation or change canonical founders. The controller uses the existing world scene as a PackedScene. To use res://game/ui/world_menu_controller.tscn as the app entrypoint, the root integration owner should assign its exported world_scene to res://planet_preview.tscn in the scene, then select it as the main scene in the actual project. The isolated tests do not change the developer preview entrypoint.

Required world contract:
- set_requested_world(seed: int, restore: bool): accepts seed and restore flag **before** entering the scene tree. The world validates the actual save on restore and reports errors safely.
- signal world_saved(seed: int, game_day: int): emit **only after** committing the real authoritative world file user://originfall_world_<seed>.json. The controller creates the small companion .menu.json metadata; it does not serialize world state or repair invalid saves.
- signal world_return: emit only when pending world operations and generation/streaming workers can be disposed safely. Controller releases world instance and returns to the menu. Root integration owner controls world worker cleanup, save/load, and error behavior.

If a preview does not support world_saved, its actual saves remain listed as metadata unavailable, rather than pretending a sidecar was recorded. A world save's seed is encoded as a string in metadata to preserve all signed 64-bit values. Save data remains entirely local. No save is deleted by this UI, and no cloud or OriginAI integration occurs.

## Verification

Actual Godot 4.8 headless execution, isolated test fixtures:
- godot --headless --path world_generation -s tests/test_main_menu.gd
- godot --headless --path world_generation -s tests/test_world_menu_controller.gd

The first test drives actual menu button signals and verifies three home actions, signed 64-bit seeds, reserved developer seed zero, metadata validation, sparse 8 MiB file listing without parsing world data, orphan/empty/malformed filename rejection, duplicate seed overwrite protection, Start New/Load signals, live Master bus and menu text scale changes, persisted settings, corrupted settings default recovery and Exit. The second test uses a separate stub world scene to verify configuration before ready, duplicate launch prevention, save metadata signal and seed verification, exact restore seed, and safe return. It does not claim actual world integration; root must verify the real preview wiring.

Godot UI graphical screenshot unavailable in this environment because a local display server could not establish sockets; actual physical Android touch layout/FPS remain unverified. Headless UI controls and signals were tested. Menu assets remain editable independent of world data.

## Root real-world scene integration
The actual main scene is now `game/ui/world_menu_controller.tscn` with `planet_preview.tscn` as its exported world scene. The actual reference-seed Play → Start New → Save world → Return → Load World flow passed 9 checks; metadata is written only after real combined checksum save. Home Exit uses a confirmation dialog, and Android Back returns from overlays/subpages or asks before leaving/exiting. Previous stub bridge and menu tests remain in place. The preview is not a finished civilization game.
