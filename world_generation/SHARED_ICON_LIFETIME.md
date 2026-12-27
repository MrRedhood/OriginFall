# Shared world icon lifetime and bounded presentation cache

The actual world preview now creates one ResourceVisuals provider and
injects it into the existing ProfilePanel and World guide. Each standalone
panel still accepts no argument and owns its isolated provider by default,
or accepts an injected provider. There is no global/static cache, no
resource or profile schema change, and no production/stock API change.

## Reproduced issue

At the current 17 atlas / 578 mapped-reference baseline, Godot 4.8 actually
loaded separate Texture2D objects for the SAME atlas when a player opened
APE-000001 in the profile and then in the guide. ResourceVisuals uses
CACHE_MODE_IGNORE, so independent cache owners could retain duplicate
decoded textures. The old profile close and guide hide also left
TextureRect.texture non-null.

In a repeated actual three-pack transition (APE-000001 in both views,
PRS-000118 in profile, then PFS-000001 in guide), independent caches held
four distinct real Texture2D instance IDs. Dimensions gave a theoretical
RGBA8 equivalent of 6,815,744 bytes (not a process memory measurement).
The inspected baseline log records both same-pack instance IDs and stale
hidden texture references.

## New ownership

- A world preview owns exactly one two-atlas LRU through its two child
  panels. Their provider is released on world teardown; no retained
  global cache across worlds.
- The actual profile to guide signal reuses the existing decoded atlas
  object for a matching tile rather than loading another object.
- On direct hide, inherited visibility hide, close or selection/page
  reset, the panel releases the AtlasTexture wrapper (texture=null).
  The underlying atlas remains in the bounded shared LRU only if still
  among the two most recent packs. Evicted and unreferenced textures
  can be freed by Godot; a tested weak reference actually expired.
- Guide retains selected asset ID and/or ordered canonical resource
  output IDs only. Reopening restores exact existing asset-first or
  resource/output fallback behavior without refiltering the list,
  rebuilding details, altering search/mode/page/selection, or
  resetting rich-text/list scroll.
- A directly hidden profile retains its selected display snapshot and
  restores its exact icon without invoking another inspection. Explicit
  Close still clears its selected profile/actions as before.
- Independent standalone providers and their explicit find/select
  reference operations continue to support existing isolated UI tests.
  Actual world actions open the visible guide, and closing/hiding
  either view releases its texture. No inventory, resource ownership,
  job, clock, site-quote, or authoritative state is accessible via the
  provider.

## Verification

The same real 3-pack transition with the shared provider has two distinct
atlas object IDs, theoretical RGBA8 equivalent **4,718,592 bytes** versus
the former 6,815,744 bytes (2 MiB fewer). This is a size estimate based on
actual texture dimensions and distinct object counts, not measured GPU
memory, process RAM, latency or physical Android FPS.

Real full world scene tests: 44 checks passed. The actual profile-to-guide
button reused the same atlas object; both hidden views retained no
texture, obsolete evicted atlas weak reference expired, and the shared
provider weak reference expired after returning to the menu. Actual
resource/recipe/asset icons restored deterministically. Scroll at 125 and
near the end at 1,038 was preserved, as were an actual paged-list scroll,
selection, profile near-bottom scroll and ancestor visibility restoration.
Authoritative production/construction snapshots remained exactly equal.
Standalone provider injection and default isolation passed.

Unchanged regressions, Godot 4.8 host:
- all 578 resource/asset icon references, cache cap 2;
- exact stock icon expansion 1,261/1,261;
- early stock profiles 100/100;
- 95 active construction icons 675/675 with exact source-evidence manifest;
- lazy World guide 11/11;
- civilian art profiles 190/190;
- all rich profiles 8,259/8,259 (4,082 reference rows);
- construction clarity 32/32;
- actual recovery UI 11/11.

No OriginAI repository access/integration, no asset count, catalog, save,
or simulation changes. Physical 3 GB Android device performance remains
unverified.
