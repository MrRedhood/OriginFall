"""Opt-in zoning. Reserve finite resources and demand before scheduling."""
from collections import Counter


class Town:
    def __init__(self):
        self.unlocked = set()
        self.enabled = False
        self.parcels = {i:4 for i in range(8)}
        self.roads = set(range(7))
        self.demand = Counter(residential=8, commercial=7, industrial=4, office=2)
        self.stock = Counter(timber=50, brick=24)
        self.projects = {}
        self.capacity = Counter()
        self.last = 0

    def start(self, parcel, kind, density):
        if not self.enabled or "zoning" not in self.unlocked:
            return False
        if parcel not in self.parcels or parcel not in self.roads or parcel in self.projects:
            return False
        if density not in (1,2,4) or density > self.parcels[parcel]:
            return False
        if density > 1 and "density" not in self.unlocked:
            return False
        if kind == "mixed" and density >= 2:
            spaces = Counter(residential=density//2, commercial=density//2)
        elif kind in self.demand:
            spaces = Counter({kind:density})
        else:
            return False
        bill = Counter(timber=2*density, brick=density)
        if not spaces <= self.demand or not bill <= self.stock:
            return False
        self.stock.subtract(bill)
        self.demand.subtract(spaces)
        self.projects[parcel] = dict(hours=density*8, bill=bill, spaces=spaces)
        return True

    def shift(self, day, workers):
        if day != self.last+1:
            raise ValueError("duplicate day")
        hours = 8*len(set(workers))
        for parcel, p in sorted(self.projects.items()):
            if parcel not in self.roads or p["hours"] == 0:
                continue
            used = min(hours, p["hours"])
            p["hours"] -= used
            hours -= used
            if not p["hours"]:
                self.capacity.update(p["spaces"])
        self.last = day


if __name__ == "__main__":
    t = Town()
    assert not t.start(0,"office",1)
    t.enabled = True
    assert not t.start(0,"office",1)
    t.unlocked.add("zoning")
    assert not t.start(0,"office",2)
    t.unlocked.add("density")
    assert not t.start(7,"mixed",2) and not t.start(8,"office",1)
    assert not t.start(0,"mixed",8)
    for i,kind in enumerate(["mixed","residential","commercial","industrial","office"]):
        assert t.start(i, kind, 2 if i == 4 else 4)
    assert not t.start(5,"office",1) and not t.start(0,"commercial",1)
    t.stock["brick"] = 0
    assert not t.start(6,"commercial",1)
    t.stock["brick"] = 6
    assert not t.capacity and t.stock == {"timber":14,"brick":6}
    t.shift(1,[])
    assert t.projects[0]["hours"] == 32
    t.shift(2,["A","A"])
    assert t.projects[0]["hours"] == 24
    t.roads.remove(0)
    t.shift(3,list(range(24)))
    assert t.capacity["residential"] == 4
    t.roads.add(0)
    t.shift(4,["A","B","C"])
    assert t.capacity == {"residential":6,"commercial":6,"industrial":4,"office":2}
    assert t.demand.total()+t.capacity.total() == 21
    print("F07 PASS projects=5 spaces=18 demand_left=3 timber_spent=36 brick_spent=18")
