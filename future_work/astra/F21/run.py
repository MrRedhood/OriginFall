"""One freight owner. Daily dispatch budgets are shared by competing loads."""
from dataclasses import dataclass
from collections import Counter

# Daily capacity, travel days, fuel per dispatch, perishables lost per leg.
MODES = {'caravan': (10, 3, 1, 1), 'ship': (40, 5, 4, 2),
         'rail': (32, 2, 3, 1), 'road': (16, 1, 2, 0)}
NETWORK = [('farm', 'port', 'caravan'), ('port', 'dock', 'ship'),
           ('dock', 'yard', 'rail'), ('yard', 'market', 'road')]


@dataclass
class Load:
    owner: str
    units: int
    leg: int = 0
    arrival: int = 0


class Route:
    def __init__(self):
        self.day, self.fuel, self.spoiled = 0, 20, 0
        self.stocks = Counter(farm=24)
        self.cargo, self.receipts, self.cancelled = {}, {}, {}

    def book(self, key, units):
        if (type(key) is not str or not key.strip() or key in self.cargo
                or key in self.receipts or key in self.cancelled or type(units) is not int
                or not 0 < units <= min(self.stocks['farm'], min(m[0] for m in MODES.values()))):
            return False
        self.stocks['farm'] -= units
        self.cargo[key] = Load('farm', units)
        return True

    def cancel(self, key):
        # Unload only at the current stop. Fuel and previous losses stay spent.
        if type(key) is not str or key not in self.cargo or self.cargo[key].arrival:
            return False
        load = self.cargo.pop(key)
        self.stocks[load.owner] += load.units
        self.cancelled[key] = (self.day, load.owner, load.units)
        return True

    def tick(self, closed=()):
        # Existing trips finish. Closures prevent departures, including onward legs.
        closed = frozenset(closed)
        if not closed <= MODES.keys():
            raise ValueError("unknown route mode")
        used = Counter()
        for key in sorted(self.cargo):
            load = self.cargo[key]
            if load.arrival:
                if load.arrival > self.day:
                    continue
                _, destination, mode = NETWORK[load.leg]
                loss = min(load.units, MODES[mode][3])
                load.units -= loss
                self.spoiled += loss
                load.owner, load.arrival = destination, 0
                load.leg += 1
                if not load.units or load.leg == len(NETWORK):
                    self.stocks[destination] += load.units
                    self.receipts[key] = (self.day, destination, load.units)
                    del self.cargo[key]
                    continue
            origin, _, mode = NETWORK[load.leg]
            capacity, days, fuel, _ = MODES[mode]
            assert origin == load.owner
            if mode not in closed and used[mode] + load.units <= capacity and self.fuel >= fuel:
                self.fuel -= fuel
                used[mode] += load.units
                load.owner, load.arrival = mode, self.day + days
        assert sum(self.stocks.values()) + self.spoiled + sum(c.units for c in self.cargo.values()) == 24
        self.day += 1


def run():
    r = Route()
    assert not r.book('a', 11) and not r.book('x', -1)
    assert r.book('a', 10) and r.book('b', 9) and not r.book('a', 1)
    r.tick()
    assert r.cargo['b'].owner == 'farm' and r.cargo['a'].owner == 'caravan'
    for _ in range(10):
        r.tick()
        assert r.stocks['market'] == 0
    r.tick()
    r.tick()
    assert r.receipts == {'a': (11, 'market', 6), 'b': (12, 'market', 5)}
    assert not r.book('b', 1) and r.book('c', 5)
    r.tick()
    assert r.fuel == 0 and r.cargo['c'].owner == 'farm' and r.spoiled == 8
    print("AS-F21 PASS modes=4 deliveries=2 units=11 spoilage=8 fuel_spent=20 queued=5 failures=0")


if __name__ == '__main__':
    run()
