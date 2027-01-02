# Local wastewater service

The independent V2/V3 sewer owner is wired into ordinary research, construction,
command, calendar and save authority. Existing bathhouse, sewer lift station
and wastewater/sludge yard are the exact supported endpoint types.
This is a single-route settlement service, not a full distributed utility grid.

## Player workflow

Complete and maintain the three researched buildings. Select the sewer lift in
the ordinary building inspector (no district planning mode is needed), and
choose **Review local pipe route**. The lift is fixed; bounded nearest
candidate search chooses a reachable completed bathhouse and wastewater yard
on suitable dry terrain, with each leg at most 256 m. The review gives actual
ceramic pipe units required, available and missing. Confirm only when funded.
Review itself never changes stock. New confirmation binds all three exact
endpoints, the completed calendar day, the bill and current inventory revision;
a stale or forged review is rejected without debit. The original command path
remains compatible with existing scripts and saved histories.

All three connected endpoints show actual daily capture, uncaptured flow,
treatment, accounting outflow and finite lift/raw/treated buffers in their
inspector. The selected connected lift also offers a separate review and
confirmation to close intake permanently. No further wastewater enters after
closure; remaining wastewater drains when both route legs and endpoints are
ready. Only when completely drained and retired may those actual paid
endpoints be demolished by normal construction rules. Installed pipe units
are never recovered or duplicated. This route cannot be installed twice.

## Scope and receipts

- Two bounded route legs (1–256 m each) are checked against actual terrestrial
  terrain at <=8 m intervals. One ceramic pipe stock unit per <=4 m route
  segment is consumed once using an existing ordinary inventory reservation.
  This is abstract game routing, not sanitation-engineering guidance.
- Only actual named bathhouse wash visits and the exact consumed hygiene-water
  receipt contribute wastewater. Each wash at the selected bathhouse
  contributes two abstract accounting units. Latrine and herbal services do
  not contribute. No duplicate water charge occurs.
- Lift cap 16, yard raw cap 24, treated cap 12. Transfer <=8, treatment <=6 and
  outflow <=4 units/day. The opening + captured = closing + outflow balance
  is conserved. Uncaptured units are reported. No potable water, fertilizer,
  sludge stock, pollution cleanup, health bonus or engineering certification is
  credited. Electric pump consumption and staffed treatment work are not yet
  simulated.
- History keeps at most 2,048 dense days. At that limit intake closes; bounded
  positive tail records allow retained mass to drain. Older paused states
  retain their actual history and are not retroactively credited with drainage.
  Ordinary session restore validates the paid route, exact current per-site
  hygiene receipts, bounded balances, flow arithmetic and endpoint demolition
  chronology. UI quotes are transient and add no save fields.

The lower network owner test verify_city_sewer_network.gd and ordinary session
fixture verify_city_sewer_connected_session.gd include actual selected-building
review, funded install, closure, retained mass drainage, save/replay, history
tampering and authorized retirement demolition. The explicitly identified
finite developer fixture credits are not present in shipped gameplay.
No physical Android performance claim.
