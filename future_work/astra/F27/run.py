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


def verify_resume(seed, boundary, store, timer):
    """Derive the expected escrow and job timeline without using frame stepping."""
    if not isinstance(timer, list) or len(timer) != 4 or any(type(v) is not int for v in timer[:3]):
        raise ValueError("invalid timer")
    if timer[0] != boundary or timer[3] != store.head or store.quarantine:
        raise ValueError("wrong save boundary")
    start = serial = pending = 0
    expected = iter(store.events)

    def check(source, destination, units, receipt):
        event = next(expected, None)
        if event is None or (event["from"],event["to"],event["units"],event["receipt"]) != (
                source, destination, units, receipt):
            raise ValueError("job receipt mismatch")

    while start < boundary:
        serial += 1
        finish = start + random.Random(seed * 100000 + serial).randrange(4,9)
        check("ore", "reserved", 5, f"{serial}/hold@{start}")
        if finish > boundary:
            pending = finish
            break
        check("reserved", "processed", 4, f"{serial}/work@{finish}")
        check("reserved", "loss", 1, f"{serial}/scrap")
        start = finish
    if (next(expected, None) is not None or timer[1:3] != [serial, pending]
            or store.balances["reserved"] != (5 if pending else 0)):
        raise ValueError("timer and escrow disagree")
    return boundary, serial, pending


def scenario(seed, speed, reopen):
    # Each fixed simulation hour is visited even when a host step spans many jobs.
    horizon = 24000
    with tempfile.TemporaryDirectory() as tmp:
        initial = dict(ore=30000, reserved=0, processed=0, loss=0)
        store = j.Store.create(tmp, initial)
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
                saved = j.unwrap(timer.read_bytes())
                clock, serial, end = verify_resume(seed, boundary, store, saved)
                if boundary == 503:
                    # Valid envelopes with individually inconsistent timer fields.
                    for i, value in enumerate((clock+1, serial+1, end+1, "stale")):
                        bad = saved.copy()
                        bad[i] = value
                        try:
                            verify_resume(seed, boundary, store, j.unwrap(j.wrap(bad)))
                        except ValueError:
                            continue
                        raise AssertionError("inconsistent timer accepted")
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
    print('PASS 14 resumed runs 2 controls 56 invalid timers rejected failures=0')
