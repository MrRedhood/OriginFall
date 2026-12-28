# Inspection-only early wildlife close detail

This presentation feature does not add species, biological state, population,
behavior, assets to the canonical native world, or ordinary fauna geometry.
Three separately staged optional runtime GLBs provide close art for the
existing adult wild boar, deer and rabbit IDs (FAU-000029–031). R0 and R1
packs retain byte-identical checked paths and hashes. The new registry is a
visual-only mapping with strict separate asset paths, actual triangle caps and
checked SHA/size; no automatic fallback to HQ source art.

On the independent planet preview, choose Detail graphics (auto quality
also must remain at effective Detail), zoom to 55 m or less, and tap a
currently visible live adult of one of these species. The rendered animal
must be within 45 m of the camera's local focus and eligible for the existing
near-rig budget. The ordinary model stays visible while one optional pack
is loaded on demand; no optional pack request occurs in ordinary startup or
unselected views. There is at most one extra-detail representative with at
most 8,500 measured triangles and one independent optional pack cache.
The existing two-request global pack limit and ordinary pack LRU remain.
Close mesh binds to the same existing skeleton, actions and clip names;
source action, location, ID, scale, terrain/water pose and pause flags remain
the ecology owner's unchanged inputs. Close geometry replaces, never adds a
second visible model. Current clip phase is retained on promotion when
the clip and action sequence agree. No new behavior or motion is inferred.
Deselecting, changing quality/zoom, leaving the inspection radius, opening
the planet map, changing world, death, or a non-adult/far model removes or
invalidates the optional tier; stale asynchronous tickets are consumed,
not recached. A missing/invalid close asset falls back to the ordinary model.
No altered camera limits, no extra skinning beyond one close animal.

Godot actual imported final art SHA QA on Linux:
- 57 dedicated renderer assertions, including actual individual close models
  (8,136/8,142/8,172 triangles, 25 bones, checked walk/walk/hop clips and
  sampled bone motion), unchanged R0/R1 meshes, infant/juvenile and dead
  exclusions, one active close rig, async request races, and cache/rig release.
- Full real seeded scene tap test pans to actual wild deer
  W:20261227:1584940:1265867:4 and ray-selects its existing profile. All
  quality changes occur through actual profile controls. 28/28 assertions
  passed: zoom/downgrade, reopen via the restored standard mesh, map opening,
  one actual 8,142-triangle actor among 11 visible (3 near), no extra startup
  requests, and exact ecology state hash/projected rows unchanged during
  paused inspection. Host first optional load was 168 ms on the final run
  (not a physical Android measurement).
- Existing live wildlife clock regression: 34/34 checks; movement, pause,
  calendar and resume remain authoritative. Additional regression tests
  include all 156 ordinary models: 1,373 measured animation actions, 343
  documented action fallbacks, zero failures.
- All 182 staged runtime GLBs resolved exact checked SHA/path/size,
  332,563,956 bytes total under the existing 377,487,360-byte cap. The three
  extra GLBs add 6,537,160 download bytes, but are not loaded until selected.
  These results are host validation, not physical Android FPS or RAM proof.
