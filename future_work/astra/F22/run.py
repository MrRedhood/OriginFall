"""Trade-only OriginCoin. Buyer stock target determines unmet demand."""
from dataclasses import dataclass


@dataclass(frozen=True)
class Order:
    units: int
    ceiling: int


class Market:
    def __init__(self):
        self.goods, self.stock = 30, 0
        self.cash, self.proceeds = 100, 0
        self.target = 18
        self.held = {}
        self.done = {}

    def demand(self):
        return max(0, self.target - self.stock - sum(q for q, _ in self.held.values()))

    def quote(self):
        return max(1, 3 + self.demand() // 4 - self.goods // 12)

    def contract(self, key, order):
        if (type(key) is not str or not key.strip() or key in self.held
                or key in self.done or not isinstance(order, Order)):
            return False
        price = self.quote()
        q = order.units
        if (type(q) is not int or type(order.ceiling) is not int or
                not 0 < q <= min(self.goods, self.demand()) or
                price > order.ceiling or q * price > self.cash):
            return False
        self.cash -= q * price
        self.goods -= q
        self.held[key] = q, q * price
        return True

    def close(self, key, action):
        if type(key) is not str or key not in self.held or action not in ('deliver', 'cancel'):
            return False
        q, cost = self.held.pop(key)
        self.done[key] = action, q, cost
        if action == 'deliver':
            self.stock += q
            self.proceeds += cost
        else:
            self.goods += q
            self.cash += cost
        return True

    def audit(self):
        assert self.cash + self.proceeds + sum(c for _, c in self.held.values()) == 100
        assert self.goods + self.stock + sum(q for q, _ in self.held.values()) == 30
        assert min(self.cash, self.proceeds, self.goods, self.stock) >= 0


def run():
    m = Market()
    order = Order(6, 6)
    prices = [m.quote()]
    for bad in (Order(1, 0), Order(-1, 6), Order(True, 6), Order(31, 12)):
        assert not m.contract('invalid', bad)
    for key in ('a', 'b', 'c'):
        assert m.contract(key, order) and not m.contract(key, order)
        prices.append(m.quote())
        m.audit()
    assert not m.contract('d', order)
    for invalid in ('gift', 'tax', 'mint'):
        assert not m.close('a', invalid)
    assert m.close('a', 'deliver') and not m.close('a', 'deliver')
    assert m.close('b', 'cancel') and not m.contract('b', order)
    assert m.contract('d', order)
    assert m.close('d', 'deliver') and m.close('c', 'deliver')
    m.audit()
    assert m.proceeds == sum(row[2] for row in m.done.values() if row[0] == 'deliver')
    assert len(set(prices)) >= 3 and m.stock == 18
    m.target = 40
    assert not m.contract('expensive', Order(12, 20))
    print("AS-F22 PASS prices=%s shipments=3 cancelled=1 goods=%d coin_transferred=%d failures=0" %
          (','.join(map(str, prices)), m.stock, m.proceeds))


if __name__ == '__main__':
    run()
