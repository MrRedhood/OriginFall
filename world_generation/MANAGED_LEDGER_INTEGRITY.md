# Managed animal admission and feed ledger integrity
A genuine controlled existing herd was admitted with 17 finite units.
The prior owner accepted a snapshot containing negative feed stock (-7).
The guarded restore rejects malformed/negative/nonintegral/nonfinite/excessive
quantities, missing/extra receipt keys, false receipts, invalid counters and
invalid home coordinates before applying state. Receipt IDs are bounded to
256 UTF-8 bytes and 50,000 permanent distinct admission records; no eviction.
Values cannot exceed exact JSON-safe integer 2^53−1. Rejected admissions
cannot create actors, stock or duplicate receipt entries. Existing explicitly
synthetic T/B lifecycle fixture ownership is retained only in test mode;
canonical mode cannot be toggled by a save and actual M actors always need
a real receipt. Existing valid legacy saves and exact finite ledger resumes
are preserved. This is structural validation, not cryptographic proof of
stock quantity origin in an old editable local save. No player husbandry
admission, stock replenishment or new assets are introduced.

Actual repro accepted negative stock before the change. Actual tests:
47 new assertions, 20 animal survival, existing animal ecology exact
8c13b08d… hash, 27 carcass integrity, 11 archive lineage and 600 ecology
archive checks all green. Existing managed locality behavior retained.
