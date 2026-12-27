# Actual construction panel retry at a safe site boundary
A player can open the construction card while the bounded ecology scheduler
has partially processed a tick. The existing authoritative site check correctly
refuses to read inconsistent state, but the card previously retained its
"Wait for authoritative plant state and game calendar" refusal until another
selection/camera movement/day change refreshed it.

The card now records only that exact transient condition. The world host retries
the selected site when the genuine existing ecological and workshop boundary is
safe, even if the day and camera did not change. A completed background
geography job retains the existing refresh mechanism. Persistent failures
(such as a bad measured geometry manifest) are not blindly retried; placement
is never enabled without the current actual owner assessment.

Actual Godot 4.8 real menu test: a genuine budget-one animal update leaves
pending work, the UI disables placement, the existing scheduler completes the
tick, and the card automatically displays the real outstanding Maple
obstruction without a new click/camera change. Current actual18/18 UI assertions
passed, including one real source transfer (240 units), rotated blueprint and
safe teardown. The earlier independent-scene test was intermittently racing
this boundary; it now pauses automatic speed during its explicit day-0 test,
waits for genuine completion and remains strict about the actual placement.
Actual29/29 independent scene assertions then passed, including real gather,
finite stock and elapsed four-day construction. No extra materials or authority.
