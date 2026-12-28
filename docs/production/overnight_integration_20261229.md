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
