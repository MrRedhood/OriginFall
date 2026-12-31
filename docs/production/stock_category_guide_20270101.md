# Categorized stock inventory to resource guide (2027-01-01)

The live category HUD previously displayed every available/held resource
as plain text. A direct guide link existed only in the independent
construction Stock tab, so a player had to close this category, reopen a
different modal and find a stock ID again.

The existing category footer now includes a touch-sized exact resource
selector and Guide action. The selector uses only the rows returned by
the existing authoritative category projection, keeps exact ID metadata
and favors an exact ID search. Full stock lists/totals remain unchanged.
When more than 64 rows match, the player is explicitly asked to narrow
the existing search; the bounded selector does not load thousands of
menu entries or truncate the stock report itself. Empty/invalid results
disable the guide, and Stores & cargo mode hides both controls.
Selecting Guide revalidates the displayed choice, opens the existing
read-only World Guide for that exact resource, and closes the inventory
only if the open succeeds. No stock operation, new acquisition route,
research unlock or construction action is performed.

Actual Godot 4.8 verification against exact current e8093c8 runtime:
`CITY_STOCK_REFRESH_CACHE_QA checks=43 failures=0 resources=2583
iterations=400 uncached_usec=1009614 cached_usec=2622
uncached_snapshots=400 cached_snapshots=1 static_memory_bytes=426744561`.
The existing real stock-owner, reservation, replacement-owner, search,
category totals and cache tests remain intact. New verification uses
actual 640×320 and 960×600 physical-coordinate click navigation to
canonical oak_log, exact selector metadata, empty search rejection, and
unchanged inventory snapshots before and after navigation. Both newly
added controls measured ≥47.5 physical pixels with on-screen bounds at
640×320. Host benchmark only; no Android physical-device performance
claim. Existing asset and save files unchanged.
