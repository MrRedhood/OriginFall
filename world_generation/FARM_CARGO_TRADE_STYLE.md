# Farming, wilderness, cargo and trade panel presentation

This is an original OriginFall management-desk visual pass. It follows the
cream/teal hierarchy of the project's current HUD and the general compact
city-management style of Settlement Survival, without reusing its artwork,
text or proprietary UI assets.

- Fields show three small progress meters derived exclusively from the
  selected actual cycle's sow, growth and harvest fractions. With no active
  cycle they are absent; planted-seed availability is a separate meter
  reflecting currently owned stock and the exact required amount. These are
  read-only indicators, not simulation timers. All weather, research,
  seasonal, emergency cut, labor, planting-stock and capacity restrictions
  continue to be shown in the original detailed fields and control states.
- Wilderness search / animal escort and orchard screens have matching teal
  sections and original game icons. Existing exact pending-area report and
  cancel action remain; crop/tree juvenile and fruit-growth meters appear
  only where an observed denominator exists. The panel does not create
  livestock or change husbandry; individual pen/care settings remain in
  their existing building inspector.
- Cargo retains the five original assembly/carrier/route/replenishment/job
  sections with exact material prices, capacities, worker shifts and
  distance-from-source progress. Empty cargo reports have no filled
  progress bar. Human-readable depot, carrier, delivery and lot captions
  replace internal prefixes in the normal interface; numerical identities
  remain only as useful disambiguation, with exact IDs in owners and picker
  metadata. Return travel continues to reduce distance from source.
- Goods barter and OriginCoin sale/purchase desks use the same visual
  sections and separate readable status/price cards. No automatic quotes,
  approvals, balance changes, prices, currency minting or trade routes were
  added. A regional delivery is labeled by its real delivery number;
  confirmed quote tokens retain its exact arrival ID internally.
- Controls retain or increase the existing touch floors. The new field and
  cultivation controls compute the actual window transform for a 48px
  minimum logical equivalent, and dropdowns avoid forcing long IDs into
  the available width. Existing scroll access, exact resource selection,
  quote invalidation and input tickets remain unchanged.

Verification: original farm/haul/replenishment/terminal tests retain their
owner, price, stock, save, and job assertions; focused additions validate
observed meter values and that human labels retain exact selected metadata.
Physical device visual and performance acceptance remains separate.
