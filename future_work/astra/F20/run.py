"""Sparse grain ledger. Rendering and persistent ownership have distinct bounds."""
import json

REGION = 10_000
WINDOW = 12_000
LIMIT = 300
BASE = 40


def index(x, z, side):
    if type(x) is not int or type(z) is not int or not (0 <= x < side and 0 <= z < side):
        raise ValueError("outside world")
    return x + z * side


class World:
    def __init__(self, km=500):
        if type(km) is not int or km not in (500, 1000, 1500):
            raise ValueError("map size")
        self.km = km
        self.region_m = REGION
        side = km*1000//REGION
        self.day = self.harvest = self.used = self.shipped = 0
        self.delta = {}
        self.active = index(side//2, side//2, side)
        self.x_m = self.z_m = (side//2)*REGION + REGION//2

    def save(self):
        return json.dumps(vars(self), sort_keys=True, separators=(',', ':'))

    @classmethod
    def load(cls, data):
        obj = json.loads(data)
        if not isinstance(obj,dict):
            raise ValueError('schema')
        w = cls(obj.get('km'))
        side = w.km*1000//REGION
        if set(obj) != set(vars(w)) or obj["region_m"] != REGION:
            raise ValueError("schema")
        d = obj.pop("delta")
        if not isinstance(d, dict) or len(d) > LIMIT or any(
            type(v) is not int or v < 0 for v in obj.values()
        ) or obj["active"] >= side ** 2:
            raise ValueError("header")
        if obj["active"] != w.address(obj["x_m"], obj["z_m"]):
            raise ValueError("inconsistent position")
        # Each row has a single five-unit corridor and one source/sink.
        if (obj["shipped"] > min(obj["day"] * side * 5, obj["harvest"])
                or obj["harvest"] > obj["day"] * side * 6
                or obj["used"] > obj["day"] * side * 6):
            raise ValueError("impossible throughput")
        w.__dict__.update(obj)
        for key, amount in d.items():
            cell = int(key)
            if (cell % side not in (side//2-1, side//2) or str(cell) != key or not 0 <= cell < side ** 2 or
                    type(amount) is not int or not -BASE <= amount <= 80 or not amount):
                raise ValueError("cell")
            w.delta[cell] = amount
        source_delta = sum(v for cell,v in w.delta.items() if cell % side == side//2-1)
        if (source_delta != w.harvest-w.shipped or
                any((v < 0) == (cell % side == side//2-1) for cell,v in w.delta.items())):
            raise ValueError("unbalanced corridor")
        if sum(w.delta.values()) != w.harvest - w.used:
            raise ValueError("unbalanced stock")
        return w

    def stock(self, cell):
        if type(cell) is not int or not 0 <= cell < (self.km*1000//REGION)**2:
            raise ValueError("invalid owner")
        return BASE + self.delta.get(cell, 0)

    def address(self, x_m, z_m):
        span = self.km * 1000
        if any(type(v) is not int or not 0 <= v < span for v in (x_m,z_m)):
            raise ValueError("outside world")
        return index(x_m//REGION, z_m//REGION, span//REGION)

    def foreground(self, x_m, z_m):
        self.address(x_m,z_m)
        span = self.km * 1000
        def axis(v):
            start = min(span-WINDOW, max(0, v-WINDOW//2))
            return range(start//REGION, (start+WINDOW-1)//REGION + 1)
        return {index(x,z,span//REGION) for x in axis(x_m) for z in axis(z_m)}

    def step(self, move):
        index(*move, self.km*1000//REGION)
        self.step_at(*(v*REGION + REGION//2 for v in move))

    def step_at(self, x_m, z_m):
        side = self.km*1000//REGION
        focus = self.address(x_m,z_m)
        reserved = self.foreground(x_m,z_m)
        # One fixed corridor per 10 km row. Empty hinterland has zero net flow.
        # Active stock remains reserved while a foreground owner holds the cell.
        for z in range(side):
            src, dst = index(side//2-1,z,side), index(side//2,z,side)
            a, b = self.stock(src), self.stock(dst)
            produced = 0 if src in reserved else min(120 - a, (3 + (self.day + z) % 4))
            consumed = 0 if dst in reserved else min(b, (4 + z % 3))
            units = 0 if src in reserved or dst in reserved else min(5, max(0, a + produced - BASE), max(0, BASE - b + consumed))
            self.harvest += produced
            self.used += consumed
            self.shipped += units
            for key, qty in ((src, a + produced - units), (dst, b - consumed + units)):
                if qty != BASE:
                    self.delta[key] = qty - BASE
                else:
                    self.delta.pop(key, None)
        self.active = focus
        self.x_m, self.z_m = x_m, z_m
        self.day += 1
        assert len(self.delta) <= LIMIT and sum(self.delta.values()) == self.harvest - self.used


def run(km):
    side = km*1000//REGION
    assert side*REGION == km*1000
    world = World(km)
    peak = 0
    for day in range(365):
        move = (side//2-1 + day % 2, day % side)
        held = world.stock(index(*move,side))
        world.step(move)
        assert world.stock(world.active) == held
        peak = max(peak, len(world.delta))
        if day == 150:
            replay = World.load(world.save())
        elif day > 150:
            replay.step(move)
            assert replay.save() == world.save()
    # World boundaries and changing foreground keep the stock owner unique.
    edge = World.load(world.save())
    for corner in ((0, 0), (side-1, 0), (0, side-1), (side-1, side-1)):
        edge.step(corner)
    assert edge.stock(edge.active) == BASE
    forged = json.loads(world.save())
    forged['harvest'] += 1
    for bad in (forged, {**forged, 'active': side ** 2}, {**forged, 'delta': {'2': -90}}):
        try:
            World.load(json.dumps(bad))
        except ValueError:
            continue
        raise AssertionError("invalid save accepted")
    assert 0 < peak <= LIMIT and world.shipped > 0
    print(f"AS-F20 PASS km={km} cells={side**2} days=365 replay_days=214 peak_deltas=%d bytes=%d shipped=%d failures=0" %
          (peak, len(world.save()), world.shipped))


if __name__ == '__main__':
    run(1500)
    run(1000)
    run(500)
