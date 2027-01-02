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

Test power loss on actual device storage and page immutable history before integration.

## Interrupted writes and recovery

Run `python3 -B future_work/astra/F31/recovery.py` on a POSIX host. Seven tests include six abrupt child exits, one after each file sync, replacement and directory sync during the two checkpoint operations. They also cover failed sync calls, stale prefixes, opening inventory mismatches, missing or outdated checkpoints and invalid field types. Process exits preserve the OS page cache. They cannot simulate storage power loss.

A verified checkpoint supersedes matching old records. A malformed suffix is quarantined before trimming. A valid sequence gap or predecessor mismatch raises `RecoveryRequired` and preserves the journal. Restore the matching opening state before retrying. Following a failed write, reopen and check the original receipt before retrying because a failed sync can leave the transfer visible. A completely absent checkpoint and empty journal cannot be distinguished from a new store without an external save manifest.
