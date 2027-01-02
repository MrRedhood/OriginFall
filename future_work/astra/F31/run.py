"""Single-writer checkpoint and incremental receipt journal. Standard library only."""
import hashlib
import json
import os
from pathlib import Path
import tempfile


def encode(value):
    return json.dumps(value, sort_keys=True, separators=(',', ':'), allow_nan=False).encode()


def digest(payload):
    return hashlib.sha256(encode(payload)).hexdigest()


def wrap(value):
    return encode([digest(value), value]) + b'\n'


def unwrap(line):
    tag, value = json.loads(line)
    if not line.endswith(b'\n') or tag != digest(value):
        raise ValueError("incomplete or corrupt")
    return value


def validate_balances(amounts):
    if not isinstance(amounts, dict) or any(
        not isinstance(k, str) or not k or type(v) is not int or v < 0
        for k, v in amounts.items()
    ):
        raise ValueError("invalid owner or stock")


def migrate(snapshot, version):
    """V1 stores amounts as ordered pairs. V2 stores a map and an explicit sequence."""
    if (not isinstance(snapshot, dict) or type(snapshot.get("version")) is not int
            or type(version) is not int or snapshot["version"] not in (1,2) or version not in (1,2)):
        raise ValueError("unknown version")
    fields = {"version", "balances", "events"}
    if snapshot["version"] == 2:
        fields.add("sequence")
    if set(snapshot) != fields or not isinstance(snapshot["events"], list):
        raise ValueError("invalid checkpoint fields")
    events = snapshot['events']
    amounts = snapshot['balances']
    if snapshot['version'] == 1:
        if not isinstance(amounts, list) or any(
            not isinstance(pair, list) or len(pair) != 2 or not isinstance(pair[0], str)
            for pair in amounts
        ):
            raise ValueError("invalid owner pairs")
        if len(dict(amounts)) != len(amounts):
            raise ValueError("duplicate owner")
        amounts = dict(amounts)
    elif type(snapshot['sequence']) is not int or snapshot['sequence'] != len(events):
        raise ValueError("sequence")
    validate_balances(amounts)
    if version == 1:
        return dict(version=1, balances=sorted([k, v] for k, v in amounts.items()), events=events)
    return dict(version=2, sequence=len(events), balances=amounts, events=events)


def atomic(path, data):
    temp = path.with_suffix('.tmp')
    with temp.open('wb') as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    os.replace(temp, path)
    sync_directory(path.parent)


def sync_directory(directory):
    fd = os.open(directory, os.O_RDONLY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


class RecoveryRequired(RuntimeError):
    """Preserve the journal until the correct opening state is available."""


class Store:
    @classmethod
    def create(cls, root, initial):
        """Explicit creation only. Reopening must never initialize a missing save."""
        validate_balances(initial)
        root = Path(root)
        if any(root.iterdir()):
            raise FileExistsError("create requires an empty save directory")
        opening = digest(initial)
        atomic(root / "manifest.json", wrap(dict(version=1, initial=opening, sequence=0, head=opening)))
        return cls(root, initial)

    @classmethod
    def import_legacy(cls, source, destination, initial, sequence, head):
        """Require an independently retained sequence and receipt head. Never edit the source."""
        validate_balances(initial)
        source, destination = Path(source), Path(destination)
        if (not source.is_dir() or (source / "manifest.json").exists()
                or not any((source / name).is_file() for name in ("checkpoint.json", "events.log"))
                or source.resolve() in destination.resolve().parents):
            raise RecoveryRequired("expected a separate legacy save")
        if destination.exists():
            raise FileExistsError("choose an unused save path")
        with tempfile.TemporaryDirectory(dir=destination.parent) as folder:
            stage = Path(folder)
            for name in ("checkpoint.json", "events.log"):
                if (source / name).exists():
                    atomic(stage / name, (source / name).read_bytes())
            atomic(stage / "manifest.json", wrap(dict(version=1, initial=digest(initial),
                                                       sequence=sequence, head=head)))
            imported = cls(stage, initial)
            if imported.quarantine or len(imported.events) != sequence or imported.head != head:
                raise RecoveryRequired("incomplete or inconsistent legacy save")
            imported.compact()
            stage.rename(destination)
            sync_directory(destination.parent)
        return cls(destination, initial)

    def _publish(self):
        atomic(self.manifest, wrap(dict(version=1, initial=self.opening,
                                        sequence=len(self.events), head=self.head)))

    def __init__(self, root, initial):
        validate_balances(initial)
        self.needs_reopen = False
        self.root = Path(root)
        self.checkpoint = self.root / 'checkpoint.json'
        self.log = self.root / 'events.log'
        self.balances = initial.copy()
        self.events, self.seen = [], set()
        self.opening = self.head = digest(initial)
        self.manifest = self.root / "manifest.json"
        try:
            mark = unwrap(self.manifest.read_bytes())
        except (FileNotFoundError, ValueError, TypeError) as error:
            raise RecoveryRequired("missing or unreadable manifest") from error
        if (not isinstance(mark, dict) or set(mark) != {"version", "initial", "sequence", "head"}
                or type(mark["version"]) is not int or mark["version"] != 1
                or type(mark["sequence"]) is not int or mark["sequence"] < 0
                or mark["initial"] != self.opening):
            raise RecoveryRequired("wrong manifest or opening inventory")
        self.quarantine = []
        if self.checkpoint.exists():
            raw = self.checkpoint.read_bytes()
            try:
                state = migrate(unwrap(raw), 2)
                for event in state['events']:
                    self.apply(event)
                if state['balances'] != self.balances:
                    raise ValueError("checkpoint differs from replay")
            except (KeyError, ValueError, TypeError, IndexError):
                self.isolate(raw)
                raise ValueError("checkpoint requires recovery")
        # The last checkpoint may have landed before the old log was truncated.
        saved = len(self.events)
        raw = self.log.read_bytes() if self.log.exists() else b''
        offset = covered = 0
        for line in raw.splitlines(keepends=True):
            try:
                event = unwrap(line)
                n = event['n']
                if type(n) is not int:
                    raise ValueError("invalid sequence")
                if n > len(self.events) + 1 or (n == len(self.events) + 1 and event.get("prev") != self.head):
                    # A missing checkpoint or mismatched opening inventory is not
                    # evidence that a checksummed journal should be truncated.
                    raise RecoveryRequired("restore the matching checkpoint or initial inventory")
                if 1 <= n <= saved:
                    if len(self.events) != saved or encode(event) != encode(self.events[n-1]):
                        raise RecoveryRequired("journal conflicts with saved history")
                    covered = offset + len(line)
                else:
                    self.apply(event)
            except (ValueError, TypeError, KeyError, IndexError):
                self.isolate(raw[offset:])
                break
            offset += len(line)
        # Check the last acknowledged prefix before changing any journal bytes.
        acknowledged = mark["sequence"]
        if acknowledged > len(self.events):
            raise RecoveryRequired("acknowledged transfers missing")
        if len(self.events) > acknowledged + 1 or saved > acknowledged:
            raise RecoveryRequired("manifest predates a committed checkpoint or multiple writes")
        prefix = digest(self.events[acknowledged-1]) if acknowledged else self.opening
        if prefix != mark["head"]:
            raise RecoveryRequired("save history diverged")
        # Only keep records newer than the checkpoint. A partial old prefix
        # must never form a sequence gap with the next acknowledged append.
        if covered or offset < len(raw):
            atomic(self.log, raw[covered:offset])
        if acknowledged < len(self.events):
            # A crash can follow the append but precede manifest replacement.
            # Confirm the recovered tail is durable before advancing the marker.
            with self.log.open("rb") as f:
                os.fsync(f.fileno())
            sync_directory(self.root)
            self._publish()

    def isolate(self, data):
        path = self.root / ('quarantine-' + hashlib.sha256(data).hexdigest())
        atomic(path, data)
        self.quarantine.append(path)

    def apply(self, e, persist=False):
        if self.needs_reopen:
            raise RecoveryRequired("reopen after an interrupted write")
        if not isinstance(e,dict) or set(e) != {"from","to","units","receipt","n","prev"}:
            raise ValueError("invalid event fields")
        e = e.copy()
        a, b, q, key = e['from'], e['to'], e['units'], e['receipt']
        if (type(e['n']) is not int or e['n'] != len(self.events)+1 or e['prev'] != self.head
                or not isinstance(key, str) or not key or key in self.seen or a == b
                or type(q) is not int or q <= 0 or a not in self.balances
                or b not in self.balances or q > self.balances[a]):
            raise ValueError("invalid transfer")
        if persist:
            self.needs_reopen = True
            created = not self.log.exists()
            with self.log.open('ab') as f:
                f.write(wrap(e))
                f.flush()
                os.fsync(f.fileno())
            if created:
                sync_directory(self.root)
        self.balances[a] -= q
        self.balances[b] += q
        self.seen.add(key)
        self.events.append(e)
        self.head = digest(e)
        if persist:
            self._publish()
        self.needs_reopen = False

    def transfer(self, a, b, amount, receipt):
        self.apply({'from': a, 'to': b, 'units': amount, 'receipt': receipt,
                    'n': len(self.events)+1, 'prev': self.head}, True)

    def state(self):
        return dict(version=2, sequence=len(self.events), events=[e.copy() for e in self.events], balances=self.balances.copy())

    def compact(self):
        if self.needs_reopen:
            raise RecoveryRequired("reopen after an interrupted write")
        self.needs_reopen = True
        atomic(self.checkpoint, wrap(self.state()))
        atomic(self.log, b'')
        self.needs_reopen = False


def test():
    with tempfile.TemporaryDirectory() as folder:
        initial = {'warehouse': 256, 'caravan': 0, 'market': 0}
        s = Store.create(folder, initial)
        for i in range(128):
            s.transfer('warehouse', 'caravan', 2, f'load-{i}')
        old = s.log.read_bytes()
        s.compact()
        assert s.log.stat().st_size == 0
        s.log.write_bytes(old)
        s = Store(folder, initial)
        for i in range(128):
            s.transfer('caravan', 'market', 2, f'sell-{i}')
        before = encode(s.state())
        assert encode(migrate(migrate(s.state(), 1), 2)) == before
        for key, qty in [('sell-1', 1), ('bad', -2), ('bad', 257)]:
            try:
                s.transfer('market', 'warehouse', qty, key)
                raise AssertionError
            except ValueError:
                assert encode(s.state()) == before
        damaged = wrap(s.events[-1]).replace(b'sell-127', b'sell-128') + b'["torn'
        with s.log.open('ab') as f:
            f.write(damaged)
        restored = Store(folder, initial)
        assert restored.quarantine[0].read_bytes() == damaged and encode(restored.state()) == before
        restored.compact()
        assert encode(Store(folder, initial).state()) == before
        restored.checkpoint.write_bytes(restored.checkpoint.read_bytes()[:-1])
        try:
            Store(folder, initial)
            raise AssertionError
        except ValueError:
            assert len(list(Path(folder).glob('quarantine-*'))) == 2
        print("PASS events=256 market=256 rejected=3 quarantines=2 migration=2-1-2 failures=0")


if __name__ == '__main__':
    test()
