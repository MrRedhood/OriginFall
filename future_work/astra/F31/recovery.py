"""POSIX process interruption and recovery tests. Only temporary saves are used."""
import os
from pathlib import Path
from runpy import run_path
import tempfile
import unittest
from unittest.mock import patch

journal = run_path(str(Path(__file__).with_name("run.py")))
Store = journal["Store"]
RecoveryRequired = journal["RecoveryRequired"]
INITIAL = {"warehouse": 10, "market": 0}


def deliver(store, i):
    store.transfer("warehouse", "market", 1, f"order-{i}")


def interrupt_compaction(folder, stop):
    # Each of two atomic replacements syncs the file, renames, then syncs
    # its directory. Exit without Python cleanup immediately after one step.
    pid = os.fork()
    if pid == 0:
        try:
            store = Store(folder, INITIAL)
            count = 0

            def after(fn):
                def run(*args):
                    nonlocal count
                    fn(*args)
                    count += 1
                    if count == stop:
                        os._exit(73)
                return run

            os.fsync = after(os.fsync)
            os.replace = after(os.replace)
            store.compact()
        finally:
            os._exit(74)
    return os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])


class Recovery(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = tmp.name
        Store.create(self.folder, INITIAL)

    def reopen(self):
        return Store(self.folder, INITIAL)

    def test_six_crash_boundaries(self):
        for stop in range(1, 7):
            with self.subTest(stop=stop):
                s = self.reopen()
                deliver(s, stop)
                expected = s.state()
                self.assertEqual(interrupt_compaction(self.folder, stop), 73)
                restored = self.reopen()
                self.assertEqual(restored.state(), expected)
                self.assertEqual(restored.quarantine, [])
                restored.compact()

    def test_partial_stale_prefix(self):
        s = self.reopen()
        for i in range(3):
            deliver(s, i)
        prefix = s.log.read_bytes().splitlines(keepends=True)[0]
        s.compact()
        s.log.write_bytes(prefix)
        s = self.reopen()
        deliver(s, 3)
        self.assertEqual(self.reopen().state(), s.state())
        s.log.write_bytes(prefix + s.log.read_bytes() + b"torn")
        recovered = self.reopen()
        self.assertEqual(recovered.quarantine[0].read_bytes(), b"torn")
        self.assertEqual(recovered.state(), s.state())
        self.assertEqual(self.reopen().state(), s.state())

    def test_wrong_initial(self):
        s = self.reopen()
        deliver(s, 1)
        raw = s.log.read_bytes()
        with self.assertRaises(RecoveryRequired):
            Store(self.folder, dict(INITIAL, market=2))
        self.assertEqual(s.log.read_bytes(), raw)
        self.assertEqual(self.reopen().state(), s.state())

    def test_missing_checkpoint(self):
        s = self.reopen()
        deliver(s, 1)
        s.compact()
        deliver(s, 2)
        backup = s.checkpoint.with_suffix(".backup")
        s.checkpoint.rename(backup)
        raw = s.log.read_bytes()
        with self.assertRaises(RecoveryRequired):
            self.reopen()
        self.assertEqual(s.log.read_bytes(), raw)
        backup.rename(s.checkpoint)
        self.assertEqual(self.reopen().state(), s.state())

    def test_outdated_checkpoint(self):
        s = self.reopen()
        deliver(s, 1)
        s.compact()
        old = s.checkpoint.read_bytes()
        deliver(s, 2)
        s.compact()
        current = s.checkpoint.read_bytes()
        deliver(s, 3)
        raw = s.log.read_bytes()
        s.checkpoint.write_bytes(old)
        with self.assertRaises(RecoveryRequired):
            self.reopen()
        self.assertEqual(s.log.read_bytes(), raw)
        s.checkpoint.write_bytes(current)
        self.assertEqual(self.reopen().state(), s.state())

    def test_sync_error(self):
        for step in (1, 2, 3, 4):
            with tempfile.TemporaryDirectory() as folder:
                s = Store.create(folder, INITIAL)
                with patch.object(os, "fsync", side_effect=[None]*(step-1)+[OSError("sync")]):
                    with self.assertRaises(OSError):
                        deliver(s, 1)
                with self.assertRaises(RecoveryRequired):
                    deliver(s, 2)
                with self.assertRaises(RecoveryRequired):
                    s.compact()
                # The flushed bytes remain visible in this process simulation.
                s = Store(folder, INITIAL)
                self.assertEqual(s.balances["market"], 1)
                with self.assertRaises(ValueError):
                    deliver(s, 1)
                deliver(s, 2)
                self.assertEqual(Store(folder, INITIAL).balances["market"], 2)

    def test_missing_checkpoint_after_compaction(self):
        s = self.reopen()
        deliver(s, 1)
        s.compact()
        s.checkpoint.unlink()
        with self.assertRaises(RecoveryRequired):
            self.reopen()
        with self.assertRaises(FileExistsError):
            Store.create(self.folder, INITIAL)

    def test_missing_manifest(self):
        s = self.reopen()
        deliver(s, 1)
        s.manifest.unlink()
        with self.assertRaises(RecoveryRequired):
            self.reopen()
        with tempfile.TemporaryDirectory() as empty:
            with self.assertRaises(RecoveryRequired):
                Store(empty, INITIAL)
            self.assertEqual(list(Path(empty).iterdir()), [])

    def test_lost_acknowledged_tail(self):
        s = self.reopen()
        deliver(s, 1)
        first = s.log.read_bytes()
        deliver(s, 2)
        full = s.log.read_bytes()
        for damaged in (first, full[:-1], b""):
            s.log.write_bytes(damaged)
            with self.assertRaises(RecoveryRequired):
                self.reopen()
            self.assertEqual(s.log.read_bytes(), damaged)
        s.log.write_bytes(full)
        self.assertEqual(self.reopen().state(), s.state())

    def test_divergent_history(self):
        s = self.reopen()
        deliver(s, 1)
        with tempfile.TemporaryDirectory() as other:
            alternate = Store.create(other, INITIAL)
            deliver(alternate, 2)
            s.log.write_bytes(alternate.log.read_bytes())
        with self.assertRaises(RecoveryRequired):
            self.reopen()

    def test_interrupted_manifest(self):
        s = self.reopen()
        deliver(s, 1)
        with patch.object(os, "replace", side_effect=OSError("rename interrupted")):
            with self.assertRaises(OSError):
                deliver(s, 2)
        with self.assertRaises(RecoveryRequired):
            s.compact()
        restored = self.reopen()
        self.assertEqual(restored.balances["market"], 2)
        self.assertEqual(journal["unwrap"](restored.manifest.read_bytes())["sequence"], 2)
        with self.assertRaises(ValueError):
            deliver(restored, 2)
        self.assertEqual(self.reopen().state(), restored.state())

    def test_stale_manifest(self):
        s = self.reopen()
        old = s.manifest.read_bytes()
        deliver(s, 1)
        deliver(s, 2)
        s.manifest.write_bytes(old)
        with self.assertRaises(RecoveryRequired):
            self.reopen()
        self.assertEqual(s.manifest.read_bytes(), old)

    def test_import_legacy(self):
        s = self.reopen()
        deliver(s, 1)
        s.compact()
        s.checkpoint.write_bytes(journal["wrap"](journal["migrate"](s.state(), 1)))
        deliver(s, 2)
        s.manifest.unlink()
        original = {f.name:f.read_bytes() for f in s.root.iterdir()}
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "imported"
            with self.assertRaises(RecoveryRequired):
                Store.import_legacy(s.root, dest, INITIAL, 2, "wrong")
            self.assertFalse(dest.exists())
            imported = Store.import_legacy(s.root, dest, INITIAL, 2, s.head)
            self.assertEqual(imported.state(), s.state())
            with self.assertRaises(FileExistsError):
                Store.import_legacy(s.root, dest, INITIAL, 2, s.head)
            self.assertEqual(Store(dest, INITIAL).state(), s.state())
            self.assertEqual(original, {f.name:f.read_bytes() for f in s.root.iterdir()})

    def test_strict_schema(self):
        s = self.reopen()
        deliver(s, 1)
        for changes in (dict(sequence=True), dict(sequence=1.0),
                        dict(balances={"warehouse":9,"market":True}), dict(extra=0)):
            s.checkpoint.write_bytes(journal["wrap"](dict(s.state(), **changes)))
            with self.assertRaises(ValueError):
                self.reopen()
        for invalid in ({"a":False}, {"a":-1}, {"a":1.5}, {"":0}):
            with self.assertRaises(ValueError):
                Store(self.folder, invalid)


if __name__ == "__main__":
    unittest.main()
