"""Two radial networks. Head and reach are abstract game units."""
from dataclasses import dataclass


@dataclass
class Pipe:
    length: int
    rise: int
    water: int
    sewer: int
    up: bool = True


class Works:
    def __init__(self, branches, raw, media, power):
        self.pipes = [Pipe(8, 2, 80, 60) for _ in range(branches)]
        self.opening = raw, media, power
        self.raw, self.media, self.power = self.opening
        self.clean = self.sludge = self.drain = self.recovered = 0
        self.reservoir = 5000
        self.drain_limit = 5000
        self.turns = []

    def step(self, homes, upstream_pollution=False, outage=False):
        # A sealed reservoir retains existing clean stock across source closures.
        batches = min(500, self.raw // 10, self.media, self.power // 2,
                      (self.reservoir - self.clean) // 8)
        if upstream_pollution or outage:
            batches = 0
        self.raw -= 10 * batches
        self.media -= batches
        self.power -= 2 * batches
        self.clean += 8 * batches
        self.sludge += 2 * batches
        flows = [[0, 0] for _ in self.pipes]
        served = set()
        for uid, branch, lateral, height in homes:
            if uid in served or outage or self.clean < 2 or self.drain + 2 > self.drain_limit:
                continue
            p = self.pipes[branch]
            flow = flows[branch]
            length = p.length + lateral
            head = 45 - length - p.rise - height - flow[0] // 10
            if (not p.up or length > 30 or head < 5 or
                    flow[0] + 2 > p.water or flow[1] + 2 > p.sewer):
                continue
            served.add(uid)
            self.clean -= 2
            flow[0] += 2
            flow[1] += 2
            self.drain += 2
        # Sludge is retained. Processed effluent cannot reenter clean supply.
        runs = 0 if outage else min(self.drain // 5, self.power, 600)
        self.drain -= runs * 5
        self.power -= runs
        self.recovered += 4 * runs
        self.sludge += runs
        self.turns.append((batches, runs, len(served)))
        assert self.raw + self.clean + self.sludge + self.drain + self.recovered == self.opening[0]
        assert self.media + sum(t[0] for t in self.turns) == self.opening[1]
        assert self.power + sum(2 * t[0] + t[1] for t in self.turns) == self.opening[2]
        return served


if __name__ == '__main__':
    city = Works(100, 10000, 1000, 3400)
    homes = [(i, i % 100, 4, 0) for i in range(10000)]
    city.pipes[0].up = False
    city.pipes[1].water = 10
    homes[2] = (2, 2, 23, 0)
    homes[3] = (3, 3, 2, 35)
    assert not city.step(homes, upstream_pollution=True)
    assert not city.step(homes, outage=True)
    served = city.step(homes)
    assert len(served) == 2000 and not served.intersection({0, 2, 3})
    assert sum(i % 100 == 1 for i in served) == 5
    assert city.drain == 1000
    city.pipes[0].up = True
    assert city.step(homes[:1] * 3) == {0}
    assert city.step(homes, upstream_pollution=True) and city.raw == 0
    assert not city.step(homes)
    test = Works(1, 1000, 100, 300)
    assert len(test.step([(i, 0, 0, 0) for i in range(100)])) == 30
    assert test.step([(1, 0, 0, 0)], True) == {1} and test.raw == 0
    assert Works(1, 1000, 0, 100).step(homes[:1]) == set()
    blocked = Works(1, 1000, 100, 300)
    blocked.drain_limit = 4
    assert len(blocked.step([(i, 0, 0, 0) for i in range(10)])) == 2
    assert not blocked.step(homes[:1])
    print(f'AS-F12 PASS homes={len(homes)} deliveries={sum(t[2] for t in city.turns)} water_balance={city.opening[0]}')
