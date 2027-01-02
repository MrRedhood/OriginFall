"""Waste and route custody in indivisible game units."""
from collections import Counter


class Collection:
    def __init__(self, homes, fuel):
        self.food = Counter(homes)
        self.initial = sum(self.food.values())
        self.eaten = 0
        self.fuel = fuel
        self.bins = Counter()
        self.truck = self.yard = self.recovered = self.loss = self.dump = 0
        self.at = 'yard'
        self.routes = {('yard', k) for k in homes} | {(k, 'yard') for k in homes}
        self.log = {}

    def action(self, receipt, kind, node, units):
        if receipt in self.log or not isinstance(units, int) or units < 1:
            return False
        if kind == 'meal':
            # One meal spends four units, retaining one unit of packaging.
            if self.food[node] < units * 4 or self.bins[node] + units > 8:
                return False
            self.food[node] -= units * 4
            self.eaten += units * 3
            self.bins[node] += units
        elif kind == 'drive':
            if units != 1 or (self.at, node) not in self.routes or not self.fuel:
                return False
            self.fuel -= 1
            self.at = node
        elif kind == 'load':
            if self.at != node or self.bins[node] < units or self.truck + units > 6:
                return False
            self.truck += units
            self.bins[node] -= units
        elif kind == 'unload':
            if self.at != 'yard' or node != self.at or self.truck < units or self.yard + units > 12:
                return False
            self.truck -= units
            self.yard += units
        elif kind == 'recycle':
            if node != 'yard' or self.yard < units or units % 3:
                return False
            self.yard -= units
            self.recovered += 2 * (units // 3)
            self.loss += units // 3
        elif kind == 'bury':
            if node != 'yard' or self.yard < units or self.dump + units > 4:
                return False
            self.yard -= units
            self.dump += units
        else:
            return False
        self.log[receipt] = kind, node, units
        assert (sum(self.food.values()) + self.eaten + sum(self.bins.values()) +
                self.truck + self.yard + self.recovered + self.loss + self.dump == self.initial)
        return True


if __name__ == '__main__':
    c = Collection({'A': 40, 'B': 20}, 4)
    assert c.action(1, 'meal', 'A', 8)
    assert not c.action(1, 'meal', 'B', 1)
    assert not c.action(2, 'meal', 'A', 1)
    assert c.action(2, 'meal', 'B', 4)
    assert not c.action(3, 'load', 'A', 6)
    for home, amount in [('A', 6), ('B', 4)]:
        assert c.action((home, 0), 'drive', home, 1)
        assert not c.action((home, 1), 'load', home, 7)
        assert c.action((home, 1), 'load', home, amount)
        assert not c.action((home, 2), 'unload', 'yard', amount)
        assert c.action((home, 2), 'drive', 'yard', 1)
        assert c.action((home, 3), 'unload', 'yard', amount)
    assert not c.action(3, 'drive', 'A', 1)
    assert not c.action(4, 'bury', 'yard', 5)
    assert c.action(4, 'recycle', 'yard', 6) and c.action(5, 'bury', 'yard', 4)
    assert (c.bins['A'], c.recovered, c.loss, c.dump) == (2, 4, 2, 4)
    assert not c.action(6, 'recycle', 'yard', 3)
    print('AS-F14 PASS meals=12 collected=10 recovered=4 conversion_loss=2 buried=4 pending=2 custody=60')
