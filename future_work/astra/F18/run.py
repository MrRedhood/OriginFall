"""Citizen-only life records with limited care, refuge and funeral capacity."""
from dataclasses import dataclass


@dataclass(frozen=True)
class Person:
    name: str
    age: int
    household: int
    housed: bool


class Services:
    def __init__(self, registry, beds, refuge, graves, burners, fuel):
        self.registry = dict(registry)
        self.cap = {'care': beds, 'refuge': refuge}
        self.lodging = {}
        self.graves = graves
        self.burners = burners
        self.fuel = fuel
        self.day = 0
        self.burned_today = 0
        self.deaths = {}
        self.burials = {}
        self.grief = {}

    def admit(self, uid, where):
        p = self.registry.get(uid)
        if (not isinstance(p, Person) or uid in self.deaths or uid in self.lodging
                or where not in self.cap or list(self.lodging.values()).count(where) >= self.cap[where]):
            return False
        if (where == 'care' and p.age < 65) or (where == 'refuge' and p.housed):
            return False
        self.lodging[uid] = where
        return True

    def die(self, uid):
        p = self.registry.get(uid)
        if not isinstance(p, Person) or uid in self.deaths:
            return False
        self.deaths[uid] = (self.day, p.name, p.household)
        self.lodging.pop(uid, None)
        for kin, survivor in self.registry.items():
            if kin not in self.deaths and isinstance(survivor, Person) and survivor.household == p.household:
                self.grief[kin, uid] = self.day + 7
        return True

    def morale(self, uid):
        if uid not in self.registry or uid in self.deaths or not isinstance(self.registry[uid], Person):
            raise ValueError('No living citizen')
        return max(0, 100 - sum(15 for (kin, _), until in self.grief.items()
                                if kin == uid and until > self.day))

    def inter(self, uid, mode):
        if uid not in self.deaths or uid in self.burials:
            return False
        if mode == 'grave' and self.graves > 0:
            self.graves -= 1
        elif mode == 'cremation' and self.burners > self.burned_today and self.fuel >= 2:
            self.fuel -= 2
            self.burned_today += 1
        else:
            return False
        self.burials[uid] = (self.day, mode)
        return True

    def advance(self):
        self.day += 1
        self.burned_today = 0


if __name__ == '__main__':
    registry = {1: Person('Tara', 73, 7, True), 2: Person('Sam', 67, 7, False),
                3: Person('Sam', 40, 8, False), 4: Person('Kai', 22, 7, True),
                5: Person('Jai', 54, 7, False), 6: {'species': 'goat'}}
    s = Services(registry, 1, 1, 1, 1, 4)
    assert not s.die(6) and not s.die(99) and not s.deaths
    assert not s.admit(1, 'refuge') and not s.admit(4, 'care')
    assert s.admit(1, 'care') and not s.admit(2, 'care')
    assert s.admit(3, 'refuge') and not s.admit(5, 'refuge')
    assert s.die(1) and not s.die(1) and s.admit(2, 'care')
    assert s.morale(4) == 85 and s.morale(3) == 100
    assert s.inter(1, 'grave') and not s.inter(1, 'cremation')
    assert s.die(2) and not s.inter(2, 'grave') and s.inter(2, 'cremation')
    assert s.die(3) and not s.inter(3, 'cremation') and s.admit(5, 'refuge')
    assert s.morale(4) == 70
    s.advance()
    assert s.inter(3, 'cremation') and not s.fuel
    for _ in range(6):
        s.advance()
    assert s.morale(4) == 100 and set(s.deaths) == set(s.burials) == {1, 2, 3}
    print('AS-F18 PASS citizens=5 lifetime_deaths=3 graves=1 cremations=2 animal_records=0 morale=100')
