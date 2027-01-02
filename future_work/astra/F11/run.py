"""Radial town grid. Integer energy per turn, paid line kits and dry fuel."""
from dataclasses import dataclass
from time import perf_counter


@dataclass
class Feeder:
    parent: int
    limit: int
    online: bool = True


class Grid:
    def __init__(self, kits, fuel, capacity):
        self.initial = kits, fuel
        self.kits, self.fuel = kits, fuel
        self.capacity = capacity
        self.battery = 0
        self.edges = {}
        self.payments = {}
        self.turns = {}

    def build(self, receipt, node, parent, limit):
        if (receipt in self.payments or self.kits < 1 or node <= 0 or node in self.edges
                or limit <= 0 or (parent and parent not in self.edges)):
            return False
        self.kits -= 1
        self.payments[receipt] = ('connect', node)
        self.edges[node] = Feeder(parent, limit)
        return True

    def repair(self, receipt, node):
        if (node not in self.edges or self.edges[node].online or
                not self.kits or receipt in self.payments):
            return False
        self.kits -= 1
        self.payments[receipt] = ('repair', node)
        self.edges[node].online = True
        return True

    def tick(self, turn, demand, sunlight, fuel_order):
        if (turn != len(self.turns) or not 0 <= sunlight <= 100 or fuel_order < 0
                or any(n not in self.edges or q < 0 for n, q in demand.items())):
            raise ValueError("Invalid grid tick")
        # Installed generating plant has 20 solar and 12 dispatchable units.
        burn = min(self.fuel, fuel_order, 3)
        self.fuel -= burn
        solar = 20 * sunlight // 100
        opening = self.battery
        energy = opening + solar + burn * 4
        room = {k: e.limit if e.online else 0 for k, e in self.edges.items()}
        delivered = {}
        for node in sorted(demand):
            path = []
            amount = min(energy, demand[node])
            cursor = node
            while cursor and amount:
                path.append(cursor)
                amount = min(amount, room[cursor])
                cursor = self.edges[cursor].parent
            for k in path:
                room[k] -= amount
            delivered[node] = amount
            energy -= amount
        self.battery = min(energy, self.capacity)
        spill = energy - self.battery
        self.turns[turn] = (opening, solar, burn, delivered, self.battery, spill)
        assert all(q >= 0 for q in room.values())
        assert opening + solar + 4 * burn == sum(delivered.values()) + self.battery + spill
        return delivered


def exercise(n):
    g = Grid(n + 2, 5, 8)
    assert g.build('substation', 1, 0, 12)
    for i in range(2, n + 2):
        assert g.build(str(i), i, 1, 2)
    demand = {i: 3 for i in range(2, n + 2)}
    start = perf_counter()
    a = g.tick(0, demand, 100, 0)
    elapsed = (perf_counter() - start) * 1000
    assert max(a.values()) == 2 and sum(a.values()) == 12 and g.battery == 8
    g.edges[1].online = False
    assert sum(g.tick(1, demand, 0, 0).values()) == 0
    assert not g.repair('substation', 1) and g.repair('restore', 1)
    assert sum(g.tick(2, demand, 0, 1).values()) == 12 and not g.battery
    assert sum(g.tick(3, demand, 0, 100).values()) == 12
    assert sum(g.tick(4, demand, 0, 100).values()) == 4
    assert sum(g.tick(5, demand, 0, 100).values()) == 0
    g.edges[1].online = False
    assert not g.repair('no-kits', 1)
    assert len(g.payments) + g.kits == g.initial[0]
    assert sum(row[2] for row in g.turns.values()) + g.fuel == g.initial[1]
    try:
        g.tick(5, demand, 100, 1)
    except ValueError:
        pass
    else:
        raise AssertionError('Duplicate energy tick')
    print(f'AS-F11 PASS loads={n} dispatch_ms={elapsed:.3f} fuel=5 restored=1 delivered=40')


if __name__ == '__main__':
    for scale in (100, 1000, 10000):
        exercise(scale)
