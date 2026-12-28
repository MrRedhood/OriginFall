# Native canonical recipe workflow

The Craft management tab uses the canonical OriginAI v20 world already owned
by the native session. It does not open the independent spherical workshop or
map its 2,368+ resource IDs to native quantities. The native catalog contains
exactly 17 indexed prehistoric recipes and 6 raw / 15 manufactured stock
categories. Recipe amounts, skill, labor, tool requirements, outputs and
special-operation flags are copied from the actual public ABI. The guide does
not simulate later-era station/technology unlocks.

Select an existing camp in Settlement and a resident in Residents, then open
Craft. The selected recipe shows the exact raw and processed inputs and
available communal stock, native worker skill and labor units, outputs, and
known material/structure/crop/heat readiness. An eligible local adult
proposer is required; membership and other authoritative requirements are
checked by the engine on submission. The UI never assigns this proposer as
the worker. The actual offer API either rejects or reserves native stock and
creates an open job. Competing work, settlement membership, condition,
capacity, worker skills, tool availability, autonomous willingness and time
remain native decisions. A request can remain open, be refused or released by
workers, or eventually complete. Cancellation uses the native member and
reservation checks and cannot refund already completed work.

The job browser is paged over at most 20 retained native jobs per read,
selecting the newest page by default and displaying jobs for the selected site.
Previous/Next browse global retained IDs without an unbounded scan. Open jobs
expose actual reservations, progress, worker ID, refusal and release counts;
completed/cancelled jobs are displayed as such. Reads and commands require a
completed native day; the mobile UI also suppresses commands during play or
a stale view. Catalog metadata is cached per world, and visible panel reads
are limited to four refresh opportunities per real second and occur on actual
state or selection changes. No native ABI or save schema changes are needed.

## Actual host verification

Godot 4.8 with the calibrated OriginAI v20 library and existing native
session bridge:

    godot --headless --path world_generation -s character_qa/verify_native_recipe_workflow.gd
    godot --headless --path world_generation -s character_qa/verify_native_management_ui.gd

- 57/57 native recipe checks: exact catalog and material rows; absent site and
  insufficient stock refusal; invalid recipe/oversized history page; busy
  native partial-day rejection without state mutation; actual site/material
  discovery; actual isolated checkpoint replay; exact reservation,
  duplicate open offer rejection and cancellation refund; actual voluntary
  native labor, output, and irreversible completed job.
- Seed 20261227, canonical five founders, no starter inventory, enabled
  optional founding/reserve policies: real site founded on day 3. Posted
  native supply tasks gathered required wood, stone and fiber by day 32.
  A real Craft-tab request posted with worker 0 and progress 0, then
  worker 3 independently worked on day 34 and completed day 35. One native
  hand tool was added to communal goods. Continuation hashes matched through
  an open-job checkpoint; final hash
  `7027d097d5fc1f35fa813db700c57becc1ae38ed275fcda632f0bada40552523`.
- Independent canonical seed 2, also no starter materials or forced founder:
  a real processing proposal remained open with an actual worker refusal on
  day 86, zero progress, no worker and no fabricated output.
- Expanded existing mobile management input regression: 243/243 at four
  landscape sizes, including all four tabs, preserved camera gesture guards
  and read-only state hash.
- Existing native settlement 28/28 and native structure 237/237 pass with the
  same genuine game GLBs and native bridge.

Visual and CPU performance on physical Android devices remain unmeasured.
