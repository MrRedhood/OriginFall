"""Stable building identities and day-discrete redevelopment with temporary beds."""
from dataclasses import dataclass


@dataclass
class Home:
    uid: int
    residents: tuple
    level: int = 1
    phase: str = "occupied"
    hours: int = 0
    escrow: int = 0
    embedded: int = 4


class Works:
    def __init__(self, homes, stock, beds):
        homes = list(homes)
        self.homes = {h.uid:h for h in homes}
        people = [uid for h in homes for uid in h.residents]
        if len(homes) != len(self.homes) or len(people) != len(set(people)):
            raise ValueError("duplicate home or resident")
        self.stock = stock
        self.beds = beds
        self.refuge = {}
        self.day = 0
        self.loss = 0
        self.shifts = {}

    def begin(self, uid):
        h = self.homes[uid]
        if h.phase != "occupied" or self.stock < 8:
            return False
        if self.beds-len(self.refuge) < len(h.residents):
            return False
        if any(i in self.refuge for i in h.residents):
            return False
        for i in h.residents:
            self.refuge[i] = uid
        self.stock -= 8
        h.phase, h.hours, h.escrow = "reinforce", 16, 8
        return True

    def close(self, uid, success):
        h = self.homes[uid]
        if h.phase == "occupied" or (success and h.hours > 0):
            return False
        if any(self.refuge.get(i) != uid for i in h.residents):
            return False
        # An occupied shell stays intact. Only new fittings can be salvaged.
        installed = 8-h.escrow
        if success:
            h.level += 1
            h.embedded += installed
        else:
            salvage = installed//2
            self.stock += h.escrow+salvage
            self.loss += installed-salvage
        for i in h.residents:
            del self.refuge[i]
        h.phase, h.hours, h.escrow = "occupied", 0, 0
        return True

    def work(self, day, available):
        if day != self.day+1:
            raise ValueError("clock")
        self.day = day
        workers = sorted(set(available))
        # At most one phase per site each day, then crews move down the queue.
        for uid,h in sorted(self.homes.items()):
            if not h.hours:
                continue
            while workers and h.hours:
                self.shifts[day,workers.pop()] = uid
                h.hours -= 8
            if h.hours == 0:
                h.escrow -= 4
                if h.phase == "reinforce":
                    h.phase,h.hours = "fit",16
                else:
                    self.close(uid,True)


if __name__ == "__main__":
    a,b = Home(1,(10,11)), Home(2,(12,13))
    s = Works([a,b],16,3)
    assert s.begin(1) and not s.begin(2) and s.stock == 8
    s.beds = 4
    assert s.begin(2) and not s.begin(2) and len(s.refuge) == 4
    s.work(1,["A","A","B"])
    assert b.hours == 16 and a.phase == "fit" and not s.close(1,True)
    assert s.close(1,False) and not s.close(1,False)
    assert s.stock == 6 and a.level == 1 and not s.begin(1)
    assert s.refuge == {12:2,13:2}
    for day in range(2,6):
        s.work(day,["B"])
    assert not s.refuge and b.level == 2 and b.residents == (12,13)
    assert s.homes[2] is b and s.stock+s.loss+a.embedded+b.embedded == 24
    print("F09 PASS shifts=6 level=2 returned_residents=4 salvage=2 loss=2")
