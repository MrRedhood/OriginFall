# Exact AG-A03 review ledger and closed-loop candidate queue

This is a planning-only companion to the untouched historical AG-A03 triage generator. It does not change runtime effects, unlocks, asset profiles, builds or the compiler. A keyword match means an unverified hypothesis rather than an approved owner.

The first 40 exact dispositions are pinned to the original proposal and the actual owner acceptance report. The live compiler independently confirms accepted playable IDs and reviewed reference-only IDs. The accepted two must not re-enter the queue; the 38 reviewed reference-only plans are suppressed without becoming playable. The exact reviewed profile record identity, proposal and evidence file hashes, unique ID sets and compiler classification must match. A changed profile/evidence/status or partial batch fails closed. Blocked reasons describe the historical review; a later owner implementation requires explicit updated review, not an automatic claim inferred from filenames.

Reproduce from repository root after refreshing the authoritative compiler fixture:

```sh
python antigravity/tools/ag_a03_review_queue.py \
  --repo-root . \
  --review-ledger antigravity/integration_proposals/AG-A03-reviewed/review_ledger.json \
  --out /tmp/ag-a03-next-unreviewed.json
python -m unittest discover -s antigravity/tests -p 'test_ag_a03*.py' -v
```

Output is a separate report (stdout default); an existing file or a repository path is never overwritten. Add only complete exact reviewed batches with pinned proposal, evidence and optionally separate additional evidence; use the supplied schema. Re-review when underlying authorities change, then regenerate the compiler and update the reviewed disposition in one controlled change. No new gameplay promotion follows automatically.

## Current closed-loop evidence (2027-01-01)

Current compact compiler manifest SHA256 `7b052a9f6f7680997a3d515b64a6ef12251b9cd557b905549b1154e9aafa95bf` contains 859 playable and 1,505 reference-only plans. Fresh raw AG-A03 triage emits 121 name-keyword hypotheses; it remains unchanged for historical reproducibility. After the first 40 exact reviews, two accepted playable paths were absent from the reference list and all 38 blocked reference plans were suppressed, leaving 83.

The second cohort's exact ordered 83 IDs are preserved in `cohort2_proposals.json`, independently derived from the current unreviewed queue and matched against the exact regenerated raw proposal document. The separate [83-plan disposition report](../../../docs/production/ag_a03_cohort2_disposition_20270101.md) records 72 blockers and 11 deferred civic cases; the [independent civic closure](../../../docs/production/ag_a03_census_archive_review_20270101.md) resolves those 11 as blocked with exact authored footprint and owner evidence, without promotion. Both reports and machine evidence are pinned to the second ledger batch.

Verified after rebuilding following cloud interruption:

```
AG_A03_REVIEW_QUEUE refs=1505 hypotheses=121 accepted=2 blocked=121 suppressed=121 unreviewed=0 batch=0
Ran 16 tests; OK
```

All 121 current keyword hypotheses have a reviewed reference-blocked disposition; the earlier two accepted plans are separately tracked. There remain **1,505 reference-only plans**, including 1,384 other reference designs not classified as these name hypotheses. Zero next candidates means the reviewed name hypothesis queue is exhausted, not that all reference assets are reviewed or operational. New evidence and an explicit owner review can reconsider a blocked plan; the historical proposal and report files are not mutated. No new runtime plan, asset, resource, source-chain witness or technology has been added by this tooling.

### Explicit re-review: WTR-000023
The combined developer candidate now has 861 playable and 1,504 reference plans (the distinct new census alias preserves the historical BLD-006851 reference). Original WTR-000023 moved from historical reviewed-blocked to accepted developer-only raw-water custody after exact measured source/placement, paid research provenance, conserved transfer and save evidence. The historical cohort2 evidence remains immutable, and the effective ledger now pins the separate [explicit acceptance evidence](../../../docs/production/ag_a03_timber_reopen_20270101.md). The deterministic queue result is 1,504 refs, 120 raw hypotheses, 3 accepted, 120 blocked/suppressed, zero unreviewed. This queue still does not review the other 1,384 unmatched references. Compact V1 remains unchanged.

### Explicit effective re-review at developer 091debc6

The [current exact re-review](effective_rereview_091debc6.md) preserves all 45 historical blocked reasons and updates only their verified effective dispositions. The independently rerun developer compiler confirms 1,387 playable / 988 reference-only plans, 19,691 checks and zero failures. The current queue reports 73 raw hypotheses, 50 accepted, 73 blocked, 73 suppressions, 0 unreviewed. These are current scoped effects, not claims of full named-feature parity. Earlier sections above remain historical snapshots.
