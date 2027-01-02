"""Coverage under finite staff, supplies, distance and service backlogs."""
from collections import Counter
from dataclasses import dataclass

SERVICES = ('health', 'safety', 'leisure', 'environment')


@dataclass(frozen=True)
class Facility:
    kind: str
    position: int
    reach: int
    slots: int
    worker: str


class City:
    def __init__(self, facilities):
        self.sites = tuple(facilities)
        self.people = {i: (i % 3) * 100 for i in range(90)}
        self.day = 0
        self.gaps = {i: Counter() for i in self.people}
        self.scores = {i: 80 for i in self.people}
        self.events = {}
        self.stock = Counter({s: 2000 for s in SERVICES})
        self.covered = Counter()
        self.absent = set()

    def step(self, closed=()):
        self.day += 1
        needs = {s: set() for s in SERVICES}
        absenteeism = self.absent
        for i in self.people:
            g = self.gaps[i]
            # Pressure accumulates from missed services. Events have fixed
            # identity and integer thresholds so runs can be compared.
            pressure = min(35, g['environment'] + g['health'])
            if (17 * i + 29 * self.day) % 100 < 15 + pressure:
                needs['health'].add(i)
            if (31 * i + 11 * self.day) % 100 < 4 + min(16, g['safety'] + g['leisure']):
                needs['safety'].add(i)
                self.events[(self.day, i)] = 'abstract disturbance'
            if (self.day + i) % 2 == 0:
                needs['leisure'].add(i)
            needs['environment'].add(i)

        workers = set()
        served = {s: set() for s in SERVICES}
        for site in self.sites:
            k = site.kind
            if site.worker in workers or site.worker in closed or site.worker in absenteeism:
                continue
            pool = needs[k] - served[k]
            distance = lambda i: abs(self.people[i] - site.position)
            eligible = [i for i in pool if distance(i) <= site.reach]
            eligible.sort(key=lambda i: (-self.gaps[i][k], distance(i), i))
            count = min(site.slots, self.stock[k], len(eligible))
            if count:
                served[k].update(eligible[:count])
                self.stock[k] -= count
                self.covered[k] += count
                workers.add(site.worker)
        for i in self.people:
            for k in SERVICES:
                if i in needs[k] and i not in served[k]:
                    self.gaps[i][k] = min(30, self.gaps[i][k] + 2)
                elif i in served[k]:
                    self.gaps[i][k] = max(0, self.gaps[i][k] - 3)
            target = max(0, 100 - sum(self.gaps[i].values()))
            self.scores[i] = (3 * self.scores[i] + target + 2) // 4
        self.absent = {str(i) for i in self.people if self.scores[i] < 45 and (self.day + i) % 3 == 0}
        assert self.stock + self.covered == Counter({s: 2000 for s in SERVICES})
        return served

    def mean(self):
        return sum(self.scores.values()) / len(self.people)


def run():
    local = [Facility(k, 0, 50, 30, str(i * 3)) for i, k in enumerate(SERVICES)]
    remote = [Facility(k, 150, 50, 60, str(i * 3 + 1)) for i, k in enumerate(SERVICES)]
    underserved, complete = City(local), City(local + remote)
    for _ in range(20):
        a = underserved.step()
        b = complete.step()
        assert all(all(underserved.people[i] == 0 for i in ids) for ids in a.values())
        assert len(b['environment']) == 90
    assert underserved.mean() < complete.mean() and len(underserved.events) > len(complete.events)
    assert underserved.absent and not complete.absent
    low = underserved.mean()
    events = len(underserved.events)
    underserved.sites += tuple(remote)
    for _ in range(12):
        underserved.step()
    assert underserved.mean() > low
    outages = City(local + [Facility('environment', 150, 50, 60, '9')])
    for _ in range(20):
        report = outages.step(closed={'0'})
        assert not report['health'] and len(report['environment']) <= 30
    complete.step()
    complete.step()
    assert len(complete.step()['environment']) == 20 and complete.stock['environment'] == 0
    assert not complete.step()['environment']
    print("AS-F26 PASS residents=90 low=%.2f recovered=%.2f events_day20=%d environment_stockout_day=23 failures=0" %
          (low, underserved.mean(), events))


if __name__ == '__main__':
    run()
