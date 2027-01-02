"""Warehouse to market. Refrigeration protects fresh stock for one day per energy unit."""
from collections import Counter

GOODS = ('milk', 'bread', 'linen')
RESERVE = Counter(milk=10, bread=6, linen=8)
LIMIT = Counter(milk=50, bread=40)


class Distributor:
    def __init__(self, power):
        if type(power) is not int or power < 0:
            raise ValueError("invalid refrigeration supply")
        self.store = Counter(milk=60, bread=46, linen=20)
        self.market = Counter()
        self.waste = Counter()
        self.power = power
        self.load = []

    def tick(self, occupied, priority=GOODS):
        if isinstance(priority, (set, frozenset, dict)):
            raise ValueError("ordered goods required")
        priority = tuple(priority)
        if (type(occupied) is not int or not 0 <= occupied <= 20
                or len(priority) != len(GOODS) or not all(g in GOODS for g in priority)
                or len(set(priority)) != len(GOODS)):
            raise ValueError('invalid road or priority')
        if self.power and self.store['milk']:
            self.power -= 1
        else:
            lost = (self.store['milk'] + 9) // 10
            self.store['milk'] -= lost
            self.waste['milk'] += lost
        budget = 20 - occupied
        manifest = Counter()
        for good in priority:
            # Goods not on the acceptance list have zero destination capacity.
            amount = min(budget, LIMIT[good] - self.market[good],
                         max(0, self.store[good] - RESERVE[good]))
            if amount:
                self.market[good] += amount
                self.store[good] -= amount
                budget -= amount
                manifest[good] += amount
                assert self.store[good] >= RESERVE[good]
        self.load.append(manifest)
        assert sum(manifest.values()) <= 20 - occupied
        assert self.store + self.market + self.waste == Counter(milk=60, bread=46, linen=20)
        assert 'linen' not in self.market


def run():
    trials = []
    for congestion in (0, 5, 10, 15, 20):
        d = Distributor(6)
        for _ in range(6):
            d.tick(congestion, ('linen', 'milk', 'bread'))
        trials.append(sum(d.market.values()))
        assert not d.waste and d.store >= RESERVE
    assert trials == [90, 90, 60, 30, 0]
    cold = Distributor(2)
    for _ in range(6):
        cold.tick(10, ('bread', 'milk', 'linen'))
    assert cold.load[0] == Counter(bread=10) and cold.power == 0 and cold.waste['milk'] > 0
    assert cold.store['milk'] >= RESERVE['milk']
    print("AS-F23 PASS days=6 road_busy_pct=0,25,50,75,100 delivered=%s outage_waste=%d failures=0" %
          (','.join(map(str, trials)), cold.waste['milk']))


if __name__ == '__main__':
    run()
