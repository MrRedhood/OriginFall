"""Worker co-op. Wages are a voluntary in-kind share of finished output."""
from collections import Counter
from dataclasses import dataclass, field


@dataclass
class Household:
    size: int
    pantry: Counter = field(default_factory=Counter)
    unmet: Counter = field(default_factory=Counter)
    eaten: Counter = field(default_factory=Counter)

    def daily_needs(self):
        for item in ('flatbread', 'spring_water'):
            amount = min(self.size, self.pantry[item])
            self.pantry[item] -= amount
            self.eaten[item] += amount
            self.unmet[item] += self.size - amount


class Bakery:
    bill = Counter(wheat_flour=8, spring_water=3, dry_firewood=2)

    def __init__(self):
        self.homes = {'Mira': Household(2), 'Kabir': Household(3)}
        self.members = {'Anil': 'Mira', 'Lina': 'Kabir'}
        self.store = Counter(wheat_flour=16, dry_firewood=4, spring_water=6)
        self.orders = {}
        self.paid_days = set()
        self.last_day = 1
        # Only the external merchant and co-op can settle a trade.
        self.coins, self.merchant_coins = 0, 15
        self.merchant = Counter(spring_water=10)

    def shift(self, key, day, member, consent):
        if (not key or key in self.orders or member not in self.members or consent is not True
                or type(day) is not int or day < self.last_day or (member, day) in self.paid_days
                or not self.store >= self.bill):
            return False
        family = self.members[member]
        share = self.homes[family].size
        if not 1 <= share <= 9:
            return False
        self.store -= self.bill
        self.store['flatbread'] += 9 - share
        self.homes[family].pantry['flatbread'] += share
        self.last_day = day
        self.paid_days.add((member, day))
        self.orders[key] = ('shift', member, day, family, share)
        return True

    def trade(self, key, action, units, family=None):
        if not key or key in self.orders or type(units) is not int or units <= 0:
            return False
        if action == 'sell_bread' and self.store['flatbread'] >= units and self.merchant_coins >= units:
            self.store['flatbread'] -= units
            self.merchant['flatbread'] += units
            self.coins += units
            self.merchant_coins -= units
        elif (action == 'order_water' and family in self.homes and self.coins >= units
              and self.merchant['spring_water'] >= units):
            self.merchant['spring_water'] -= units
            self.homes[family].pantry['spring_water'] += units
            self.coins -= units
            self.merchant_coins += units
        else:
            return False
        self.orders[key] = (action, units, family)
        return True


def run():
    b = Bakery()
    assert not b.shift('a', 1, 'Anil', False) and b.shift('a', 1, 'Anil', True)
    assert not b.shift('b', 1, 'Anil', True) and b.shift('b', 1, 'Lina', True)
    assert not b.shift('c', 2, 'Lina', True) and b.coins == 0
    assert not b.trade('c', 'order_water', 2, 'Mira')
    assert b.trade('sale', 'sell_bread', 7) and not b.trade('sale', 'sell_bread', 1)
    assert not b.trade('tax', 'tax', 1) and not b.trade('pay', 'coin_wage', 1)
    assert b.trade('d', 'order_water', 2, 'Mira') and b.trade('e', 'order_water', 2, 'Kabir')
    for h in b.homes.values():
        h.daily_needs()
    eaten = sum((h.eaten for h in b.homes.values()), Counter())
    assert eaten == Counter(flatbread=5, spring_water=4)
    assert b.homes['Kabir'].unmet == Counter(spring_water=1)
    assert b.store['flatbread'] + b.merchant['flatbread'] + eaten['flatbread'] == 18
    assert b.coins == 3 and b.coins + b.merchant_coins == 15
    print("AS-F25 PASS shifts=2 in_kind_bread=5 unmet_water=1 trade_balance=3 coin_total=15 failures=0")


if __name__ == '__main__':
    run()
