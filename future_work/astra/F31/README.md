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

Run `python3 -B future_work/astra/F31/recovery.py` on a POSIX host. Fourteen tests include six abrupt child exits, one after each file sync, replacement and directory sync during the two checkpoint operations. They also cover failed sync calls, stale prefixes, opening inventory mismatches, missing or outdated checkpoints and invalid field types. Process exits preserve the OS page cache. They cannot simulate storage power loss.

A verified checkpoint supersedes matching old records. A malformed suffix is quarantined before trimming. A valid sequence gap or predecessor mismatch raises `RecoveryRequired` and preserves the journal. Restore the matching opening state before retrying. Following a failed write, reopen and check the original receipt before retrying because a failed sync can leave the transfer visible. A separate manifest now records the acknowledged history. See the opening rules below.

## Creating and opening a save

Use `Store.create(empty_directory, initial)` once for a new save. Use `Store(directory, initial)` to resume. A missing manifest stops recovery even if the directory is empty. Never fall back to creation on a failed resume.

The manifest records opening inventory identity, acknowledged transfer count and the last receipt digest. The writer syncs each journal append, then atomically replaces the manifest before acknowledging success. This adds one replacement and two sync calls per transfer. Mobile write cost is unmeasured. Keep one writer per directory.

Reopening verifies the acknowledged prefix before normalizing the journal. Exactly one valid additional record can result from a crash between append and manifest publication. Recovery syncs that record and advances the manifest. Missing acknowledged records, a mismatched head, a newer checkpoint or more than one extra record require recovery. A consistent rollback of every file together still requires an independent backup or external history reference to detect.

For a pre-manifest fixture, use `Store.import_legacy(source, destination, initial, sequence, head)` with a known transfer count and receipt head retained independently of the damaged source. The importer validates a temporary copy and publishes a compacted V2 save into a new sibling directory. It refuses torn journals, wrong references and existing destinations. Keep the original until the new copy has been checked. This is a prototype migration only.
