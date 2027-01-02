"""Annual cohort transitions with a replayable per-person event history."""
from collections import Counter
from dataclasses import dataclass, field
from hashlib import sha256

# Final qualification, minimum years spent in the tier.
TIERS = (("starter", 2), ("elementary", 5), ("high", 5), ("university", 4))


@dataclass
class Person:
    uid: int
    age: int = 0
    grade: int = 0
    years: int = 0
    status: str = "child"
    partner: int = 0
    history: list = field(default_factory=list)

    def record(self, event):
        self.history.append((self.age, event))

    def enroll(self, tier):
        if not (6 <= self.age <= 30 and self.grade == tier < len(TIERS)):
            return False
        if self.status in ("dropout", "student"):
            return False
        self.status = "student"
        self.record("enter "+TIERS[tier][0])
        return True

    def advance(self):
        if self.age == 65:
            self.status = "retired"
            self.record("retire")
        if self.status == "student":
            if self.age > 30:
                self.status = "worker"
                self.record("age exit")
            elif (self.uid*17+self.age*11) % 103 == 0:
                self.status = "dropout"
                self.record("dropout")
            elif self.uid % 11 or self.age % 2 == 0:
                self.years += 1
                if self.years == TIERS[self.grade][1]:
                    self.record("pass "+TIERS[self.grade][0])
                    self.grade += 1
                    self.years = 0
                    self.status = "worker"
        if self.status in ("child", "worker"):
            self.enroll(self.grade)
        self.age += 1


def form(a, b):
    if a.uid == b.uid or min(a.age, b.age) < 18 or a.partner or b.partner:
        return False
    for first, second in ((a,b), (b,a)):
        first.partner = second.uid
        first.record("family "+str(second.uid))
    return True


def simulate():
    people = []
    for year in range(80):
        if year < 40:
            people.extend(Person(i+1) for i in range(year*250, (year+1)*250))
        for person in people:
            person.advance()
        adults = [person for person in people if person.age == 18]
        for a, b in zip(adults[::2], adults[1::2]):
            ok = form(a, b)
            assert ok
    totals = Counter()
    cohorts = Counter()
    digest = sha256()
    for person in people:
        cohorts[person.age//10] += 1
        passed = 0
        for age, event in person.history:
            if event.startswith("enter"):
                assert 6 <= age <= 30 and event == "enter "+TIERS[passed][0]
            if event.startswith("pass"):
                assert event == "pass "+TIERS[passed][0] and age <= 30
                passed += 1
            if event.startswith("family"):
                assert age >= 18 and people[person.partner-1].partner == person.uid
            totals[event.split()[0]] += 1
        digest.update(repr(person.history).encode())
    assert totals["dropout"] and totals["age"] and totals["retire"] == 3750
    return digest.hexdigest(), totals, sorted(cohorts.items())


if __name__ == "__main__":
    assert not form(Person(1,17), Person(2,20))
    assert not Person(3,18).enroll(3) and not Person(4,31).enroll(0)
    result = simulate()
    assert result == simulate()
    digest, totals, groups = result
    print("F02 PASS people=10000 families=5000 dropouts=%d retired=%d cohorts=%s replay=%s" %
          (totals["dropout"], totals["retire"], groups, digest[:16]))
