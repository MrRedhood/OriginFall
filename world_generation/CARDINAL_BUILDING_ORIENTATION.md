# Cardinal construction orientation

OriginFall's independent construction preview now supports meaningful cardinal
rotation at blueprint placement, without creating any new assets, recipes,
inventory or population. No OriginAI source or runtime integration is changed.

## Player operation

Use the **Orientation** selector beneath Construction before placing the
selected blueprint. Choices 0°, 90°, 180°, and 270° are clockwise from the
existing authored default. Changing orientation resets previously accepted
site risks and selected obstruction, then reassesses. Site dimensions displayed
are the actual effective east–west width and north–south depth. A 90° or 270°
turn swaps the two; 0° or 180° preserves them. Clearing uses the same validated
selection at the current trusted world location. The UI cannot erase other
vegetation, grant materials, or bypass site clearance.

Once placed, the stable BUILD instance owns its explicit orientation and the
selected exterior (including frame/LOD/damaged states) rotates at its existing
site position. No redesign/replacement of the mesh asset is needed. The
existing picking transform uses the oriented real exterior and follows view
rebasing. Completed buildings do not rotate in place; such a future operation
would require new validated relocation/construction rules.

## State and placement

The authority supports command API 1 optional `orientation_deg` (default0 for
older clients) and explicit values only from the finite cardinal set. Fractional,
string, bool, nonfinite and unsupported angles are rejected before creation.
The construction save writer uses nested schema3; schema1/2 older records
default to 0° when absent. New schema3 requires the field. Legacy saves cannot
masquerade as rotated records. Canonical signed decimal seed behavior, checked
catalog fingerprints, exact materials and reservation receipts, identity,
geographic coordinates, calendar, utility ledger and prior save validation
remain unchanged.

Terrain sites and building spacing continue using the existing conservative
half-diagonal radius (not exact tight-fitting rectangular building collision);
the radius is invariant under cardinal swaps. Actual site vegetation assessment
and derived occupied-growth blocking use the oriented rectangle at the precise
stable coordinates. 90°/270° switch the long and short axes. Clearing,
occupation and cancellation remain transactional and do not invent stock.

The read-only building view protocol remains version1 with optional
`orientation_deg` (legacy provider default0). The local authority always
publishes it and the presenter independently rejects invalid explicit values.
An eventual native provider can supply the same cardinal scalar alongside the
existing stable identity and render-local position, without duplicating stock
or authoritative state. Godot applies clockwise yaw at model center, no
artwork copied into the provider.

## Verification

Actual reference seed 20261227, BLD-000132 Timber Drying Shelter 10.1×6.6m:
66 checks pass using actual world terrain, vegetation authority, construction
panel action, approved imported exterior frame mesh, real picking basis for all
four angles, unchanged position under rebasing, no additional stock,
validated new/legacy save restore and occupation across cancellation.

The full assembled reference preview clearance UI test uses actual 90° selected
shelter orientation, actual seeded Maple felling (finite 240 logs), current
trusted context, and actual placement only after clearance. Existing station,
occupied-vegetation, water and catalog save regressions remain independently
tested. See verification logs. No physical Android usability or FPS
measurement is claimed.
