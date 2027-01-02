"""Game injury points derive strictly from completed work shifts."""
from dataclasses import dataclass, field


@dataclass
class Clinic:
    workers: dict
    kits: int
    day: int = 0
    shifts: dict = field(default_factory=dict)
    wounds: dict = field(default_factory=dict)
    visits: list = field(default_factory=list)

    def work(self, person, task, hours):
        key = self.day, person
        factors = {'mine': 3, 'carry': 1, 'forge': 2}
        if (task not in factors or task != self.workers.get(person) or
                type(hours) is not int or not 1 <= hours <= 8 or
                key in self.shifts or person in self.wounds):
            return False
        points = max(0, hours * factors[task] - 6)
        self.shifts[key] = task, hours, points
        if points:
            self.wounds[person] = key, points
        return True

    def treat(self, staff):
        key = self.day, staff
        if (self.workers.get(staff) != 'medic' or key in self.shifts or
                self.kits <= 0 or not self.wounds):
            return False
        patient = min(self.wounds, key=lambda p: (-self.wounds[p][1], self.wounds[p][0]))
        cause, severity = self.wounds[patient]
        self.kits -= 1
        self.shifts[key] = 'medic', 8, 0
        remaining = max(0, severity - 10)
        self.visits.append((key, cause, severity, remaining))
        if remaining:
            self.wounds[patient] = cause, remaining
        else:
            del self.wounds[patient]
        return True


if __name__ == '__main__':
    c = Clinic({'Ravi': 'mine', 'Devi': 'carry', 'Jaya': 'medic'}, 3)
    assert not c.work('Ravi', 'forge', 8) and not c.work('Devi', 'flood', 1)
    assert not c.work('ghost', 'mine', 8) and not c.work('Ravi', 'mine', 10)
    assert c.work('Devi', 'carry', 8) and c.work('Ravi', 'mine', 8)
    assert not c.treat('Devi') and c.treat('Jaya') and not c.treat('Jaya')
    assert c.visits[0][1] == (0, 'Ravi') and c.wounds['Ravi'][1] == 8
    c.day += 1
    assert not c.work('Ravi', 'mine', 1) and c.treat('Jaya')
    c.day += 1
    assert c.treat('Jaya') and not c.wounds
    c.day += 1
    assert c.work('Ravi', 'mine', 8) and not c.treat('Jaya')
    assert c.kits == 0 and all(v[1] in c.shifts for v in c.visits)
    print('AS-F16 PASS validated_visits=3 recovered=2 kits=0 waiting=1')
