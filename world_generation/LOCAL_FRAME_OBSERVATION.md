# Phone-only performance observation
The existing World Status dialog now has an explicit **Start 15s test** and
**Copy report** action. Enter the actual world, wait for the life/workshop and
at least one terrain chunk, open Status, start the test, then continue playing.
After 15 seconds open Status again and press Copy report. Pasting elsewhere
is the player's voluntary action; there is no network transmission,
permission prompt, automatic benchmark, log-file upload or LLM dependency.

The local bounded host collects monotonic process-frame interval times only
during the requested observation, max2400 samples; computes actual observed
intervals/s and p50/p95/p99/max. Records current seed, graphics profile and cap,
loaded/pending chunks/decorations/animals, current world readiness, simulation
speed/zoom and engine allocator current/peak bytes, renderer and OS. World state,
graphics quality and speed are not changed. A focus/pause interruption invalidates
unfinished samples instead of reporting a false steady figure. The report
never claims a physical device automatically: an emulator also says Android.
These are process/frame submission intervals, not GPU timing; Godot allocator
bytes are not process total RSS/PSS; a single run doesn't certify a 3GB device.

Actual Godot 4.8 headless 17/17 assertions tested exact synthetic percentile
math separately, real reference-world menu and button flow, actual 15-second
observation (864 measured intervals,15.000912s in that host run), workload
and display identity, unchanged stock, readable results and enabled local
Copy report. No headless clipboard access during QA, no physical FPS claim.
