# Mobile settlement workbench

A presentation-only city-builder workbench for the native Godot landscape scene.
The design uses quiet green/stone tones, a readable status header, a thumb-accessible
bottom action dock and a scrollable contextual workbench. It is original UI, not
a reproduction of a commercial game's interface or assets.

## Navigation

- The top band keeps the existing map, world commands, simulation status and six
  exact local-stock counters. These display Maple logs, Oak branches, Pebbles,
  Reed fibre, Hazelnuts and Rainwater (raw, not potable). Numbers are available
  workshop units, not global totals or converted physical weights.
- The bottom dock opens Build & craft, World guide, Gather nearby, Cultivate,
  Status and the existing clock control. This separates strategic actions from
  environmental reading and avoids covering the bottom navigation with a panel.
- Build & craft opens one contextual workbench, organized into Build, Projects,
  Craft and Stock. Existing construction, maintenance, rainwater, production,
  cancellation, stock lookup and command feedback controls remain available.
- Build has a role filter derived from actual construction roles and a
  name/era/ID search. Conditional/locked definitions are not represented as
  unlocked merely because they match a search. The quote continues to enforce
  the authoritative site's verified terrain, materials, clearance and era rules.
- Choose the blueprint, move the camera site, choose orientation or rotate by
  90°, read the site assessment and available/missing materials, then Confirm
  blueprint. Changing tabs or closing the workbench clears the render-only
  placement marker. No preview or filter grants permission, places construction,
  consumes inventory, advances time or bypasses a rejected command.
- The existing side panels and native input routing are retained. Every
  visible player navigation tab is touch-sized, and the explicit Close button
  returns to the terrain without requiring a system Back event.

Stock reads are bounded to six identifier lookups every 250 ms through the current
session provider; missing/unready data displays an em dash rather than invented
stock. Existing production and resource owners remain authoritative.

## Evidence and limits

Godot 4.8 headless actual-scene tests:
`tests/verify_world_hud_layout.gd` exercises original input, status, map and card
layout at four landscape viewport sizes. The additional
`tests/verify_mobile_workshop_navigation.gd` exercises the real building registry,
filters, cardinal rotation, tabs, available-stock provider and finite tree
gathering; navigation does not create buildings or change stock.

The current workbench is a real player interface, but it does not implement
additional simulation capabilities or guarantee physical Android frame rate.
Host visual screenshot was unavailable in the headless environment. Physical
Android display/cutout and touch acceptance remain necessary; no screen-pixel
render or hardware performance claim is implied by layout tests.

Design references (concepts only):
[Banished](https://shiningrocksoftware.com/game/) for survival, settlement stock
and construction coordination; [Settlement Survival](https://store.steampowered.com/app/1509510/Settlement_Survival/)
for categorized development and civilian production/logistics.
