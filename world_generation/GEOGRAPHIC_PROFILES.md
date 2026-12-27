# Geographic inspections and the optional World guide
The read-only visible-world profile can join an actual named deposit, cave entrance
or rock marker to the existing seed atlas. `geography_observed.gd` verifies the
catalog's current seed, source identity, exact asset and developer-only data.
Generated grade and depth are illustrative game-world estimates, not surveyed
recoverable quantities. Exterior cave entries do not simulate interiors.
Decorative terrain instances cannot masquerade as named resource deposits. No
new stock, extraction action, ownership or discovery is created.

The profile's **View in world guide** button selects the canonical asset
definition, not its mutable instance ID. It opens the existing read-only
guide without copying the live observation. Exact-ID selection can access a
later filtered page while retaining the existing 50-row page budget. Unknown
IDs preserve the current reference. Resource, recipe and asset search lists
are initialized only when their respective guide mode is requested; binding a
hidden panel does not traverse or copy recipe/resource metadata. Reopening
an existing guide preserves selection; rebinding invalidates old lists.

Godot 4.8 actual tests:
- `verify_geographic_profile.gd` 27 assertions, reference seed, exact visible
  deposit DEP-00002 clicked, matched generated atlas estimate, no stock/action,
  direct guide reference, full paging and unknown ID rejection.
- `verify_lazy_world_guide.gd` 11 assertions, all 2,368 resource and461 recipe
  rows exactly equal the prior eager indexes, all4,074 asset references,
  independent mode deferral and selected entry preserved. One host observation:
  previous equivalent eager indexing39,883µs; hidden bind8µs. This moves work
  to first use; it is not a device FPS improvement claim.
- `verify_asset_profiles.gd` 8,237 checks including actual visible asset,
  stable profiles and stock invariance.
