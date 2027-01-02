"""Historical speed stress corpus only. No player speed settings are modified."""
from pathlib import Path
import random
import importlib.util
import sys
import tempfile
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('journal', Path(__file__).resolve().parents[1]/'F31/run.py')
j = importlib.util.module_from_spec(spec)
spec.loader.exec_module(j)


def scenario(seed, speed, reopen):
    # Each fixed simulation hour is visited even when a host step spans many jobs.
    horizon = 24000
    with tempfile.TemporaryDirectory() as tmp:
        initial = dict(ore=30000, reserved=0, processed=0, loss=0)
        store = j.Store(tmp, initial)
        clock = serial = end = 0
        frames = 0
        for boundary in (503, 12007, horizon):
            while clock < boundary:
                frames += 1
                stop = min(clock + speed, boundary)
                while clock < stop:
                    if not end:
                        serial += 1
                        end = clock + random.Random(seed * 100000 + serial).randrange(4,9)
                        store.transfer('ore','reserved',5,f'{serial}/hold@{clock}')
                    clock = min(stop, end)
                    if clock == end:
                        store.transfer('reserved','processed',4,f'{serial}/work@{clock}')
                        store.transfer('reserved','loss',1,f'{serial}/scrap')
                        end = 0
                assert sum(store.balances.values()) == initial['ore']
            if reopen:
                store.compact()
                timer = Path(tmp)/'timer'
                j.atomic(timer,j.wrap([clock,serial,end,store.head]))
                if boundary == 503:
                    j.atomic(store.checkpoint,j.wrap(j.migrate(store.state(),1)))
                store = j.Store(tmp, initial)
                clock, serial, end, head = j.unwrap(timer.read_bytes())
                assert store.head == head and not store.quarantine
                assert store.balances['reserved'] == (5 if end else 0)
        done = serial - int(bool(end))
        assert store.balances == dict(ore=30000-5*serial,reserved=5*bool(end),
                                      processed=4*done,loss=done)
        assert len(store.seen)==3*done+int(bool(end)) and done>=3800
        return (clock,done,end,store.head),frames


if __name__ == '__main__':
    for seed in (17, 49):
        expected, _ = scenario(seed,1,False)
        for speed in (1,2,3,5,8,30,120):
            result, frames = scenario(seed,speed,True)
            assert result == expected
            print(f'seed={seed} speed={speed} frames={frames} hours={result[0]} jobs={result[1]} digest={result[3][:16]}')
    print('PASS 14 resumed runs 2 controls failures=0')
