# OriginFall – Integration and mobile gameplay development

Session began on 28 December 2026 at 22:37 IST. Baseline OriginFall main
bf4f477cd46f24b839a0ffa440240325940d8e1d. OriginAI pinned
0a7eb56d4b4f0c1415020f26e7759e75a86a64ec. Both repository visibility settings
were changed by the owner to public. Use existing main only and do not publish
a release. No OriginAI modification in this work.

## Verified first development group

- Independent landscape/mobile city workbench: actual bottom dock, Build / Projects / Craft / Stock categories, 110 actual building definitions, filter/search, valid placement controls, responsive viewport sizes. Actual Godot tests: 609 layout, 270 navigation, 992 recipe/gathering checks, 32 integrated independent scene checks, 97 chronology, 55 recovery; no failures. 365 game-day deterministic test across budgets 1 and 64 passed with three midyear reloads. Original stock authority remains independent.
- 476 canonical recipe definitions exposed with exact material inputs, output, era and station, current ownership and shortages, source search and actual verified material gathering. Not all recipes or eras are available to a new settlement. No duplicate stock or spawned worker supplies.
- Native canonical settlement mode is accessible through a separate real menu only when both engine support and compiled canonical extension are present. Actual WorldV20 five founders; native authority owns clock, resources, travel, invitations and settlement tasks; bounded progress and checkpoints. 72 canonical, 15 real menu, 28 native settlement tests after merged teardown fix: no script errors or leaked objects. Test-only empty native camp has five voluntary invitation acceptances and no supplies; real native gathering and resource escrow, shelter proposal accepted day 44, completed day 50.
- Native workforce and magic prior fixture tests still passed; 132 native citizen contract, 4,653 coordinate, 180 resource and 103 spatial snapshot checks passed. Native plane/spherical geography still differ (12 wet/dry mismatches in 125 sampled comparisons); never silently run competing authoritative inventories or overlay native actors on wrong geography. Native founder population matches exact game canon; ordinary unassisted founding was not observed in 12 seeds over 365 days. This is a calibration/behavior blocker, not solved by test fixture.
- OriginAI CI rerun 52338961359: verify, Android three-ABI probes, emulator and API24 emulator jobs each completed successfully after owner visibility change.
- Three separate coding/integration/Android CI paths; a single focused character workflow. Host regressions are real, GitHub Actions execution of newly introduced OriginFall paths and integrated APK verification must be checked against actual commit.
- 126 existing citizens refined in Blender, 0 additional primary IDs, 4,176 total. Preserve source manifests and exact stable identities. Quality is improved strategy-scale art, not scan-quality realism. Device RAM/FPS and APK execution remain unverified until measured.

## Continuation

Run actual merged-model validation, commit checked code/art to main with no overwrite of concurrent changes, inspect all new workflow results, fix genuine CI failures. Continue a single model lane for named missing campus exteriors after existing revisions; verify exact registry bindings and mark both trackers only after accepted. Continue actual native resource and settlement UX, render budget and Android verification; preserve explicit limitations and separate authority.

## Published first integrated milestone and GitHub verification

Main commit `07b04ac55dad179cf428db06a068d73f0e5c2ac6` (verified actual remote main).
- [Character model CI](https://github.com/MrRedhood/OriginFall/actions/runs/52349969346): success; 2,382 visual, 322 render-budget and 21 active-budget assertions passed on all 126 exact models.
- [Coding CI](https://github.com/MrRedhood/OriginFall/actions/runs/52349969430): success; actual independent regression and mobile UX including 476-recipe workflow.
- [Host native integration CI](https://github.com/MrRedhood/OriginFall/actions/runs/52349969256): success; actual native canonical and fixture settlement output, day 44–50.
- [Integrated Android CI](https://github.com/MrRedhood/OriginFall/actions/runs/52349969324): build job success. Native x86_64 API24 emulator job separately pending as of 23:23 IST. Exact 61 citizen packs (66,147,100 source bytes); 732 verified ETC2 images, 214,375,272 bytes actual compressed import files. This is import disk storage, not resident GPU or process RAM.
- Three actual single-ABI signed **debug** APKs exported and static-verified for API24+ with one `liboriginai.so`, `libcanonical.so`, `libworkforce.so` per ABI. Sizes and SHA256:
  - ARM64: 361,888,523 bytes, `7c38be50730d3fcc348b1ec61383a71ce98a0bae843f528193bd987ade5f3176`
  - ARMv7: 361,851,669 bytes, `1a8cf6180518d39ad12065dbef6fd5edc8557069e35a10df1e23349638ba53a0`
  - x86_64: 364,047,100 bytes, `3634b2cabc57e9958f09e65f4fe6b315814e556a4c9e1d3d02704577607a5f5f`.
- Android build artifact `18073318011` (three exact APKs; developer preview only, no public release). Physical ARM and 3 GB device performance remain unverified.

## Second development group (locally verified before next publication)

Original responsive premium home/start/settings redesign: 342 actual layout and signal checks across five landscape sizes and three text scales, 15 native entry and 30 independent start/load signals. Original storage/menu/controller and real native checkpoint probe pass. Actual independent reference world with seed 20261227: 25/25 chunks, 40 animals, 1,152 plants, zero missing/pending/failed packs, actual return to menu; host settle 10.676 s. No claim of Android UX rendering until the integrated build runs.

Native terrain stream: 295 actual checks including bounded nine rendered chunks,
one query/frame, native cache 128, actual voluntary Om travel to a previously
unloaded desert tile day 4, correct world hash through camera pans and save/restore.
Original 72 canonical, 15 menu, 28 settlement checks still pass. Native resource
stock/capacity, terrain and travel-cost inspector reports actual native units.
Native chunk class shader uses existing original PBR detail, no fabricated
elevation, no fake deposits/weather, and no claimed spherical terrain merge.

**Actual API24 result of first build:** the emulator booted, but ADB installation of the 364 MB x86_64 APK timed out after 240 seconds before application launch (job 161920742977). This was not a verified gameplay/runtime pass and no in-game crash was observed because the app was never launched. Next CI separates byte-checked ADB transfer and package-manager install, explicitly budgets up to 10/12 minutes, records phase timings and guest /data capacity, and provisions larger guest disk while retaining 3 GB RAM. Host helper tests verify failure/timeout reporting, not emulator success.

### Voluntary founding, time controls and strategic UI

Minimal integration-blocking native fix was published to OriginAI main
[`755e27c80d099bd76c646f42335fc87c7633245d`](https://github.com/MrRedhood/OriginAI/commit/755e27c80d099bd76c646f42335fc87c7633245d)
after the complete unmodified official host check gate passed (312 Rust tests,
2 existing ignored; exact 2,059 public ABI exported names preserved; native
C consumers and C++ tests; ASan/UBSan passed, LSan unavailable in sandbox).
New commit CI [52354230285](https://github.com/MrRedhood/OriginAI/actions/runs/52354230285)
is separately pending. The enabled optional camp-reserve utility supports
actual local food and water reserve preparation; never sets consent or invents
stock. Same 12 canonical 365-day seeds 0/12 → 12/12 voluntary camp founding,
first site day 3–19, 60 living founders; all disabled-policy state hashes exactly
unchanged, enabled save/replay hashes exactly reproduce. Shared 1,000-person
30-day opt-in scenario 12 → 74 camps, all living, explicitly synthetic.

**OriginFall's actual New founders button** opts in to those optional native
policies before the world is installed; raw native API and programmatic session
defaults remain off. Real default seed 20261227, zero initial stock, five
founders, first autonomous native site day 3, five alive at day 30 and 365.
The calibrated release UI regression is 73/73, native day30 hash
`cf54057880b9eecdd8309d5bb32d5ff70582cf2911eddf0d2a15c5c576d720a5`.
No test fixture camp or forced actor decisions involved in this run.

Pause/play, single day and four bounded game-day rates, explicit completed,
pending and represented day, one native work slice per frame/32 work ceiling,
resumable checkpoint save/load, background pause and explicit Save & leave:
234 controller and 72 actual scene checks. Replay hash
`344db3011938eca42b84842db78664506425824f771f817d6718e938fcbfaeac` across
different real user cadence/budgets. At fast pace 11 completed native days with
3 actual visual refreshes, no skipped native work. Responsive Residents,
Settlement and Terrain drawer: 195 checks across four landscape sizes;
UI and camera correctly share pointer input. Merged canonical 72, menu 15,
terrain 295 and settlement 28 regressions remain verified.

Independent construction placement fixed stale-review approval when camera
target/orientation/terrain/stock changes, plus live ghost, cancel/resume,
cardinal arrow, crew/shortage feedback and exact resource conservation.
70+14 new real review/touch checks, 2,376 combined relevant local assertions,
strict selected runner passed. No simulation owner/save schema changes.

### New asset batch

15 distinct magic/science campus exteriors accepted after 666/666 actual
merged Godot checks, 657 binary/icon and 529 Blender checks. 75 individually
rooted roles, original PBR, unique icons, exact inherited game footprint and
unchanged catalog/save fingerprint. Runtime 179 checked independent GLBs,
326,026,796 raw bytes and 18 icon atlases. Profile index 4,097 records including
32 juvenile art variants; primary visual tracker 4,191 distinct checked IDs
(4,065 noncitizen +126 citizen). Do not count five model roles as five assets.
12 early human life-stage visual IDs added to current pending queue for next
focused model batch (not yet counted or marked complete).

Full strict independent local run identified two station/profile tests needing
the authoring-only `station_expansion_report.json`, intentionally excluded
from APKs. Fixed test staging in full CI; both isolated repros with exact
test-only file pass (209 and 2,034 checks). Keep the original incomplete
full-run receipts rather than mark them passed. New full-coding job explicitly
stages those and the two campus fixture manifests for full acceptance.

## Third maintenance interval

Full strict original integration-era independent sweep exposed a preexisting
duplicate `campus_activity` observer on repeated building-presenter rebind
even when the older assertion counts passed. Explicitly disconnect the
previous exact callback on provider switch and teardown, using weak authority
and source references. Actual repeated build ticket test now 91/91, cross-owner
55/55, view boundary 46/46; strict logs contain no connection errors. Preserve
all prior construction and transaction assertions.

Second OriginFall main `fcfda999d2c2afb1bb19f4ff89c6eb15e1a6b5ff` published.
The subsequent integrated build reached exact NDK/Godot toolchain setup but
failed immediately because the native helper duplicated the historical
OriginAI SHA instead of the new workflow pin. A single
`world_generation/native/originai_ref.txt` now controls both native workflows;
the native helper validates actual checked-out HEAD and uses that observed
SHA in artifact metadata. Exact mismatch preflight fails with useful diagnostic.
Re-run real integrated Android build and emulator; previous three static
APK successes remain tied to the first commit, not this version.

A native structure visual layer now uses actual approved existing primitive
shelter/storage GLBs for generic native structures and authentic stage frames
only when work has occurred. 237/237 actual merged Godot checks, empty
voluntary camp correctly has no building, actual shelter day44–50 and storage
day51–54; 24 model representatives, eight cells, two packs, measured 4,656
stress triangles. These are clearly labeled cell-level visual symbols, not
invented authoritative placements or exact native building definitions.
No new primary asset count. Native resources/time and save hash unchanged.

Actual OriginAI CI for 755e27c80d099bd76c646f42335fc87c7633245d:
[52354230285](https://github.com/MrRedhood/OriginAI/actions/runs/52354230285)
completed all four jobs successfully (host, native three-ABI probes, API24
and API30 emulators). OriginFall host integration CI 52354778401 and focused
coding job 52354778359 succeeded at fcfda99; the separate full regression
job was still running. Independent developer preview 52354778259 failed
at staging because its old sparse checkout omitted the verified terrain
detail texture; add exact path, not an unverified texture substitution.
Use the shared measured ADB push/package-manager installer in both APK
smokes, with checksum verification and guest disk headroom.

Original strict suite also exposed a stale internal recipe-index assertion
(the old private _all_recipes was replaced by the real lazy RecipeWorkflow).
Updated the test to verify hidden/unselected mode remains lazy, every prior
sorted exact recipe ID/name and old search term survive in the richer index;
actual 13/13 checks, 2,368 resources and 476 recipes. No intentional lazy
loading contract relaxed.

**12 new early human age archetypes** accepted (4 infant, 4 young child, 4
adolescent) with separate age-appropriate original geometry and animations;
no canonical births invented. Total primary register 4,203 (4,065
noncitizen +138 citizens), 73 GLB packs/71,633,956 bytes, old 126 rows unchanged.
Actual 4,910 authored/Blender/Godot/budget/native presentation checks passed.

**Native Craft drawer:** 17 exact real native recipes and 20-row bounded job
history with native goods, prerequisites, worker/escrow/cancellation/readiness.
Actual seed20261227 voluntary supply stocks at day32, native worker3 begins
work day34 and makes a real hand tool day35; no initial supply, force gather or
fabricated station. Exact input reservation/cancel and checkpoint replay.
Seed2 real worker refusal on day86, progress/worker/output zero. 57 native
recipe checks and 243 four-tab mobile layout checks pass, with prior native
structure, time, terrain and settlement tests preserved.

The complete original isolated independent host sweep finished: 120/125 passed.
All five failed/timeout causes were investigated, corrected, and directly
retested (209/209 station checks, 2,034/2,034 advanced profiles, 91/91 ticket
checks, 55/55 cross-owner, 13/13 lazy guide). This is **not** a retrospective
claim that the original full suite passed; a new full CI run is required.
Focused coding CI now includes these regression paths. Full independent and
integrated Android runs finish their exact in-progress candidates rather than
being canceled by every subsequent commit, while quick coding checks may
supersede stale quick checks.

Merged actual native recipe, early-life and new-session controls verification:
57 native recipe, 74 voluntary founding (day3/hash preserved and controls lock
after start), 243 management layout, 72 canonical gameplay, 138 native citizen
presentation contract; all zero failures. The actual 138-model stage also
passed 2,572 visual assertions, 344 dedicated early-life assertions, 322
render-budget and 21 active-budget tests.

## Fourth group after ddc4d3e

Third published source ddc4d3ee03fedb4d10c7d45a60f38b5f2a4e4c50:
character CI 52357870169 success (138 archetypes), integration CI
52357870220 success. Integrated build 52357870166 success, 73 citizen
packs, 768 ETC2 images, all three signed static APK checks pass
(ARM64 366,472,695 B; ARMv7 366,452,225 B; x86_64 368,647,656 B), runtime
API24 in progress. Independent preview 52357870245 both API24+30
successfully transferred and installed exact 322,087,858-byte x86_64 APK
(API24 0.972s transfer/3.092s PM install; API30 6.841s/4.697s),
started real Godot process, then menu navigation timed out. Actual
menu_home screenshots were still engine splash despite an early
ORIGINFALL_MENU_HOME marker. Remove stock boot image and require
real rendered frames plus stable UI geometry before Android touch markers;
host reference-world probe unchanged, actual Android retest required.
Passive 8-second native inspect cadence observation records real engine
frame intervals/percentiles, render counts and memory in future APK smoke.
9 synthetic timestamp unit tests pass; not physical FPS measurements.

Verified **35 original new civilian profession props**, one existing
WEA-000151 welding shield reused. Five GLB packs total 2,523,184 B;
R0 300–4,092, R1 60–716 triangles, 70 exact independent model roots.
4,324 source/GLB/Godot assertions, root exact staging 1,338/1,338.
Icons/profile reference only; startup APK loads only their icon atlas and
metadata, not all prop GLBs. No interior scenes or claimed job/device
function. Checked primary register **4,238** (4,100 noncitizen +138 citizen),
4,132 asset-profile rows including 32 juvenile visual variants.

Native decorative woodland/grass/reed/stone art uses actual native chunk
class receipts, no invented resource sources or biology; real root
23,318/23,318 host checks. High stress 769 instances/159,912 triangles,
Balanced <=500/100k, Performance <=108/24k. Exact cover/recipe host
peak RSS 232.9/138.5 MiB respectively, scope headless Linux only.
Native regional map 16/28.8/48 km, actual checked classes, 320-entry
sparse LRU, one shared query/frame, no pending queries or discovery grant.
First-settlement guide actual 80/80 checks, no autonomous promises, buttons
navigate/focus only; actual camp/supply/shelter/craft progression verified.

Independent Stone Age pedestrian path BLD-920001: real 8×2 m terrain
surface, finite gravel/pebble and 16 crew-hours, original existing
terrain detail (not a new counted Blender primary). Existing 110
definition prefix/fingerprints retained; no Neolithic road unlock.
49 focused +30 real reference world checks, complete two adjoining paths
by day3 with actual gathered stock and save/load. Current placement GUI
test under unattended software-rendering had two click failures in CI
52357870172; revised real mouse hit test waits for stable clipped-in
button geometry and verifies exactly one pressed signal, unchanged game
actions. 50/50 concurrent checks at actual caps 60/12/6 FPS, root 16/16.
No direct-call substitution or weakened assertions.

The native and spherical geographies still are not one authoritative
planet; native view uses exact regional planar cells, while independent
mode preserves the 10-trillion-km² spherical atlas. All physical 3 GB
Android FPS targets remain unverified.

### Real shared-world native-to-visual stress receipt

Developer-only C fixture on actual approved 755e27c native release creates
shared synthetic worlds of 100, 1,000 and 10,000 NPCs (never canonical
inhabitants). All remained alive over one day; default native S0 fidelity,
bounded 512-work steps. Native one-day durations 0.004954, 0.010653 and
0.126319 seconds respectively on the measured Linux host; exact saves
20,822 / 182,269 / 1,777,716 bytes and native state hashes preserved across
snapshot reads and real save/load. Native harness combined peak RSS
56,940 KiB. Actual view pages 36 / 100 / 100, bounded distinct identities.
Godot imports exact actor meshes against those actual ABI records; all
three visual tiers tested, 371/371 assertions, 3.57 seconds whole headless
harness, 99,772 KiB peak child RSS. 10k world page Performance instantiated
16 actual actors (16,018 triangles), Balanced/Detail 16 (40,308 triangles),
bounded six model packs. Not a GPU display, not a claim of rendering
10,000 detailed citizens concurrently or of physical Android memory/FPS.
Machine-readable receipt native-population-view-benchmark.json; next
integration CI executes the exact real fixture, no application synthetic
scenario exposed.

### Fifth candidate: touch geometry, adaptive visuals and real resident details
Fourth integrated builds succeeded across ARM64, ARMv7 and x86_64; API24 and
independent API24/API30 actually installed and rendered the home screen,
but the ADB Play test failed. Screenshot analysis independently identified
the actual Play centre (258,88) vs reported logical (365,164); Godot's
final transform was scale 0.533333 and letterbox origin (64,0).
Explicit expand and correct root-window final-transform mapping now remove
the bars, fix safe-area inversion and report physical input positions.
49/49 geometry and 24/24 actual injected physical GUI touch assertions
passed on host; the next CI must rerun real Android touch. No Android
gameplay/FPS pass claimed yet. The prior fourth full independent suite
passed 129/131; the exact two remaining failures were stale hardcoded
civilian profile counts after the prop batch and a stale rainwater
placement review after fixture material credit. The former now tests the
original 338 plus 36 new checked reference profiles separately; the latter
explicitly reviews the changed finite stock before the real place action.

Auto graphics starts Android at Performance with default Balanced ceiling,
sustained latency degradation and conservative recovery without changing
any simulation state. Legacy/manual settings remain supported. Verified 36
controller and 61 actual dual-scene checks, plus 15 native actor reuse
integration assertions. New native presentation reconciles original rigs by
entity identity, actual appearance and tier; four verified completed-day
moves played authored one-shot walk in place (not reconstructed routes).
149 real/fixture assertions, cached pages create zero extra actor builds.
Resident inspector reads actual public identity/health, task and plan
information; private thoughts, unavailable physiology or professions not
invented. 48/48 actual native checks.

Independent Neolithic dirt road BLD-000038: existing asset identity, genuine
100 x 3 m terrain-following path, 80 pebbles + 200 gravel and 96 crew hours,
bounded 51 terrain samples/refresh with 64-entry cache. 62 focused + 60 actual
generated-world checks incl. save/restore and Stone Age bypass rejection.
Locked in ordinary Stone Age starting game; real era progression remains
a prerequisite.

Ten named magic reference effects, one new illuminated research folio
PMC-000256, nine effect-only references and three reused physical anchors.
Original Blender source, 11 GLBs 228,216 bytes, 941 art checks (269 actual
Godot import/clip checks); no native trigger authority. Both trackers
updated to 4,239 distinct primary visual IDs, 4,133 noncitizen reference
profiles including 32 juvenile variants, plus 138 citizen archetypes.

### Sixth candidate: actual settlement supply and primitive starter supply chains
Native supply desk shows only genuine local settlement stock, existing
shelter/storage and hand-tool requirements, eligible public native orders.
Priority 85 wood request and priority 20 stone request tested with actual
voluntary work; first wood delivery on day16, no low-priority stock then,
cancellation preserves already delivered stock; stone completes day30,
hash 0514d49b5ad664a317f8a28bfb7a968d9957b84460f2e8f51e1cb609b36eef80.
49/49 actual native checks, 24-entry local request history, exact ID lookup
after reload, no global census or fabricated acceptance. No new native
engine changes. Added physical GUI navigation at 640×320 with actual native
founder initialization, day advance, exact save/day2/load and close
inspection, 16/16 checks with exact native day1 hash.

Eight new independent workshop routes at a completed communal hearth:
small batches of green fuel from existing finite oak/willow/bamboo sources,
reed fibre and thatch, and grading existing river pebbles into game gravel.
484 total recipes, 104 Stone Age, 2,368 existing resources, no dependency
cycles, no new art or resource inflation. Actual finite generated-world
234/234 recipe-chain tests with genuine completed hearth, construction of
path and catchment, cancellation, save/reload and era locks. All 484
transaction fixtures, exact 476 and older compatibility, and 209 station
tests passed. Separate native and independent ownership preserved.

### Actual Android 7 runtime success (fifth commit)
Independent APK workflow 52363979216 API24 x86_64 actually installed,
launched, tapped Play, entered seed 20261227, tapped Start New and rendered
the settled reference world. 25/25 chunks, 40 animal entities (8 rendered),
1,152 plants, no missing or pending packs, workshop ready. 18,891ms launch
through settled probe, 267,713 KiB process PSS (~261 MiB). 24 startup-frame
samples p95 104ms on software-rendered emulator: not a sustained physical
device FPS result. Artifact 18078634039, exact APK sha256
4e3fb4a5d65705ab34e704efe371836f97dbb1b57fefbf6a6cfe12de3b3a2309.
This verifies the coordinate fix on actual Android 7. Native-integrated
Android workflow is still separate; physical ARM/3GB performance unverified.

### Seventh candidate: intuitive native HUD, actual progression, optional close art, Android renderer diagnosis
Native HUD uses compact grouped time/management/camera/checkpoint controls,
real selected-camp stocks, actual completed or pending day, accessible
full status/Details and safe physical Close action. 421/421 real viewport
and native gameplay checks. Exact 640x320 navigation from original menu
to current founders, day1, structured native checkpoint receipt, day2,
restore original hash, inspection: 17/17 physical host checks.

Real native knowledge/survey system: canonical five founders begin with
zero supplies, found their voluntary camp day3. Settler's strategic survey
agenda at (1,0) led to two actual returned surveys with finite food/water
expenses; research day25 consumed owned stone/fibre, two refusals,
validated actual technology day29, station survey duration 2→1 days,
hash 14c80eb92ed8c4270e7b6763f8335563cca51470d7ecf9ff5265b686652c59b7.
82/82 actual game/native assertions including checkpoint replay.

Camp wellbeing: actual canonical supplies/production by day52 yield two
treated-water units; one sanitation proposal reserved then cancelled for
exact refund; next actual resident voluntarily completes day53, consumes
one unit, finite service expires day56; native resistance/refusals and
deterministic replay verified. 58/58 new assertions. Separate labelled
synthetic medical-aid fixture: 76 native residents, volunteer donor70
assisted patient69, one medicine consumed, persisted exact aid and replay;
not canonical founder behavior or clinical advice.

Six additional early food routes, two individually defined game stocks,
490 total recipes/110 Stone Age/2,370 canonical resources. Dedicated game
resource food metadata/guide only, no nutrition or food-safety claims.
Finite actual gathered fruit/nuts/fuel, day17 9 camp-dried forage and 8
camp ration units, 207/207 actual chain checks. All 490 transactions and
six previous exact catalog migrations passed. 8,477 historical/current
supplemental-flora save/recovery checks passed. Dried fruit art is one
explicit shared visual alias, not Neolithic stock unlock or new asset.

Three existing adult wildlife IDs refined with original Blender R0C coat
PBR and anatomical smoothing (boar/deer/rabbit), original R0/R1, rig and
45 native clips unchanged. 17,812 binary, reopened Blender and actual
import/skin assertions; actual 182 staged packs 332,563,956 bytes,
below 377,487,360 byte cap. Android-target exported resource archive adds
6,244,020 B uncompressed /3,866,897 B compressed; no APK/hardware claim.
Detail + near selected adult only, one lazy-loaded close model <=8500
triangles, exact real wildlife/ray selection (57 runtime +28 real-world
checks), no extra ordinary scene requests. No new primary asset count.

Android diagnostics: fifth API30 x86 actual installed/launched/seeded world
43.6 s, 344,512 KiB PSS; translated ARM64 advertised ABI installed but did
not retain a process, ARMv7 was skipped by preceding failure. Capture actual
launch, package ABI, bounded crash log and screenshot even without a PID;
attempt all advertised ABI tests and retain nonzero failure when any fails.
Actual native API24 fifth opened menu, registered both native extensions,
initialized exact five founders, advanced day1 (hash 7e6994...), saved
day1; old smoke waited for obsolete text rather than actual receipt.
Use exact structured generation/day/hash receipt, then real day2 and restore
still required. Do not count prior partial run as full native pass.

Both x86 SwiftShader Indirect emulators logged shader linker failures,
including known upstream Godot/SwiftShader compiler limit error (261
fragment uniform vectors); independent API24 startup screenshot world
band 58.86% exact-black, median luma 0. True host same-seed Mesa GLES
night terrain has 0% exact-black, median 46.29, and actual noon brighter;
nine before/after images pixel-identical after conservative 2 positional
lights/object, 8 renderable lights, 8 decal budgets. No change to solar
logic. Switch CI software backend to ANGLE swangle (actual verification
pending); strict visual and shader diagnostic gates now reject black
screens or link errors, instead of equating successful process entry with
correct rendering. Nine host helper tests cover exact save receipt, all
ABI attempts/nonzero status, PNG black-pixel metrics and bounded installs.

### Eighth candidate: real sampled local native terrain, construction desk, detailed ration visual
OriginAI main additive bounded terrain dependency 233b8c8a4656d4804f712eb3b39bb2e0b9f48ede
(parent calibrated 755e27c), exact host gate exit0: 318 Rust tests, two
existing ignored, C++3/3, strict Clippy, 2,061 ABI exports, all original
C consumers plus new opt-in terrain receipt consumer, full prescribed
release benchmark and 200-module traceability gate. CI 52369411515
running, no physical Android claim. OriginFall pins this exact dependency,
both bridges built clean separately against identical native release
sha256 48768a237408334a8ecfe4e2ddc942773989b15c77c6ba58916a54af7df64b76.

Mapped local explicit experiment uses actual sphere seed 42891, approved
9,216 sampled 100 m native cell centres, nine adjacent 32×32 native class
chunks (9.6 km ×9.6 km). All mapped are actual sampled Forest, not invented
elevation/stock. Native RNG seed20261227; native canonical five founders
remain original and independently choose movement. Actual seed sample
revalidation on a bounded worker ~28s host; cancel and back supported,
separate save path and exact source identity/digest required for restore,
unmapped/mixed/ocean/saline unavailable and no stock fabricated. Ordinary
native procedural mode and 10-trillion-km² independent globe unchanged.
47/47 original actual mapped checks plus 26,154 integrated host checks.
This is a bounded terrain-authority bridge, not a single whole-planet
resource economy or physically continuous surface, not a merged save or
real elevation/physical climate. Generalized seed selection remains a
separate dependency-ready task.

Native construction desk genuine shelter/storage cards and actual
settlement-site camera focus, native required stock, stages, condition and
material escrow, cancellation/refund, no false worker counts or arbitrary
coordinate placements. Actual canonical shelter partial frame day80
and refund; re-proposed completed day85 with real existing shell; storage
day92 capacity100→500 only on completion, actual original exterior model,
exact hash c7f60ddaeb7766209f6e0e67eee2306511ec62e016ae0f36154a9cf25c1d17a4.
47/47 new checks, surrounding native regressions pass.

Native terrain original shared mip texture now class-specific optical ground
hue/grain and restrained relief. No new geometry/query/authority, no exact
species/elevation invented. Two custom shader entries vs previous six.
Actual real GLES3.2 class gallery variation improved; identical native state
hash and 4 chunks/475 cover instances. 25,241 assertions across seven
regressions. Source plus actual comparison gallery; no physical FPS claim.

One new original Blender independent ration stock art PFS-000104 with
exact camp_fruit_nut_ration resource/profile/icon, R0/R1/R2 2,672/688/196
triangles, single 512² PBR set. Original scene and actual exported GLB
848,144 B, 124 verified art/import checks. No gameplay bridge stock
duplication, existing generic dried forage appearance remains one alias.
Both tracking files now 4,240 distinct primary visual IDs, 4,134 noncitizen
profile entries including 32 juvenile variants, 138 separate citizen models.

### Clean actual Android 7 rendering gate passed (seventh commit)
Seventh API24 workflow 52368637724 actual software ANGLE/swangle supported,
graphics OpenGL ES3.1 (ANGLE2.1, lavapipe Vulkan). Actual APK launcher
and physical ADB Play/seed/Start New verified with no script or shader
link failures, rendered terrain 25/25 chunks, 43 animal entities (8
rendered), 1,280 plant entities, workshop ready. Actual fixed-seed screenshot
640x320 unobstructed world band exact-black fraction 0.0, median luma46
(previous SwiftShader 58.86% black). APK SHA
eb82da778bdc88a329f3c190ec0e2b71dbb9a417dbc269bbdd603a72e5a797de,
artifact 18079384803. Process PSS 270,297 KiB (~264 MiB), startup elapsed
36.479s, p95 startup process frame interval 349ms on software rendering,
not a physical phone frame-rate result or proof of 35FPS. Android runtime
backend and ARM results remain distinct. Main-thread optimization work in
progress; do not infer polished visuals or physical low-end performance.

Seventh API30 Google APIs ANGLE software runtime artifact 18081871689:
x86_64 strict startup/render passed, 341,002 KiB PSS. ARMv7 translated
strict startup/render passed, 465,145 KiB PSS, startup 71.817s. Both
screenshots exact-black0 and median luma46. ARM64 translated package
installed, but system libndk_translation.so SIMD decoder raised SIGILL
on GLThread before process could remain alive. Actual captured backtrace
is translator DecodeSimdScalarTwoRegMisc/DecodeDataProcessingSimdAndFp,
not evidence of failure on actual ARM hardware. Combined API30 workflow
correctly remains failed; all attempted ABIs have separate explicit
receipts. Physical ARM64 remains unverified; investigate newer translation
fixture without hiding API30 failure.

Seventh actual **native integrated Android 7** ANGLE CI succeeded:
52368639062 both build and runtime green, artifact 18082320756, APK
SHA f44bdc60c228304cf722bdc148b8de59296801606f696edfa0e1e0dd78417f7c.
Actual native founders exact 5, day0→1→2, structured generation1 checkpoint,
then restored exact day1 state hash
7e6994aec32cd9c46bcf4d15632201b1306391d4443dc67fec0ebf066c8c4d53.
Actual ADB close inspection and 8.0386s passive process-frame sample:
75 draw calls, 15,605 rendered primitives, p50/p95/p99 intervals
47.94/60.373/83.212 ms, observed 20.56 process frames/sec on software
emulator, process PSS 163,125 KiB (~159 MiB), elapsed 25.96s. Not physical
screen-present or 35+ FPS device proof; exact native dependency was old
calibrated 755e27c, not mapped build. Screenshot identified giant grouped
world labels in close camera; next compact strategy labels use proportional
camera scale and hide only in inspection (identity metadata retained),
22/22 real host touch/navigation assertions. Extend actual API24 x86
integrated workflow to run real generated-local seed, source digest and
checkpoint separately without weakening canonical smoke. API35 separately
attempts actual ARM64 translation due API30 translator SIGILL; API30
regression remains required and actual ARM hardware still unverified.

### Ninth candidate: seed-selected local world, bounded public population, performance
Added separate explicit seed-selected generated local settlement menu;
actual signed sphere seeds +42891 and -72931 produce distinct generated
atlas identity/local frame and exact bounded 3×3 receipt. Native RNG
derived deterministically, no physical resource transfer. Trusted worker
checks at most 448 atlas probes/16 candidates, all 9,216 actual cell
centres dry/homogeneous per chunk, rejects actual wet/mixed/unsuitable
rather than spoofing stock. Source identity bound to separate per-seed
save, exact regeneration on load, same-seed forged digest rejected, old
fixed and ordinary paths preserved. 9,357 new assertions +842 regression
assertions (10,199), actual old ABI disabled both geographic modes while
ordinary canonical continued. Actual host generation ~11–12s per successful
verification, peak child ~276 MiB host only, not physical phone speed.
Additional actual 640×320 physical GUI navigation (seed input via key
events, generate, day1 save/day2/load exact source/hash) 16/16; source
8d3d80e8672477444fe194bed26a236bfee59fea4589ac1e47b364cea4b73691,
day1 2d84006ddbed3dc0c561c636b52c3fe4db48ef96f74546303a6aaf64f3fc5bca.
Still only native local 9.6km region, no full globe/stock/lifecycle transfer.

Native bounded population and history view: read-only actual twenty-row
paging and eight public events, stage/life/age/LOD/public parent and
guardian IDs, accurate page vs global counts, no private intentions or
reproductive/motive data. Actual canonical 5-founder 365-day ages
19/29/24/26/31 and five living, no invented parent/family; day370 separate
work-budget replay same hash. Separate explicit native synthetic 100
starting inhabitants actual birth day306 #101 (parents57/58, guardians),
44 alive/57 deceased; actual S0→S4→S0 identity preserved, checkpoint
continuation exact. 45 native Godot +46 actual C synthetic assertions,
existing nine native UI/gameplay regression suites pass. This does not
invent founder pairings or solve the unresolved canon.

Independent planet startup: moved actual RGB map generation into existing
world-worker, no extra thread or authority. Direct checked PackedScene
metadata extraction for 36 exact packs with 1,692 same Mesh resource
objects, static-safe fallback for other scene hierarchies; cold wind mesh
prep split from chunk upload to avoid voluntary main-thread spike.
7,882 new checks + actual old geometry/flora/wildlife/save regressions.
Actual host pair foreground map CPU 125.1ms→0 (worker100.4ms), pan max
callback18.9→7.5ms with exact all 25 chunks, flora/stock/ecology/save
hashes and actual rendered IDs. Actual graphical Mesa pair startup max
chunk142.1→11.6ms, but startup process p95 worsened in that one software
scheduler run; not a universal smoothness/physical FPS guarantee.
Machine-readable observed comparisons and constraints in separate
CHUNK_STREAM_PERFORMANCE.md and verification/overnight.

OriginAI exact terrain release 233b8c8 CI 52369411515: actual host verify,
native three-ABI probes, API24 and API30 emulator jobs all completed
success. No physical-device or whole-game ARM64 claim from standalone
native shell probes.

Eighth integrated native APK actual Android7 normal canonical mode succeeded
on exact new native terrain dependency 233b8c8 (workflow52370166588,
artifact18083540266). Same actual canonical day1 checkpoint hash
7e6994aec32cd9c46bcf4d15632201b1306391d4443dc67fec0ebf066c8c4d53;
APK 07eec280e2f2ffc485794115ba777d9e08841f43e56cf2e9ebc7c72d8fd9e43d.
Actual 8s passive process samples 175, p50/p95/p99 44.604/58.386/65.21ms,
21.92 process frames/sec, 75 draw calls, 15,605 primitives, PSS 163,947KiB
(~160MiB), elapsed31.122s, software emulator only; not 35FPS physical
target. Native normal-world regression now verified on additive terrain
API; separate generated local mode actual APK test is ninth workflow.

### Tenth candidate, additional verified game mechanics and Android gates
Ninth integrated Android API30 **translated ARMv7 actual complete pass**:
workflow52372771436 job161999187441 artifact18083821758, exact native233b,
5 real founders, day advance, checkpoint restore same hash, close inspect.
Passive Godot process frames over 8.017s: 35.06/s, median27.708ms,
p95 44.986ms, p99 65.082ms, PSS363,649KiB (~355MiB); 73 draw calls,
15,489 primitives. This is an x86 emulator translated ABI, software
graphics and process cadence, not physical Android screen FPS. API24
ordinary same workflow passed; generated mode actual reached source
generation, day1 and save, but Python could not parse a >1KiB truncated
Android logcat record. Compact only mapped marker (preserve authoritative
hash, exact geographic source/receipt, identity, terrain readiness),
host generated variants <1000 bytes. Full actual generated checkpoint
restore remains to be rerun. API35 ARM64 experiment actually started
translated Godot and drew home; OS first-time "Viewing full screen"
education blocked Play. Actual screenshot diagnosis, exact SystemUI-only
UIAutomator dismissal test, no blind/permission callbacks. Both previous
API30 translator SIGILL and API35 partial failure remain accurately
reported.

New independent HUD: actual 640×320 single-row thumb dock, real grouped
world/calendar/Status, live six stock chips and time, ultrawide inline
header. 751 HUD,274 workshop,17 actual frame-observation UI,9 old real
menu checks; preserves actual Save/Load/harvest and day commands.

Native Trade & Logistics: actual canonical camp local barter day59→60
with owned stone/wood, voluntary counterpart and alternate cancellation
refund; independent synthetic actual two-camp 16-step cargo takes real
time, consent/refusal/cancel/accounting/checkpoint replay. 99 Godot
+32 native fixture assertions, no instant transfer or fabricated markets.
Native Cultivation: actual canonical voluntary supplies, seed selection
day18, plant day20, weather-dependent ripe day49, harvest11 units day51,
soil85→80 and actual resident compost recovery85 day54. Alternate
30-day untouched fallow restores81. 73 actual Godot +111 native fixture
assertions including second harvested cycle, irrigation, soil and exact
save/replay. No named native crop biology or direct agronomic instructions.

Independent flora revision3 adds existing jackfruit/chestnut/stone pine at
actual appropriate habitats; rev4 adds existing 10 cold berries,
mulberry/walnut/hickory/pecan, teak and mahogany. Real finite harvest/rules,
persistence, season and growth; 26,881 rev3 regression assertions,
56,079 rev4 assertions across seven suites, old world revisions preserved.
Native mapped source retains explicit flora0, exact seeded digests unchanged
(actual merged9357 checks). No new asset/resource/recipe counts. Actual
root merged 29,193 new rev4 assertions, profile2510, new UI16, old flora3
recheck11647 exit0; native farm73, new HUD751. 
Prior full independent failures fixed: construction exact station mapped
486/490 (599/599 checks), paused terrain invariant waits legitimate prior
owner work (3,685/3,685), ration resource icon 128x128 instead of160
(632 icon references zero failures, cache2). Exact source visual maintained.
Per-ABI APK artifacts now individually downloadable instead of one
multi-ABI 1GB archive; each exact SHA/static report bundled. Runtime
matrix downloads only needed ABI(s), no redundant artifact duplication.

### Verified v10 follow-up and v11 candidate: terrain, founder appearance, route, work/practice and render economy

Actual v10 main 98c8c2a hosted integration CI 52376032001 green;
integrated Android 52376032346 ALL 3 jobs green. The new generated
spherical native local world actually completed API24 install, real
touch/menu/seed 42891, five founders, day1 save, day2, and restored day1
hash 2d84006ddbed3dc0c561c636b52c3fe4db48ef96f74546303a6aaf64f3fc5bca,
same actual source digest and loaded plan, generation 10.813s,
restore 11.345s, 174169 KiB total PSS. Ordinary API24 integrated
23.147 process FPS/170150 KiB and API30 translated ARMv7 30.012
process FPS/371467 KiB (prior run 35.06). These are 8s software
emulator observations, not physical display FPS. Full independent
strict CI 52376032156 146 classified tests (144 pass, 2 fail):
terrain assertions 3685/3685 actually passed but prior completion
marker was hard-coded 3684; new mobile top-navigation buttons are
54px, prior theme test max48. Fixed exact terrain marker and
explicit 44-56px touch-target band only for Map/Menu/Status, preserving
all other bounds/overlap and compact controls. Actual host theme 412/412.
Independent developer preview API24, API30 x86 and ARMv7 runtime passed.
API30 ARM64 translator still fails launch and API35 translator reaches
actual menu but OS fullscreen education overlays Play. New CI-only
verified tutorial setup follows AOSP CTS immersive confirmation on
disposable guest, restores it afterward; never affects a user phone
and never suppresses game failures. API30 single-ABI jobs isolated;
new integrated API35 ARM64 translated cell is a real mandatory attempt,
not a declared success. Source reference:
https://android.googlesource.com/platform/cts/+/master/tests/tests/systemui/src/android/systemui/cts/WindowInsetsBehaviorTests.java

OriginAI route source actual main 26bf6ce6ae60a06c50632ce0baa0c15527864532,
official gate 319 Rust tests, 2 existing ignored, C++3/3, 2062 exports,
all native consumers, strict fmt/Clippy and 200-module audit; actual
GitHub CI 52376307794 all four jobs passed, including Android API24/30.
OriginFall pins this exact source and the route is the actual queued
plan (up to 96 cells), dashed overlay never actual traveled history.
Measured ordinary real route Om20→9 queued cells after day1; host 86/86
ordinary route, 72/72 mapped ground route. Mapped source is still the
actual bounded dry 9.6km local region, not whole-world OriginAI.
Visual terrain now samples 2,401 true spherical heights with 200m
spacing, 49×49 grid and consistent surface geometry, camera, structures,
actors and cover; 22.28m actual seed42891 relief variation, 512 triangles
per chunk max4608. 15,032/15,032 elevation and 23/23 actual camp/shelter
checks. Reuse same source samples for original palette and soil moisture,
9,604 extra bytes, existing shader uniforms/sampler, no new draw pass
or fabricated deposits/water. Actual 5,253/5,253 checks and pixel-identical
GLES class seam fixture. Source heights and color visual-only; native
route costs remain discrete class; no invented river/coast or slope
physics.

Paused native HUD/cover: exact state-key refresh, bounded 128 frustum
tests/frame, only entire non-shadowing offscreen decorative batches hidden
and immediately restored on overview. Actual comparable host GLES 90 frames
per view, low close 16,673→11,465 and detail close 50,356→10,588 submitted
triangles, median paused callback 1,057→159 microseconds (detail 1,008→172).
Exact matching frozen rendered PNGs and native hash unchanged. 31/31
tests, actual 739 retained cover instances omitted only when all
offscreen. No mobile FPS inference; full screen width fix for route
label preserves next-action tooltip and management 243/243.

Five existing founder appearances independently refined with real
Blender head/neck, sculpted hair and original 512² PBR atlas; 8,412–8,712
R0 triangles, R1 and actual 18-bone native clips exact, +1.309MB source
GLB size, all 15 actual ETC2 maps 2.62MB. Artist binary 2,125,
source/pose 190 and actual imported skin/pose 72,331 checks; current
root visual registry 138 archetypes /68 groups, actual visual suite
2572 and active budget21, early-life344, native citizen contract138.
Still strategy-art realism, not human photographic scans; original
five clothed body silhouettes retained this pass, further refining
them separately. No duplicate asset count added. Matched actual gallery
under docs/assets/previews/founder_refinement_*.jpg.

Actual Work/Production desk: 17 native recipes over five tracked work
domains, current structures/tool capacity, true voluntary work leases,
recent work/refusal/release and shared recipe readiness, resident
practice and opt-in existing proficiency policy. No forced employment,
advanced professions/credentials or artificial stock. Canonical
day35 person3 voluntarily worked proposer4's tool job, 2 days/2 useful
units; exact replay. Separate C fixture trained practice 6 work days,
same input/tool costs, trained split-timber completion day8 versus
generic day9. Actual Godot68/68 and C19/19, prior management243/243.

Final v11 combined immutable host stage: all eight final targeted
native tests/fixtures green (work68+C19, management243, surface5253,
relief15032, mapped route72, idle31, real physical input/new mapped
save/load18). Separate current exact signed-seed test 9357/9357
positive/negative and actual legacy source digests, and theme412/412.
Actual fresh generated physical input test verifies same 2,401 nonflat
height samples/source before/after exact native restore. Android
developer probe now separately emits a short mesh/elevation receipt
from actual rendered chunks; fixture validates observed triangle count
and new post-day2 sequence on restore. Actual new APK/emulator matrix
pending after v11 publication. Full catalog remains 4,240 primary
visual IDs and 490 canonical production recipes in this commit.

V11 hosted independent preview workflow 52380061007 verified actual API35
ARM64-translated (newer libndk_translation, x86_64 guest, not hardware),
API24 and API30 x86_64 and API30 ARMv7-translated. API35 actual 25/25
chunks, 43 animal entities/9 rendered, 1,280 plant entities, zero missing
packs, exact opaque screenshot black fraction0.0, 653,320 KiB total PSS,
69.959s startup; p95 185ms is initial software-emulator sample only.
CI-only first-run tutorial state verified, real menu taps then actual
world. Legacy API30 ARM64 repeatedly fails process launch; prior crash
trace identified its SIMD decoder in the system translator. Keep exact
failure receipt in verification, and explicit diagnostic
`run_android_runtime_matrix.sh 30 <checked-apks-dir> <report-dir> arm64-v8a`.
Use the now actually working newer guest as regular ARM64-translated
gate rather than repeat a redundant known incompatible old translator on
every push. Mandatory API24 x86, API30 x86/ARMv7 and API35 ARM64 remain
strict, no success flags or hidden physical-device claim. V11 native
host integration 52380060999 green and focused art 52380060895 green
with 72,331 actual founder import/rig checks.

### V11 actual Android results; V12 civilian economy and livestock candidate
V11 strict independent coding 52380060898 actual all 146 classified tests
passed, including corrected terrain and intentional primary-nav touch
targets; native host 52380060999 passed. V11 integrated APK build and
actual API24 and translated API30 ARMv7 runtime 52380061027 passed.
Generated API24 seed42891 had real mesh receipt: 2,401 nonflat source
samples, 4 loaded chunks/2,048 triangles, same height grid SHA373556…
and source after exact day1 save/day2/restore, post-day2 new receipt
sequence14; 176,589 KiB PSS, generate17.320s, restore15.746s.
Ordinary native API24 software x86 close sample 17.85 process FPS,
174,552 KiB; API30 translated ARMv7 actual 55.87 process FPS,
375,008 KiB, p95 26.166ms, 9,961 submitted primitives/67 calls.
Prior v10 translated sample 30.01, 15,489 primitives/73 calls; different
runs, emulator load varies, no physical FPS or causal speed claim.
New integrated API35 ARM64 translator reached actual real menu, registered
both native classes, created five founders, completed day1 exact native
hash and saved checkpoint before adb broad logcat read exited255
amid Play-service log storm. No full restore receipt, so runtime cell
failed, not passed. V12 fixes observation transport using process-filtered
main/crash logcat where supported, bounded retry and API24 fallback,
strict PID, exact JSON and fail after all reads fail; preserves actual
intermediate receipts on failures. 14/14 helper tests, actual retry in CI
pending. New independent preview regular API35 ARM64 acceptance remains
strict; older API30 ARM64 legacy translator failure is retained.

V12 includes seven existing wild-stock flora species (fig, tamarind,
passion fruit, Brazil/macadamia nut, ebony, giant sequoia) with exact
source-specific eligible habitats, finite real resource collection,
growth/regrowth, actual older rev0–4 compatibility; 80,275 isolated
actual Godot assertions. No coast redwood artificially placed in
unsuitable terrain. 10 real Stone Age recipes: five fruit-drying, three
regional nut rations, two timber fuel alternatives -> 500 authored
recipes, 342 products, 283 external leaf IDs, no cycles. Exact older
catalog fixture up through490, 500 recipe transactions, actual generated
rev4 scene completed all10 with legitimate finite gathered raw stocks,
exact Day20 save/replay, 275 new checks; 599 construction and209 station
checks, 496/500 actual station association, 4 still unavailable; no
invented stock or unlock.

Independent settlement Needs read-only owner projection, construction
material shortages and blocked/paused production, actual exact job/site
navigation, no fabricated population/financial state, bounded16 rows,
actual 126/126 root tests incl physical touch targets; full HUD751,
theme432, actual construction599 root. Existing livestock finite
managed admission receipt feed only when actor reaches its persisted
home (within6m), actual movement and child home inherited. No player
purchase/admission gameplay invented. Actual real survival20 and
animal ecology conservation exact hash8c13b08d… pass.

Three existing livestock close R0C variants: cattle7,494, sheep8,360,
goat8,360 tris, original regular R0/R1 models and all15 native action
clips/25 bone rig exact. Separate original packed Blender sources, PBR
maps and matched actual source renders. 17,824 total local asset checks,
94,260 CPU-skinned points; actual Android-target resource pack increase
6,281,532 PCK /3,881,376 ZIP bytes, 9 ETC2 mipmaps4,719,180 bytes.
Root exact runtime-only focused art gate actual3,775 checks passes,
plus presenter132/132, actual managed fixture selected scene29/29 and
original wild close57/57. Only one actual selected nearby adult detail
model, no eager packs; full staged primary visual registry remains4,240
(no duplicate count). Actual new Android export/renderer acceptance
after publication; new staged 185 unique asset packs, 339,185,200 raw
GLB bytes (citizen packs separately),211 runtime files,21 icon atlases.

V12 combined source stage final targeted real host tests verified:
Needs126, theme432, HUD751, regional recipe275, new forest stock24,192
and UI16, profiles2,510, animal survival20/ecology exact conservation,
close livestock132+scene29 and old wildlife57, construction599, station209,
all500 recipes and exact additive save migration hash c8138487…;
clean second editor import. Initial local staging omitted QA-only station
report and the new rev5 fixtures; fixed by including exact checked payload
files before verification. First local editor profiler directory diagnostic
resolved in disposable test data, final clean import has no script errors.
Raw logs in verification/overnight/v12-*. Actual independent catalogs
2,370 resources, 500 recipes (120 Stone Age,380 across other eras as detailed in
the exhaustive receipt), 342 products, 0 dependency cycles. Primary
visual count remains4,240; refinement rows marked individually in both
asset trackers. OriginAI optional actual movement observer was separately
published at d2733e16da0f4181b0cb6820fcac3ef57b93c69a, 321 Rust tests
passed/2 existing ignored, C++3/3, 2064 exports, real native consumer
and full official host benchmark gate exit0. This OriginFall commit
remains pinned to previously verified route ABI26bf6ce; actual observed
movement frontend is next separate integrated candidate, not claimed here.

### V13: actual movement playback, settlement production targets, whole-map controls and realistic visual budgets
V12 actual hosted integrated Android run52383536926 all four jobs passed:
native build, genuine API24 x86, API30 ARMv7 translated and API35 ARM64
translated. API35 real five founders/day1 save/day2/restore exact hash
7e6994…; 529,411KiB total PSS, 48.912 process FPS, 391 intervals/8s,
9,961 rendered primitives/67 calls; no physical screen timing claim.
Regular standalone developer preview also all four runtime cells passed
52383536924. V12 focused art job livestock3,775/3,775 actually passed but
old ration art gate failed because it expected only two routes after
five were authored; full independent strict job timed out on the same
old food profile assertion (149/150 actual other tests passed).
V13 exact current ration profile now lists the five actual producer IDs,
old historical art manifest preserved, all nine dried-forage alternative
IDs explicitly checked, exact original and regional transaction requirements.
Actual local ration51/51 and 532 profile test with253 exact links passed.
Full old and new workflows must validate, not hide prior test issues.

OriginAI observer main d2733e16… actual CI52382238221 all four jobs green.
V13 pins that exact lib, actual selected resident's committed movement
rather than guessed path; 12 occupied cells in genuine day1 replay,
current native endpoint/marker authoritative, safe old ABI fallback,
no replay of coalesced or restored days. Actual current motion50/50 and
mapped15/15, route86+72, native citizen reuse149, idle31.
All 138 existing citizen archetypes and 276 tiers checked; exact authored
352 unique raw animation pairs cyclic, 18,864 transform channels.
New presentation-only loop metadata only for exact validated local
idle/walk/rest copies; old source/one-shot/unknown clips unchanged.
Actual cyclic6216/6216, 464 tier clips, 40 static tiers, infant rest only8.
Five founder clothed R0 bodies independently refined: different shoulder/
waist/hip/hem shapes, original textile PBR, inherited connected sleeve
and hem intersection repair. 150 evaluated native walk/idle poses have
zero garment self/tunic-trouser overlaps vs 2,658 original observed pairs.
Actual 72,734 import/skin/pose tests and exact before/after head/face/R1/
rig/native sample arrays. +558,016 source GLB bytes, 10 new actual ETC2
mip files437,560B. Historical face proof retained separately from new body
manifest; original strategy-scale stylized art, not photographic scans.
Actual current asset visuals2572/276 tiers, active budget21. No new primary.

Native woodland uses real verified dry source forest mask and existing
tree pack R1/R2 six-triangle distant silhouettes. Whole visible local
coverage, no fabricated stock/harvesting. Balanced broad 1,762 visible
cover instances/16,080 triangles vs before489/84,092, fixed 128/192/256
planner work, paused when native day pending or map hides scene.
Actual source/layout/scene 189,269/189,269, native relief19,293,
surface5,253, existing decorative cover23,279. Exact native source and
state hashes retained. Short movement control caption fixed actual mobile
sidebar width regression; management243/243, native HUD421/421.
Physical input actual generated world/save/replay18/18. Existing current
elapsed load and FPS targets still not physical hardware measurements.

Independent full planet atlas uses existing exact 1000×500 texture,
drag/pinch/release-only real coordinate jump,8× zoom, wrap and clamp,
current marker, actual geographic feature selection, full expanded mode.
Actual 153/153 verified, existing atlas78,197/78,197. Completely opaque
expanded view skips hidden 3D only and preserves exact viewport setting on
close; actual 60-frame before/after Mesa GLES framebuffer exact same hash,
draw330→74, submitted96,136→8,652 (91% less), host median189.831→43.754ms
(not physical FPS). Actual full simulation day and all25 async chunks
can finish while gated; real close restores3D.

Independent production quotas use exact owner/station/crew/stock target,
repeat only bounded once per station/day after actual prerequisites,
no fabricated material or forced worker. Pause/stop/cancel and actual
mid-pass escrow replay; 133/133 actual generated real sites, Day16
green15/dry5/oak190, no extra jobs after target. Live Needs projection,
resource guide exact IDs (130/130 root), actual ingredient source and
alternative producer navigation, current owned/locked/blocked messages,
27 genuine Green firewood recipe alternatives with page limits.
Current exact production500 recipes/2370 resources; new compact schema2
history63,886 bytes vs435,142 (85.3% less), all 8 exact historical catalogs,
64-version synthetic capacity117,877 bytes and 11,300-resource fixture
264,976 bytes; 23,007/23,007, exact prior migration hash c8138487….
Full actual production500 and historical replay green.

Independent raw-stock rev6 adds eight existing plants (elder/sloe, three
nuts, three leaves), separate exact overlay; all prior bindings and saved
fixture identities exact. 14,808 root actual checks and finite quantities.
Rev7 adds actual floating freshwater duckweed and azolla at signed-seed
shallow shore sites, validated dry bank≤4m and actual water-face art;
no diving/marine or fabricated water-standing harvest. Strictly retains
128 previous land prefix and bounded +floating admission, total160
unchanged. Actual root2,215 core +41 weather (37 real frozen/storm denials)
+16 actual UI (one camera ray) all green. Raw game stock only, not real
ingestion. Current flora profile2511,59 actionable/68 actions. Root caught
typed empty-array error in rev7 geometry-only preparation, fixed explicitly
typed empty array and actual terrain3685/3685 +surface952/952 green.
Managed ledger root repro accepted negative feed stock; guarded structural
receipt/quantity/home validation rejects it before live mutation, bounded
50k permanent receipts,256 UTF8 bytes, safe integer cap, no silent drop.
Actual47/47, archive600/600, lineage11/11 and existing synthetic fixture
mode explicitly preserved. Existing asset/profile counts unchanged4,240.

Independent UX regression current root HUD751/751, theme423/423,
mobile navigation274/274, real Needs126/126, food profile532 actual
with253 exact input/output relations, 4134 noncitizen profile/search rows.
Root source old known V12 model and full strict failure corrected without
weakening assertions; new exact CI remains pending until publication.
Integrated Android CI now verifies actual independent-world mode from the
same exact integrated APK on each ABI as well as native mode, rather than
relying on a separate standalone package. Native expansion main
496fff3f1… actual host official 324+2 ignored, C++3,2065 exports and
full gate green, bounded native 3×3→5×5 contract next integration slice
not in V13 pin. No physical Android or completed whole-planet authority
claim.

## V14 — real 16 km integrated local map, finite cultivation, storage and construction

OriginAI main pin `496fff3f1c243cffeff16d3a0cd3e58be43e631b`:
[actual all-four-job CI](https://github.com/MrRedhood/OriginAI/actions/runs/52387142794),
324 Rust passes, 2 previously ignored, C++3/3, 2065 exported symbols. One
explicit expansion of the existing actual 9.6 km chart to a 16 km chart
(25 checked 3.2 km chunks, exact old 9 central chunks and source lineage).
Native time/population/identity/stock/tasks retained; mixed outer native
terrain blocked, no fabricated stock. Separate v1/v2 checkpoint; current
native rendering still at most nine local loaded chunks. This is not
whole-planet native simulation or subcell slope/travel. Actual 37/37
source/transaction/restore tests and 18/18 physical mouse UI at 640×320
(seed42891, source b58e7a8…; 6,561-sample relief grid fef2ab5…,
exact day-one restore 54fa0b9…). A real Android ADB extension/save/load
gate is included; completion depends on actual workflow results.

Independent mode: two actual existing woodland workplaces, wood camp and
forest gathering hut. Five recipe additions (505 total, 2370 resources),
including owned raw stock and existing real station requirements. Root
actual 262/262, 505 exhaustive transaction fixtures, exact historical
cohort gate, updated 7 ration / 9 dried forage checks. No new asset count
for existing workplace visuals. Local basket cache (83/83, actual
local deposit/retrieval, capacity25, no second inventory), bounded
connected footpath planner (48/48, explicit placement, no free grants)
with small-screen physical controls. Both fixtures retested clean after
merged crop-capability guard; legacy stub worlds remain valid.

Actual berry horticulture consumes one owned existing fruit propagule
and uses 100/730 suitable simulated days, bounded finite first harvest
12; no automatic full orchard. Scoped one-day hand irrigation spends
owned local finite collected rainwater, only under suitable conditions,
retains prior hazel and old schemas. Actual berry789/789, projection,
expiry, real UI and irrigation167/167 tests; common owner advances
cultivation before daily quota processing. Two genuinely missing herb
seed-stock art props placed in creation queue, not yet counted.

Independent actor visual cache reuse (29/29 root; same pose/playhead,
skip idle duplicate presentation updates, no altered biology). Prior
paired host medians 71–74% fewer forced-full visual application costs;
identical matched GLES view and draw/triangle evidence. Vegetation
uniform dedup (2770/2770 root, same GPU appearance and wind phase),
observed host p50 low9 vs13µs and high bounded checks, no additional
shader/mesh or stock. Android physical performance remains unverified.
V14 root 25 focused test scripts exit0, additional 18 mouse UI checks,
strict Android helper15/15. Exact raw receipts under verification/overnight.

V13 remote host-integration diagnostic (run 52387817008): actual
371/371 shared-world visual-budget assertions passed, but Godot dummy
renderer emitted three material-null errors on teardown. Reproduced on
root with actual 100/1,000/10,000 populations (not masked). Releasing
per-instance overrides while the mesh is still valid, holding the material
resource until queued node destruction, and performing ordinary detach +
queued free fixed all three repeated 371/371 runs without diagnostics.
The production native view uses the same bounded retirement helper,
without synchronous render waits. No active appearance/recipe/source
change; strict CI still rejects errors. V14 tests retained all assertions.

## V15 — regional processing, exact seed crops, economy view and practical clothing

Independent catalog 519 recipes / 2370 resource definitions; 14 additional
working routes on top of 505. Actual 175/175 regional and 254/254 household
checks: genuine forest/shore raw stocks, reed sorting/fiber/thatch consumed
by an actual raised cache construction, forest fruit and nut processing,
seed-only elderberry recovery, and existing wood camp fuel processing.
Canonical prior recipes retained; exact ten historical cohorts, 28,952/28,952,
compact 65,491 B manifest; no fake raw output/automatic stock.

Flora revision8 uses separate mature seed banks for exact `nettle_seed`
and `plantain_herb_seed` (herb, not banana); preserve 1,652 older signed
spatial rows and existing rev0–7 contracts. Actual 3,815/3,815, finite
seasonal mature seed stock, distinct leaf stock, day140 sow→day240
finite first leaf harvest; actual seed UI15 and real original plant mesh
projection13. Earlier irrigated rev7 save preserved; actual mixed new
herb + prior irrigation union14/14. No newly unlocked era or fabricated
stock. New seed props are separately tracked pending until verified art.

Independent Economy dashboard is a read-only presentation of actual
owned available/held/local stock, actual latest receipts with exact
game-hour and source/profile/recipe navigation, and production target
progress. Pending output explicitly not owned. Genuine 8-day
construction/production/storage/repeat scenario 112/112, actual physical
640×320 and 1600×720, final software GLES full 3D and 25 chunks, 6
screenshots. Fixed compact layout after initial visual inspection; actual
readable scroll body approximately169/340 physical px. Bounded revision
projection, no work while closed/unchanged, no mutation of stock/authority.

Three *existing* non-founder human visual archetypes refined in the
single Blender art lane (adult male 02, elder male01, elder female01).
Actual fitted woven vest, shoulder mantle and asymmetric wrap, all
clothed. Source318 assertions, 90 sampled actual poses zero recorded
garment self/undercloth/inter-component contacts vs2,463 original,
binary1,440, actual Godot69,219 with original rig/R1 and locked clips,
three R0 meshes8,974/8,870/9,084 tris, original R1 500 each; 6 new ETC2
textures262,536B, +401,996 raw GLB bytes, no added primary identities.
24 actual matched renderer views including six walk comparisons.
Root combined presenter83, all citizen visuals, cyclic animation and
render-budget checks pass. Historical f490 comparison re-run in the same
single model workflow, not separate simultaneous art tasks.

Integrated developer APK V13/V14 issue: all three native gameplay
Android runtime cells had actual successful native steps; independent
smoke then timed out because the native staging script *replaced* the
independent observational probe. Fix retains both probes and explicitly
suspends/reset independent-only sampling in native scenes. Exact root
actual dual Linux stage verified native five-founder save/load and
independent real menu→world→25/25 chunks, 40 animals, 1152 plants,
no missing packs, return to menu. Both distinct mandatory Android ADB
smoke paths remain; no fake success criteria. The integrated CI now
also runs actual independent host stage verification before APK export.
Physical low-end Android remains unverified.

Native completed-day weather observer published OriginAI
`33020999be6d9322372675cea72cb85af9d36e24`. Entire unchanged official
gate exited0 (326 Rust passes, 2 previously ignored, strict fmt/Clippy,
C++3/3, independent C32-seed reports, Python37, full actual shared-world
benchmarks and traceability); first retry after environment disk-full
disabled debug symbols only, no test weakening and release profile
unchanged. Current exact host release sha256 5872fa28… . OriginFall
uses one bounded actual completed native day/chunk receipt, not
independent climate inference; no extra authoritative fields or time.
Actual 107/107 scene and 36/36 optical fixtures, canonical day0 6mm,
day1 3mm, day2 zero/zero particles, restored day1 receipt and hash exact.
Mapped seed42891 actual rain and 16km same-day source change, exact
outer chunk and actual source lineage. Matched host GLES storm/rain
one extra draw (420/294 tris close), zero far draw, correct native
hashes; no invented water/snow/weather direction. Actual 214,959
agent regression checks green; root all native focused tests clean
after correcting one misspelled test path, HUD421/management243,
expansion37/touch18, native reuse149 and motion15. New separate short
ADB weather receipt gate tests actual canonical and mapped native
checkpoints, 16 host-side helper tests. Physical Android unverified.

Two NEW individually named, independently placeable original Blender
stock prop primaries PRS-000201 Nettle seed stock and PRS-000202 Plantain
herb seed stock (exact canonical `nettle_seed` and
`plantain_herb_seed`, source PLT-000042/061). Actual R0/R1/R2
1306/294/138 and 1114/230/74, shared original PBR, 128px individual icons,
actual Godot 3,212/3,212 geometry/native imports and 26/26 profiles.
Two ✅ in both trackers. Checked unique primary count 4,242
(4,104 noncitizen plus 138 citizen); 4,136 noncitizen profile rows
including 32 dedicated juvenile variants. Strict validator now reconciles
citizen registry separately (negative duplicate/missing CIT checks reject).
Icons are active in the resource/profile lookup; prepared stock meshes
are not fake natural scatter or automatically instantiated world stock;
the art workflow verifies all six LODs separately to avoid adding unused
runtime geometry to the current Android preview. No added recipe/resource
IDs or ownership grants.

## V16 — real maintenance, crop and animal care, native stock desk

522 recipes / 2370 canonical resources; new existing authored River Pebble
Collection Station (BLD-000162, 115th real independent definition).
Dry slope/flood assessment and actual nearby reachable geological
source within96m; no invented stock. Actual 268/268, day49 5 completed
structures, 48 finite external receipts; real two 20-gravel batches
support 12 path construction +2 repair with 6 stock remaining;
willow branch sorting to actual repair stock, small fuel drying.
Prior519 queued work and escrow restored. Exact original 2.16MB
GLB with checked R0/R1/R2 1038/472/240, five visual roles; no new primary
art. 522 exhaustive transaction tests and 31,881 historical cohort
assertions with eleven exact prior catalogs.

Processed elderberry seed route (existing 519 seed-only recipe to actual
owned seed) becomes a real independent crop. Day140 sow, seedling161,
730 suitable simulated days, matured actual day1683, first 18 raw fruit
harvest once. No edible grant or fabricated seed multiplication. New
nested schema5 only with actual processed-seed crop; prior1–4 unchanged,
old irrigation, herb, hazel and quota semantics retained. Actual463
and mixed historical irrigation/seed union41, old seed8 regression3815.

Adapter-backed managed duck hand care: one exact owned duckweed unit
debit, local dry serving at actual managed animal position, no instant
hunger change, real detailed/accelerated consume once, explicit expired
or terminal-event loss (no refund). Core145 + actual camera-ray UI15 +
actual moved-away expiry11, bounded receipts and cross-owner validation.
Ordinary canonical independent world still lacks approved husbandry
acquisition/technology; no fabricated pets/managed population or false
playable domestication claim. No feed/output unlocking or extra resources.

Reachable actual independent wildlife observation: real selected local
wild individual/group state, observe sex/lifecycle maturity/hunger/thirst/
fatigue with group caveat. Explicit history journal per species bounded
156, at most one local observation per game day, no hidden global
discoveries. New World Guide Observed wildlife mode preserves existing
resource/recipe/asset/dependency modes. Actual ray-selected woodpecker
day0→day1, journal30 checks, no stock/ecology hash mutation, save/restore
and invalid history rejection. No new asset or native ecology mutation.

Native Camp Stock & Uses desk: exact native 6 raw +15 processed
communal resource balances, actual 17 native recipes and tools, selected
camp capacity/status, exact ingredient/producer/supply navigation.
Latest≤20 actual processing receipt held-input summary explicitly partial,
not total; no native command until actual player executes existing flow.
Actual159/159 headless and Mesa GLES matched hash at day35; real day3
voluntary camp, day32 actual held1 wood, day35 achieved hand tool,
640×320 and1600×720 physical touch and accessible Close. Hidden/unchanged
does zero additional native read; no fabricated stock or duplicate owner.
Existing native management243, work68, recipe57 and HUD421 pass.

V14 actual Android API24 expanded chart installed correctly: exact source
b58e7a8…, exact native state54fa0b9… (matches Linux), exact 6561 visual
samples and 2048 actual rendered tris. Mandatory smoke failed solely
on raw Float32 elevation-grid byte digest (Linux fef2ab5… vs real API24
68f1ae8…), before wide checkpoint test could run. The new test explicitly
pins the separately observed exact API24 digest, retains exact source and
same-device wide save/restore grid equality; no wildcard or dropped test.
Evidence from actual run52390610072 artifact18090289029 preserved
in verification/overnight/v16. Android wide save/load is not verified
until updated CI executes. OriginAI completed weather actual all-four
GitHub CI 52392623220 passed.

## V17 — original mobile navigation, material choices and detailed fauna

Actual revised full-screen world menu separates four genuine modes
(native canonical, independent planetary sandbox, checked geographic and
seeded geographic experiments) and exact existing saves. Sticky Saves /
Modes navigation, readable 44+ physical targets, full labels, unchanged
save/seed/node names and behavior. Actual 146/146 headless and Mesa
GLES, 30 genuine signal routes at 640×320,960×600,1600×720 and 100/150%
accessibility; prior premium342, stretched24, native15, actual seeded18
and unchanged original test_main_menu (base font18) pass. Real
menu-managed 640px Menu physical tap opens actual leave confirmation;
standalone test scene intentionally lacks Menu.

Explicit materials for two existing Stone Age designs only:
Raised Basket Cache original2 river pebbles vs chosen3 cobble; Basket
Weaving Hut original4 river pebbles vs chosen5 cobble. Player picks
actual quote, original source/definition/era/stages retained, exact chosen
stage requirements persisted immutable, no automatic material substitution.
Actual168/168, real finite cobble source, day23, exact escrow/cancel/replay,
original schema3 unchanged and new4 only chosen alternative. Compact
Site Review presents actual chosen plan, safe orientation/shortage/
verdict, three 48px Rotate/Plan/Cancel actions alongside map/ghost,
same owner review ticket and actual Projects on accepted order.
62/62 actual headless and GLES with exact owner hash; existing HUD751,
both physical phone sizes. No invented build, no changing stock rules.

One new exact wild bird feather prop PRS-000203, original Blender source
and three independently placeable LODs948/276/88, 868416B GLB, actual
3 ETC2 maps524484B, exact 128 icon. Actual Blender40, binary53,
Godot848 model/14 profile; static total4,243 unique primaries
(4,105 noncitizen+138 citizen,4,137 noncitizen profiles including32 juveniles).
Actual source game now has finite passive seasonal feather shedding
from an existing mature wild bird, first eligible elapsed day3, mild
dry actual land and seasonal rules; at most one/bird/game year, 14-day
expiry, bounded active128, exact site+population identity, no automatic
inventory. Actual ordinary wild owl/woodpecker world emitted two
with stock0 on day3, explicit mobile HUD pickup1, exact expiry on day17
in fork, restore and malformed receipt rejection31/31. Exact icon
only, no unrelated poultry/down alias or new recipe/food behavior.

Three existing large fauna close-only appearance refinements: horse
PAN-000023, African elephant FAU-000001, Bengal tiger FAU-000004.
No replacement of original standard R0/R1, original native rig/15 clips
and all 3105 raw channels exact. 8360/8328/7146 triangles and actual
imported 5791/5634/4958 vertices, original PBR texture detail, 9 actual
ETC2 maps4719180B, optional GLB total6534292 B. Actual 12837 binary,
108 Blender source,3499 Godot native skin with95760 samples and
18 matched before/after renderer views. Root actual selected-close
runtime132/132 and earlier adult6 gates pass; exactly nine adult
allowlisted variants, single optional selected-near mesh/cache, no
normal-view or far/juvenile fallback increase. No extra primary count.

Mapped native ground Detail optical refinement reuses original third
mipmapped texture sample, fixed rotated two-metre scale, no new geometry,
textures or uniforms, only near explicit Detail. Exact controlled actual
GLES15, surface5253, chunk295. Actual matched 9 views: identical draw/
triangle/tile/native state hash, Performance/Balanced four views pixel
identical, far900m at most six pixels differ by one. Close visual ground
detail clearer. Host software timing confounded by shared load (not
physical speedup or FPS). No fake water or traversable mixed chunks;
actual dry source eligibility preserved.

Actual integrated 10T km² source planet atlas for verified mapped modes.
Terrain drawer shows actual regenerating equal-area 1000×500 sphere,
actual 16,942 named geography locators (3 oceans,325 mountains,653 rivers,
884 combined lakes incl342 freshwater,5683 forests,3452 caves,5942 rocks).
Bounded image+coarse codes, compact named locator search, explicit
source anchor and active checked local chart. No native discovery/
movement/stock/inhabitants outside 9.6/16km checked source; 7894 deposit
locations not exposed. Actual agent 142/142 and combined root 136/136 (bounded per-frame search slice count varies) including 640/960/1600/2400 physical
tap/pinch/drag/search, Close/Back and previous viewport state, actual
fixed/negative seed, original/wide source/save/restore exact hash
camera/time. Normal planar mode no false globe. Actual UI bug found and
fixed duplicate inherited Back handling, not hidden input errors.

Added mandatory actual Android independent atlas smoke (same APK) and
stage actual host physical 16/16 test: actual reference 25 chunks,
1000×500 map texture, visible split, expanded opaque map disables
hidden 3D only, zoom1.6, drag maintains local camera and accepted
points0, Close resumes same local view. Separate short marker, bounded
developer-stage observation stops on completion or time limit, no
owner calls. Python smoke17 tests. This checks actual interaction, not
physical phone FPS or native worldwide simulation. Android wide grid
digest pinned exact observed API24 value repeated in V14 AND V15
actual native run, same exact source and state, same min/max/6561.

### Actual V16 Android matrix — all four jobs succeeded
Run 52394992913 actual exact integrated developer APKs; verified native
and independent world on API24 x86_64, API30 translated armeabi-v7a and
API35 translated arm64-v8a. API24 real generated chart also successfully
extended and restored separate day1 16km checkpoint, state
54fa0b9ec6a5a6c9de0b420cfa8a6b953ee3084851925069bd415d6a0b325fdb,
actual 6561 visual samples, exact grid68f1ae8… identical across expanded
save/load (no skipped step). Generated-mode total PSS184056KiB.
Native close 8-second observed process intervals: API24 26.36 FPS
(179341KiB PSS, p95 51.861ms), translated ARMv7 50.87 FPS
(374695KiB, p95 30.808ms), translated ARM64 28.22 FPS
(555454KiB, p95 65.563ms). Independent world PSS280344/473192/738457KiB.
All actual emulator runtimes passed; x86/ARM64 process interval below
35 target, optimization continues, physical 3GB Android FPS not verified.
Exact receipts summarized in verification/overnight/v17/v16_actual_android_matrix.json.
V16 standalone preview and host integration also passed; latest complete
independent CI may still be executing.
