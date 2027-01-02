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


def migrate(snapshot, version):
    """V1 stores amounts as ordered pairs. V2 stores a map and an explicit sequence."""
    if snapshot['version'] not in (1, 2) or version not in (1, 2):
        raise ValueError("unknown version")
    events = snapshot['events']
    amounts = snapshot['balances']
    if snapshot['version'] == 1:
        if len(dict(amounts)) != len(amounts):
            raise ValueError("duplicate owner")
        amounts = dict(amounts)
    elif snapshot['sequence'] != len(events):
        raise ValueError("sequence")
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
    fd = os.open(path.parent, os.O_RDONLY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


class Store:
    def __init__(self, root, initial):
        self.root = Path(root)
        self.checkpoint = self.root / 'checkpoint.json'
        self.log = self.root / 'events.log'
        self.balances = initial.copy()
        self.events, self.seen = [], set()
        self.head = digest(initial)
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
        offset = previous = 0
        for line in raw.splitlines(keepends=True):
            try:
                event = unwrap(line)
                n = event['n']
                if type(n) is not int or (previous and n != previous + 1):
                    raise ValueError("non-contiguous log")
                if 1 <= n <= saved:
                    if event != self.events[n-1]:
                        raise ValueError("conflicting checkpoint")
                else:
                    self.apply(event)
                previous = n
            except (ValueError, TypeError, KeyError, IndexError):
                self.isolate(raw[offset:])
                atomic(self.log, raw[:offset])
                break
            offset += len(line)

    def isolate(self, data):
        path = self.root / ('quarantine-' + hashlib.sha256(data).hexdigest())
        atomic(path, data)
        self.quarantine.append(path)

    def apply(self, e, persist=False):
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
            with self.log.open('ab') as f:
                f.write(wrap(e))
                f.flush()
                os.fsync(f.fileno())
        self.balances[a] -= q
        self.balances[b] += q
        self.seen.add(key)
        self.events.append(e)
        self.head = digest(e)

    def transfer(self, a, b, amount, receipt):
        self.apply({'from': a, 'to': b, 'units': amount, 'receipt': receipt,
                    'n': len(self.events)+1, 'prev': self.head}, True)

    def state(self):
        return dict(version=2, sequence=len(self.events), events=[e.copy() for e in self.events], balances=self.balances.copy())

    def compact(self):
        atomic(self.checkpoint, wrap(self.state()))
        atomic(self.log, b'')


def test():
    with tempfile.TemporaryDirectory() as folder:
        initial = {'warehouse': 256, 'caravan': 0, 'market': 0}
        s = Store(folder, initial)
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
