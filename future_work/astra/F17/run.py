"""Replayable settlement warnings, service costs and relief."""
from dataclasses import dataclass, field
import json


@dataclass
class Town:
    fuel: int
    planks: int
    beds: int
    residents: list
    open_road: bool = True
    crew: str = "Sia"
    damage: int = 0
    evacuated: list = field(default_factory=list)
    history: list = field(default_factory=list)

    def advance(self, hazard):
        severity = {'fire': 8, 'flood': 10, 'frost': 4, 'storm': 6}
        if hazard not in severity:
            raise ValueError('Unknown hazard')
        start = len(self.history) * 3
        event = {'id': start // 3, 'hazard': hazard, 'warning': start,
                 'impact': start + 1, 'repair_day': start + 2}
        paid = bool(self.open_road and self.crew and self.fuel >= 2 and self.beds > len(self.evacuated)
                    and len(self.residents) > len(self.evacuated))
        people = []
        if paid:
            self.fuel -= 2
            eligible = [r for r in self.residents if r not in self.evacuated]
            people = eligible[:min(2, self.beds - len(self.evacuated))]
            self.evacuated.extend(people)
        # A staffed vehicle both evacuates and limits the named hazard.
        protection = {'fire': 2, 'flood': 1, 'frost': 1, 'storm': 2}[hazard] if paid else 0
        self.damage += severity[hazard] - protection
        repair = min(self.planks, self.damage) if self.open_road and self.crew else 0
        self.planks -= repair
        self.damage -= repair
        event.update(protection=protection, responder=self.crew if paid else None,
                     repair_worker=self.crew if repair else None, fuel=2 if paid else 0, evacuees=people, planks=repair,
                     displaced=len(self.evacuated), damage=self.damage)
        if not self.damage:
            self.evacuated.clear()
        self.history.append(event)

    @classmethod
    def restore(cls, initial, saved):
        events = json.loads(saved)
        town = cls(*initial)
        for expected in events:
            town.advance(expected['hazard'])
            if town.history[-1] != expected:
                raise ValueError('Invalid event receipt')
        return town


if __name__ == '__main__':
    initial = (4, 11, 3, ['A', 'B', 'C', 'D'])
    t = Town(*initial)
    t.advance('fire')
    assert t.history[0]['evacuees'] == ['A', 'B'] and not t.evacuated
    t.advance('flood')
    r = Town.restore(initial, json.dumps(t.history))
    for town in [t, r]:
        town.advance('frost')
        town.advance('storm')
        assert not town.history[-1]['evacuees'] and town.damage == 14
        assert sum(e['planks'] for e in town.history) == 11
        assert sum(e['fuel'] for e in town.history) == 4
    assert r == t
    for road, beds in [(False, 1), (True, 0)]:
        town = Town(4, 0, beds, ['Pat'], road)
        town.advance('fire')
        assert not town.evacuated and town.fuel == 4
    absent = Town(*initial, crew='')
    absent.advance('fire')
    assert absent.fuel == 4 and absent.planks == 11 and absent.damage == 8
    assert not absent.evacuated and not absent.history[0]['protection']
    r.history[1]['planks'] += 1
    try:
        Town.restore(initial, json.dumps(r.history))
    except ValueError:
        pass
    else:
        raise AssertionError('Accepted altered bill')
    print('AS-F17 PASS warnings=4 paid_trips=2 repairs=11 remaining_damage=14 replay=equal')
