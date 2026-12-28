# OriginFall UI Plan

Status: **Draft for review.** No code exists for these screens yet. Numbers marked `TBD` need a decision or a measurement before they are fixed.

## 1. Purpose and references

This document defines the player-facing UI for OriginFall: main menu, settings, save and load, the in-game HUD, build and tool menus, and the asset information panel. It also covers what the UI does when the game crashes, lags, or runs out of memory or storage.

The UI draws on established settlement and city-builder conventions:

- **Banished and Settlement Survival:** a top resource and population bar, a needs and happiness overview, a housing and immigration flow, and a notification feed for shortages and events.
- **Anno:** production chains shown as input → building → output, with supply and demand indicators on each asset.
- **Cities: Skylines:** category toolbar, selection-based info panels, and data overlays (for example, water, pollution, happiness).
- **Frostpunk:** a central society-level status indicator, with a clear "why" when it changes.

OriginFall differs from these games in one important way. Its inhabitants have personalities, memories, relationships, and their own decisions. The UI must therefore explain *why* a person acts, not only show their stats. Player input is a **directive** to the settlement, not direct control of a person's mind. The UI must never imply otherwise.

## 2. Design principles

1. **Mobile-first, tablet-friendly.** Target Android API 24 and later, with a 720p-class low-end screen as the minimum and 3 GB RAM as the floor. Desktop layouts are a later scale-up, not the baseline.
2. **Touch targets at least 48 dp.** Keep the most common actions within thumb reach.
3. **The UI reads snapshots; it never owns state.** The Rust engine is the single authority. The UI sends commands and displays validated results. It never edits population, resource, or relationship data directly.
4. **Show causes, not just numbers.** Every warning links to the cause (for example, "Stockpile empty: no Food delivered since day 40, last worker assignment cancelled").
5. **Nothing blocks the simulation thread.** All UI rendering and I/O run separately from the simulation step.
6. **Progressive disclosure.** The default HUD is minimal. Detail opens on tap or from a panel.
7. **Accessible by default.** Text scale, colour-blind-safe palettes, reduced motion, and screen-reader labels are in scope from the first version (see section 13).

## 3. Screen map

```
Launch
 └── Main Menu
      ├── New Settlement (founder intro → Game)
      ├── Continue (last valid save → Game)
      ├── Load Game (Save/Load screen)
      ├── Settings
      ├── Credits / About
      └── Quit

Game (HUD)
 ├── Top bar: resources, population, time, speed
 ├── Notification feed
 ├── Bottom toolbar
 │    ├── Build
 │    ├── Production
 │    ├── Tools
 │    ├── Zones / Housing
 │    ├── Directives
 │    ├── Overlays
 │    ├── Info (population, settlements, history)
 │    └── Menu (pause → Save, Load, Settings, Quit to Main Menu)
 ├── Selection panel (building, resource, person, tile)
 ├── Asset Info panel (any tappable asset; see section 10)
 └── Minimap
```

Screens are navigated with a back gesture or back button. Back from Game opens the pause menu. Back from the pause menu resumes the game. It never quits silently.

## 4. Main menu

**Layout:** full-screen scene of the world at dawn, with a short animated loop. Menu buttons on the left (portrait) or bottom (landscape).

**Buttons:**
- **Continue:** opens the most recent valid save. Shows the settlement name, in-game date (for example "Year 14, Day 212"), population, and a thumbnail. Disabled with a reason if no valid save exists.
- **New Settlement:** opens a short setup screen (see below), then the founder introduction.
- **Load Game:** opens the save and load screen (section 6).
- **Settings:** section 5.
- **Credits / About:** version, build number, engine version, licence notices.
- **Quit:** confirms first if a session is active.

**New Settlement setup:**
- Seed entry, with a "random" button. Seeds are shown as text the player can copy.
- Start-mode choice: canonical founders (the fixed five founders from canon) or a sandbox start. The canonical start is the default. Sandbox settings are only available where the engine supports them.
- Difficulty: `TBD`. Do not ship difficulty presets until the balance model is approved, because preset values would be invented.
- Confirmation summary: seed, start mode, version. The player confirms before anything is created.

**Startup checks** (run before the menu is enabled):
- Read the save index and validate each slot header only. Do not load full saves at startup.
- Check free storage. If below a threshold (`TBD`, for example 200 MB), show a warning on the main menu.
- Check that the native library version matches the expected ABI. On a mismatch, block play and explain the issue.

## 5. Settings

Settings are grouped into tabs (portrait: a scrollable list with section headers). Each setting shows its current value, its default, and a one-line explanation.

| Group | Settings | Notes |
|---|---|---|
| **Graphics** | Quality preset (Low / Medium / High), frame-rate cap (30 / 60), render scale (50–100%), shadows on/off, map detail | Low is the default on devices with 3 GB RAM or less. |
| **Simulation** | Default simulation speed, auto-pause on notifications, auto-pause on low memory, worker thread count (Auto / 1 / 2 / 4), per-frame work budget (Auto / Low / High) | "Auto" picks values from the device tier. Manual changes take effect at the next day boundary. |
| **Audio** | Master, music, effects, ambience volumes | Ambience can be muted independently. |
| **Controls** | Tap-and-hold delay, pinch-zoom sensitivity, pan speed, invert zoom, one-handed mode | One-handed mode moves the bottom toolbar and selection panel toward the thumb side. |
| **Interface** | Language, text size (100–200%), colour-blind palette (Off / Protanopia / Deuteranopia / Tritanopia), reduced motion, notification verbosity | Text size and palettes apply immediately. |
| **Notifications** | Per-category toggles (food, housing, health, people, events, system) and sound cues | Critical system messages cannot be disabled. |
| **Storage and data** | Storage used by saves, autosave interval (Off / 1 / 5 / 10 game days), number of manual slots, clear cache | Clearing cache never deletes saves. |
| **Diagnostics** | Show frame time and memory overlay, record a diagnostic log, export diagnostic bundle | Export is local. Nothing is uploaded automatically. |
| **About** | Version, build, engine ABI, licences | |

**Behaviour rules:**
- Settings are stored separately from saves, so a corrupt save never resets settings.
- Changing a setting that needs a restart (for example, the renderer backend) shows a restart prompt. The game does not restart on its own.
- "Reset to defaults" is per tab, with confirmation.

## 6. Save and load screen

**Save slots:**
- Manual slots (default: 5; configurable in Settings, `TBD` maximum).
- One autosave group, managed by the engine. Two generations are kept, so one damaged save can always be replaced by the previous good one.
- Quick-save and quick-load in the pause menu and on the HUD.

**Each slot shows:**
- Thumbnail, settlement name (player-editable), in-game date, population, playtime, and version.
- Status badge: **Valid**, **Older version (migration available)**, **Newer version (cannot open)**, **Corrupt**, or **Empty**.
- Storage size.

**Actions:**
- **Save** (writes to an empty or selected slot; overwrite asks for confirmation).
- **Load** (only for valid or migratable saves; migration is explained before it runs).
- **Rename**, **Delete** (confirmation required, shows the save's name and date), **Export** (writes a copy to the device's shared storage location the player chooses; `TBD` pending a file-access decision).

**Save behaviour:**
- A save is written to a temporary file, verified (checksum and structure), and only then moved into place. The previous file remains available until the new one passes verification.
- Saves are requested at a day boundary or on pause. The UI shows "Saving…" with a progress indicator and disables the save action until it finishes. It never blocks the frame loop.
- If saving fails, the UI states the reason (see section 12).

**Load behaviour:**
- Loading shows a progress indicator, the chosen save's summary, and a cancel option until the final commit.
- A corrupt or unsupported save never partially loads. It stays in the slot list with an explanation.

## 7. In-game HUD

### 7.1 Top bar (always visible, compact)
- **Resources:** the five or so most relevant stockpile totals (food, water, fuel, wood, stone, others by settlement state). Tap to open the full inventory (section 10.4). Show a warning colour when a resource drops below its safe level.
- **Population:** living count, with small indicators for births, deaths, arrivals, and departures over the last game day.
- **Date and time:** game year, day, and time of day.
- **Speed controls:** Pause, 1×, 2×, 4× (speeds `TBD` once frame budgets are measured). The current speed is always visible.

### 7.2 Notification feed
- Stack of recent messages, newest on top, grouped by category (food, housing, health, people, events, system).
- Each message has an icon, a one-line summary, and a timestamp. Tapping one centres the camera on the cause and opens the relevant panel.
- Repeated messages merge into a counter ("Food shortage ×3") instead of flooding the feed.
- Critical messages (starvation risk, storm warning, save failure) pause the game if the player has enabled auto-pause, and cannot be dismissed without being read.

### 7.3 Bottom toolbar
Category buttons, each opening a panel above the toolbar (portrait) or a side panel (landscape):

| Button | Purpose |
|---|---|
| **Build** | Place structures (section 8). |
| **Production** | View and manage crafting and processing buildings and their queues. |
| **Tools** | Select, inspect, demolish, repair, salvage, and other interaction tools (section 9). |
| **Zones / Housing** | Designate areas for housing, farming, and storage. Shows housing capacity and occupancy. |
| **Directives** | Issue settlement-level priorities (section 7.5). |
| **Overlays** | Data layers: food access, water, shelter, health risk, weather, terrain. |
| **Info** | Population list, settlements, resource map, history log. |
| **Menu** | Pause, save, load, settings, quit to menu. |

### 7.4 Selection panel
Appears when the player taps a building, a person, a resource deposit, or a tile.

- **Building:** name, status (under construction, operating, idle, damaged, abandoned), condition bar, assigned workers, input and output stock, queue, and repair or demolish actions.
- **Person:** name, age stage, current activity, a one-line "why" (for example, "Going to the well because water in the home is low"), needs (food, water, rest, health, shelter), and relationships. Shows only information the engine exposes to the UI (section 7.6).
- **Tile or deposit:** terrain, moisture, known resources, and access routes. Resources the settlement has not discovered show as "unknown."

### 7.5 Directives panel
- Player directives are priorities such as "Prioritise food production," "Assign builders to the storage shed," or "Expand housing near the river."
- Each directive shows its target, its status (proposed, accepted, deferred, refused, active, completed), and the reason, if it was not accepted.
- Individuals may accept, negotiate, defer, refuse, or oppose a directive. The UI shows that choice and the reason. It never describes a directive as a guaranteed outcome.

### 7.6 What the UI may show about people
The engine decides which person-level data is exposed. The UI displays what is marked as player-visible. Private memories, intentions, and internal scores are not shown unless the engine exposes them. This matches the existing design rule in the master plan. The exposure list is a Rust-side decision, not a UI decision.

### 7.7 Minimap and overlays
- Minimap shows the settlement footprint, terrain, roads, and alerts (fire, flood, storm). Tap to jump the camera.
- Overlays change the map colouring and show a legend. Only one overlay is active at a time. Overlays are computed from snapshots and throttled (section 14).

## 8. Build menu

- **Categories:** Housing, Food, Water, Production, Storage, Infrastructure, Services (healthcare, education when available), Defence (only if approved).
- **Each item** shows an icon, name, material cost, labour cost, build time, and requirements (for example, "needs road access" or "needs a stone source within 10 tiles"). Items that are locked show the unlock condition, not just a padlock.
- **Placement:** a ghost preview follows the finger or cursor. Green means valid. Red means invalid, with the reason shown ("steep slope", "not connected to road", "blocked by a tree"). Rotation is a two-finger gesture or a button.
- **Confirmation:** placement is confirmed by a separate button. Multiple placements in a drag are queued as one batch.
- **Cost reservation:** placed buildings reserve their materials. The UI shows reserved materials separately from free stock, so the player can see why a build is waiting.
- **Cancel:** cancelling a construction site before work starts refunds the reservation. After work starts, the UI states how much will be recovered (salvage) and asks for confirmation.
- **Undo:** the last placement batch can be undone within the same game day. After the day ends, undo is not offered.

## 9. Tools menu

| Tool | Action |
|---|---|
| **Select / Inspect** | Tap to open the selection panel. Long-press opens the asset info panel for the tile's contents. |
| **Zone** | Drag to designate an area for a purpose. Shows the number of tiles and the capacity added. |
| **Demolish** | Marks a building for demolition. The engine plans salvage. Shows expected material return. |
| **Repair** | Assigns repair labour to a damaged building. Shows required materials and workers. |
| **Salvage** | Recovers materials from abandoned or demolished structures. |
| **Harvest marker** | Marks a resource or plant for gathering, where the engine allows it. Shows the expected labour. |
| **Path / Road** | Places routes. Shows connection to settlement network. |
| **Directive** | Places a location-based directive (for example, "keep this area clear"). |

Tools that have no engine support yet are hidden, not greyed out.

## 10. Asset information panel

This panel opens when the player taps or long-presses any asset: a resource, a building, a product, a tool, a material, an animal, a plant, or a deposit. It gives enough detail to plan without leaving the screen.

### 10.1 Layout (portrait; landscape uses a side panel)

1. **Header:** icon, name, category, rarity or tier (where applicable).
2. **Description:** one or two sentences, in plain language.
3. **Usage:** what the asset is used for, and which buildings, people, or processes consume it.
4. **Stats:** durability, weight or volume, storage class, spoilage (if any), and other numeric properties from the catalogue.
5. **Production (for crafted or processed assets):**
   - **Recipe:** inputs with quantities, output quantity, time, and station (building) that performs it.
   - **Requirements:** tools, labour skills, temperature or fuel, season.
   - **Chain:** an expandable tree showing the inputs and their own recipes. For example, Cement → Limestone + Fuel → Kiln. Each node is tappable.
6. **Sourcing (for raw resources and deposits):**
   - **How to find:** terrain types, biome or region, depth (for underground deposits), and survey methods (for example, "found by surveying rock outcrops").
   - **How to gather:** required tools, labour, and the building (if any) that extracts it.
   - **Rarity and yield:** how common it is and roughly how much one deposit provides. Exact values come from the simulation catalogue.
7. **Settlement status:** current stock, consumption rate, reserved amount, production rate, and whether it is a bottleneck. Shows "not discovered yet" where applicable.
8. **Related:** buildings that use it, people who have knowledge of it or work with it, and history entries.

### 10.2 Example: crafted asset (Cement)

```
Cement
Category: Construction material
Description: A powder that hardens into a strong binding material when mixed with water.
Usage: Foundations, walls, and kiln linings. Required for stone housing.
Recipe:
  Limestone ×2 + Fuel ×1 → Cement ×1
  Station: Kiln
  Time: TBD (simulation value)
  Requirements: Kiln operational, fuel supply
Chain:
  Limestone → Quarry (see Sourcing)
  Fuel → Wood or Coal (see Sourcing)
Settlement status: Stock 12 · Reserved 4 · Production 2/day · Bottleneck: fuel
```

### 10.3 Example: raw resource (Clay)

```
Clay
Category: Raw material
Description: Fine, sticky earth that holds its shape when wet and hardens when fired.
Usage: Bricks, pottery, kiln linings.
How to find:
  Found in: low-lying riverbanks and wetlands
  Survey: visible on the terrain overlay as a clay tint; confirmed by digging a test pit
How to gather:
  Tool: Shovel (required)
  Labour: 1 worker, time per unit: TBD
  Storage: Stockpile or Clay pit
Rarity: Common in riverside tiles
Settlement status: Not discovered yet · 0 in stock
```

### 10.4 Example: hidden deposits (Coal, Gold, Silver)

Hidden deposits are not shown on the map until the settlement discovers them. The panel must not reveal their location in advance.

```
Coal
Category: Fuel (mineral)
Description: Carbon-rich rock that burns to produce heat and energy.
Usage: Furnaces, forges, heating, kilns.
How to find:
  Found in: sedimentary rock; often near older coal seams
  Survey: requires a survey method the settlement has unlocked (for example, rock-outcrop inspection)
How to gather:
  Tool: Pick (required)
  Building: Mine (required for underground deposits)
Rarity: Varies by region; check survey results.
Settlement status: Not discovered yet
```

Gold and silver follow the same structure, with rarer deposits, higher tool or skill requirements, and their usage described (for example, trade and tools). Their location, rarity, and yield are only shown after a survey, and only as far as the survey reveals.

### 10.5 Data requirements

The asset panel must be driven by catalogue data, never hard-coded strings in UI code.

- Each asset has an ID, a localised name key, a description key, and a category.
- Recipes reference asset IDs for inputs and outputs, and building IDs for stations.
- Sourcing data references terrain and deposit types.
- Settlement status is computed by the engine and passed to the UI as a snapshot.
- Any field without a verified value shows `Unknown` or `Not yet defined`, not a guessed number. Balance and canon values are added only after approval.

## 11. Information panels for people and settlements

- **Population list:** sortable by age, health, role, and activity. Filter by household, settlement, and status. Tap a name to open the person panel.
- **Settlement panel:** name, founding date, population, housing capacity and occupancy, main production, shortages, and a short timeline of events.
- **History log:** searchable, filterable event log. Important events are kept; the log is bounded (oldest low-importance entries are summarised).

## 12. Crashes, lag, low memory, and storage problems

This section defines what the player sees and what the game does. The rules in section 14 cover prevention and performance.

### 12.1 Crashes

**Goals:** never lose more than one autosave interval, never load a corrupt save silently, and tell the player what happened.

**Prevention:**
- Autosave at the interval set in Settings (default: every game day boundary, `TBD`).
- Saves are atomic (temp file → verify → rename), and two generations are kept (section 6).
- The engine's journal records committed transactions so that a restart can recover the last committed state.

**On next launch after a crash:**
1. The app detects an unclean shutdown (a marker file written at session start, removed at clean exit).
2. It validates the most recent autosave and the previous generation.
3. Main menu shows a message: "OriginFall closed unexpectedly. Last valid save: Year 14, Day 212. Continue, or load another save?"
4. If the latest save is invalid, the game offers the previous generation and explains the difference in date.
5. An optional crash report bundle can be exported locally. Nothing is uploaded without explicit consent.

**Never:** silently invent population, resources, or relationships to repair a damaged save. If recovery is not possible, the UI says so.

### 12.2 Lag and frame drops

**Detection:** the frame timer tracks a rolling average and worst-frame time over the last few seconds. Thresholds (`TBD` after measurement): sustained drop below 30 FPS, or simulation step over its budget for several consecutive steps.

**Response, in order:**
1. **Reduce UI update rate.** Inspect panels and overlays drop to a lower refresh rate. Notifications still update immediately.
2. **Reduce visual cost.** Lower render scale and shadows. Show a non-blocking note: "Performance is low. Quality reduced to Low."
3. **Throttle simulation.** Reduce the per-frame work budget (the engine's budget setting). Speed is capped at the level the device can sustain, and the speed control shows the capped state.
4. **Ask before doing more.** If the problem continues, offer: "Pause simulation / Lower quality further / Continue."

**Recovery:** when performance returns, settings are restored step by step, not all at once, to avoid oscillation.

**Simulation lag vs. render lag:** the HUD shows which one is happening. The player needs to know whether to lower graphics or slow the simulation.

### 12.3 Out of memory and memory pressure

- The app listens for system memory-pressure signals. On a warning: release image and thumbnail caches, reduce overlay resolution, close non-essential panels.
- On a critical signal: auto-save if possible, pause simulation, and show a message: "Low memory. The game saved and paused. Close other apps or lower quality in Settings."
- If the engine cannot allocate memory for a step, it stops cleanly at a day boundary and reports the failure. It does not write partial state.

### 12.4 Storage problems

- **Low storage:** warning on main menu and before save. Autosave is paused with a visible note. Manual save is still attempted and fails with an explicit message if space is insufficient.
- **Save write failure:** the previous save remains intact. The UI says: "Save failed. Your previous save is unchanged. Free space and try again."
- **Permission failure:** the app explains where it is allowed to write and links to the device setting, without guessing a menu path.

### 12.5 Corrupt or unsupported saves

- **Corrupt (checksum or structure failed):** shown in the slot list with the status "Corrupt" and the reason category. Offered actions: delete, or keep for diagnostics (export).
- **Newer version:** "This save was made by a newer version of OriginFall and cannot be opened." No automatic conversion.
- **Older version:** migration is offered, with a description of what changes. A failed migration leaves the original file untouched.

### 12.6 Engine or native library errors

- Errors from the native layer are mapped to categories (invalid input, capacity reached, internal error, version mismatch). Each category has a plain-language message and a suggested action.
- An internal error during a simulation step triggers a safe pause, saves a diagnostic bundle, and offers "Reload last save" or "Continue (may be unstable)." The second option shows a warning.

## 13. Accessibility and localisation

- All text is localisable. No text is built by concatenating strings in code.
- Text scales to 200% without overlapping, with scrollable panels.
- Colour is never the only signal. Warnings use icon and text as well.
- Colour-blind palettes apply to overlays and status indicators.
- Touch targets are at least 48 dp, with spacing that prevents accidental taps.
- Screen-reader labels are provided for all buttons and status items.
- Reduced motion turns off camera easing, panel animations, and pulsing indicators.

## 14. Performance rules

- **No work on the render path that scales with world size.** Panels request only the data they show.
- **Snapshot model:** the engine publishes an immutable snapshot at each update. The UI reads it on its own thread and never locks simulation state.
- **Dirty flags:** panels recompute only when their data changes.
- **Refresh rates:** notifications immediate; top bar 2–4 Hz; selection panel 2 Hz; population list 1 Hz (or on scroll); overlays on change, capped at `TBD` per second.
- **Lists:** virtualised, so only visible rows are created. Long lists (population, history) load pages.
- **Images:** icons in a texture atlas; thumbnails generated once and cached with a size limit.
- **Object reuse:** panel widgets are pooled instead of created and destroyed each time.
- **Budgets to measure before committing:** frame time (target `TBD` ms), UI update time per frame, memory ceiling for the UI layer, save and load latency.

## 15. Data and content structure

- Asset, recipe, building, and deposit definitions live in versioned data files, separate from UI code.
- The UI validates that every referenced ID exists at startup. Missing references are logged and show "Unknown" in the UI, not a crash.
- Localisation keys follow a `category.item.field` pattern (for example, `asset.cement.description`).
- Data changes do not require UI code changes.

## 16. Implementation phases

1. **Foundation:** navigation, main menu, settings storage, save-slot list with validation, crash marker. Test on a low-end device.
2. **Core HUD:** top bar, toolbar, notification feed, speed control, selection panel for buildings.
3. **Build and tools:** build menu with placement validation, zone and demolish tools, cost reservation display.
4. **Asset panel:** data-driven panel with description, usage, recipes, and sourcing. Start with 10 assets, including Cement, Clay, and House.
5. **People and settlements:** population list, person panel, settlement panel, history log.
6. **Overlays and minimap:** single active overlay, throttled updates, minimap navigation.
7. **Failure handling:** full crash recovery flow, low-memory handling, storage warnings, corrupt-save UI.
8. **Accessibility and localisation pass.**
9. **Performance pass:** measure on target devices, tune refresh rates and budgets.

Each phase needs a working build, tests for its failure paths, and a short demo before the next phase starts.

## 17. Open decisions

These need an answer before the relevant phase begins:

1. Target minimum device specification and screen size.
2. Portrait-first or landscape-first layout.
3. Difficulty presets: whether to ship them, and what they change.
4. File export location and permission model for save export.
5. Exact frame-time and memory budgets.
6. Whether person-level information (section 7.6) includes any data beyond the current design.
7. Crafting values, deposit rarity, and survey rules. These must come from the simulation catalogue and canon, not from this document.
8. Whether crash reports may ever leave the device, and if so, under what consent flow.

## 18. Things this document does not decide

- Game balance values, recipe quantities, and times. These are owned by the simulation data.
- Canon details for founders, species, and events.
- Any mechanic that would let the player directly control a person's consent, feelings, or reproduction. The UI must not present those as options.
