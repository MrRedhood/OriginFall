# Resident fauna identity validation

The independent local ecology previously validated stable native/birth/managed
actor identities only on archival records, not active resident records. The
existing cold-origin proof has been reused for every restored resident actor,
after validating the archive's own shape. Native identities are checked against
their actual generated origin patch and deterministic admitted species/slot,
not merely against a plausible integer ID. Birth identities require recorded
birth event, legal offspring slot and persisted parent identity. Managed
identities require an admitted serial and known owner receipt. Synthetic T
identities continue to require explicit synthetic test mode. The stable ID
format, catalogs, save schemas, biology, prior legacy execution semantics and
normal resource/scheduling operations are unchanged.

Actual correctly checksummed full combined save mutation: a real resident
native W:20261227:2046348:9508038:1 was renamed to nonexistent slot :99
(including the matching precision-companion key). The Core18 baseline loaded
it as current. The candidate rejects invalid_components without swapping the
live owner or changing either the original valid or forged file bytes.
Additional actual checks reject an unadmitted in-range native slot, arbitrary
resident ID, synthetic ID in canonical owner, missing juvenile birth receipt
and managed actor with unadmitted owner. The untouched supported earlier
snapshot without precision records still loads. Actual test has 33 native
residents, two managed admissions, two explicitly synthetic parents and a
real 393-day accepted birth. Exact canonical state hash:
ac8a32290e3d230edda9f1bbb1be837219f37b674e8f1a496ba810a5b7eb3409.

The proof uses the same bounded per-origin temporary cohort cache already used
by archive validation: no second authoritative state, no full actor copies
introduced, no render runtime work. It checks admissible identity/provenance,
not an impossible historical replay of all past deaths, births, habitat
movement or entire planetary population. Existing saves that actually contain
invalid fabricated resident IDs are now rejected rather than silently repaired.
No OriginAI access or integration, no physical Android performance claims.

Godot Linux regression command:
```
godot --headless --path . --script game/tests/verify_live_identity.gd
```
The regression writes only fixed isolated QA paths in its dedicated XDG test
directory. The combined file fixture is generated through the actual reference
world and session owners, with a deliberately forged second copy, not a
synthetic grant of canonical inhabitants or production stock.

Verified Linux Godot 4.8 stable candidate: new 20/20 checks, archive
600/600 (4,094 resident test records, 5 archived native identities and actual
retired/re-materialized patch), archive lineage11/11, juvenile care105/105
(includes actual native asset clips), juvenile expansion76/76, survival15/15,
independent session32/32, combined save recovery55/55, actual menu recovery
11/11, exact legacy0/published flora1/woodland flora2 actual menu fixtures
29/29 each. Existing animal ecology, living ecology and natural gathering
all zero failures. Existing 365-day long calendar exact replay (budgets1/64,
three midyear save/reloads) preserved hash
6fc8d70596d23f078660097614c25d5d4f87fe5990c69e91f82b1190336b0adf,
production hash 1403f74a583e578a96c9f33a8b0bf6e24649bf6c01113bdaac7f8af0d6661b70.
Tests ran on a small isolated source overlay of Core18, using the existing
byte-identical current source and read-only imported runtime resources for
scene tests. No physical device benchmark.
