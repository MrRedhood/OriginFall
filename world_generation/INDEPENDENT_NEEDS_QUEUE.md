# Independent settlement needs queue

The independent local workshop adds a compact, touch-accessible **Needs** control alongside the existing map, status and menu controls. It is a management/read-only presentation of the current manual-workshop state; it does not claim to represent OriginAI residents, finances, population needs, autonomous job assignments, unplaced blueprints or unsubmitted recipes.

- The badge counts actual queue entries requiring attention: a project's current unreserved stage has insufficient material, no crew is assigned, a genuine ledger blocker was reported, a finished structure has condition below the established operational threshold, a launched production job has no crew, or its committed output cannot fit the stock limit.
- Other planned, constructing, repairing and active production entries remain discoverable; the panel prioritizes needs requiring attention and shows the exact counts and an explicit truncation label if more than 16 entries exist.
- Required amounts are per current stage. Each row compares the current owner's available inventory; it does not reserve stock or sum competing project deficits as if independent quantities were guaranteed.
- The authority copies a bounded snapshot only on changed complete owner/day/workshop revision; the HUD performs its cached readiness refresh every 750 ms, or on explicit open. Partial-day work is reported as waiting, not published as a completed state. No scan of historical production jobs is needed for the live queue.
- Project and craft buttons navigate existing workshop controls using exact persistent IDs. An active job older than the 24-entry history page can be selected explicitly using the existing validated copy-only job projection; the page stays bounded. Old owner IDs and now-cancelled jobs fail safely.
- There is no second inventory, crew grant, automatic construction, cancellation, stock transfer, or dismissal that hides a persistent real shortage. Save schemas and native OriginAI simulation are unchanged.

## Evidence

tests/verify_settlement_needs.gd: actual Godot 4.8 host check, 126/126 passed. Includes 20 valid projects with cap16, independent per-stage deficits, read-only snapshot and copy isolation, actual reserved stock, pending boundary rejection, two completed canonical workstations, older active job outside 24 recent history, genuine paused and output-blocked jobs, transactional cancellation, real independent planet catchment planned without grant, and physical-input navigation into exact project at 640×320, 960×600, 1600×720 and 2400×1080. All queue and action buttons are verified at 48 physical pixels or more. This is not physical Android FPS evidence.

Existing regression: construction 599/599; production view boundary 317/317. Actual world HUD 751/751, mobile workshop navigation 274/274, workbench theme 423/423. Actual Linux Godot GLES3.2 Mesa llvmpipe render 23/23 with visually inspected 640×320 and 960×600 screenshots. The exact first-stage shortage and project-navigation action remain visible without mandatory scrolling in the narrow screenshot; neither represents a physical-device performance measurement.
