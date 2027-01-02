# AS-F31 — Receipt journal

**Future prototype — not integrated**
Baseline `8a5eff732c53d4022d45c775a63386799b37a420`

Appends checksummed transfers with sequence and predecessor identity. A checkpoint is atomically replaced before log truncation. Reopen validates initial ownership and every transfer, tolerates an identical pre-truncation prefix and quarantines the exact damaged suffix. A corrupt checkpoint requires recovery.

Run from the repository root with Python 3.12 and assertions enabled.

```sh
python3 future_work/astra/F31/run.py
```

## Limits

Single writer on a local POSIX filesystem. Compaction keeps all history in the checkpoint so storage and replay still grow with lifetime transfers. V1 and V2 are fixtures.

## Next step

Test crash injection across file and directory sync boundaries and page immutable history before integration.
