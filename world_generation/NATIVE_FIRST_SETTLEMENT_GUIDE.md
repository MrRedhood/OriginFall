# Native first-settlement guide

A compact First steps control opens the original, read-only onboarding drawer.
The guide starts collapsed, hides the management drawer while open and never
covers both sides of the view. It can be hidden or dismissed with Android Back;
normal Back behavior resumes when the guide is closed.

The guide discovers stages directly from the current native projection:

1. No world: explain the canonical five founders, no supplies, tools or shelters.
   Point to the real top world controls; never start or load automatically.
2. Completed native world with no occupied camp: report actual autonomy policy
   and living population. Explain that time and voluntary behavior drive camp
   founding, without assuring the player a camp or a specific day.
3. Actual selected occupied camp and co-located adult: show exact native wood,
   stone and fiber stock versus the currently pinned BasicShelter material
   target, with missing amounts and the latest actual tracked supply receipt
   if it belongs to that camp. Navigate to the existing Settlement controls.
4. Real construction project/shelter: report actual native labor progress.
   With required materials, explain the existing construction proposal rather
   than post or reserve anything automatically.
5. Actual shelter: open the real Craft panel, show the authoritative hand-tool
   recipe input receipt, labor and skill, existing tool stock, and an actual
   open hand-tool job's progress and worker status when reported. Do not claim
   that visible prerequisites guarantee native acceptance.

Resident navigation, settlement navigation, Craft navigation and Focus camp
are the only navigation actions. Focus camp validates the current exact site
identifier, then calls the existing camera-focus method, not a travel order.
No guide action mutates population, stock, calendar, jobs, labor, consent,
policy, or world save records.

The BasicShelter material target is the pinned OriginAI 755e27c80d099bd76c646f42335fc87c7633245d
StructureKind::recipe() result in src/world_v3/settlements.rs: 10 Wood, 4 Stone,
2 Fiber, in native integer game units. The acceptance test explicitly verifies
the native escrow difference for all six raw-resource slots, so a future
engine rule change is detected rather than silently mismatching instructions.
The actual proposal still requires native validation and voluntary work.

The guide reads only a bounded copied snapshot when visible (up to four updates
per real second). Changed completed-idle state keys can query existing native
policy, one tracked supply task, and for a built shelter the 17 indexed
recipes plus a maximum 20-row processing page. It avoids querying during
pending work, autoplay or stale view boundaries. Unknown and unavailable values
are not shown as zero inventories. The native local geography and independent
spherical workshop remain separate.

## Local evidence

Actual Godot native-scene verification: 80/80 checks passed across four logical
landscape screen sizes (720×480, 960×600, 1600×720, 2400×1080). The real seed
20261227 started exactly five founders, a voluntary camp was observed on day 3,
a native supply task was explicitly posted by the test, material escrow was
verified, a shelter proposal was accepted on day 58 and completed on day 64,
and an explicit user-interface Craft proposal produced an open hand-tool job
with no assigned worker. These are measured scenario outcomes, never promised
gameplay timelines. Guide interactions and actual focus preserved the native
state hash; the guide withheld stale partial-day conditions.

Existing native management 243/243, time scene 72/72, menu 15/15, recipe 57/57
and voluntary founding 74/74 regressions also passed. These are headless Linux
native and UI tests, not physical Android performance evidence.
