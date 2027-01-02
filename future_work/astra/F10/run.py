"""District stamping with immutable quotes and all-or-none reversal."""
from collections import Counter
from dataclasses import dataclass, replace


# Width, depth, title of required research, materials, crew hours.
CATALOG = {"home": (2,3,"timber",{"logs":5,"stone":2},16),
           "well": (1,2,"water",{"stone":6},24),
           "hall": (4,2,"assembly",{"logs":12,"stone":8},40)}


@dataclass(frozen=True)
class Plan:
    parts: tuple
    cells: frozenset
    materials: tuple
    hours: int
    gates: frozenset


def copy_district(existing):
    left = min(x for _,x,_,_ in existing)
    top = min(y for _,_,y,_ in existing)
    return tuple((k,x-left,y-top,turn) for k,x,y,turn in existing)


def quote(parts, origin, rotation):
    if not parts or len(parts) > 64 or rotation not in range(4):
        raise ValueError("invalid stamp")
    cost = Counter()
    cells, gates = set(), set()
    hours = 0
    oriented = []
    for kind, x, y, angle in parts:
        if angle not in range(4):
            raise ValueError("orientation")
        w,d,gate,bill,duration = CATALOG[kind]
        if angle%2:
            w,d = d,w
        for _ in range(rotation):
            x,y,w,d = -y-d,x,d,w
        footprint = {(x+i,y+j) for i in range(w) for j in range(d)}
        if cells & footprint:
            raise ValueError("internal overlap")
        cells.update(footprint)
        cost.update(bill)
        gates.add(gate)
        hours += duration
        oriented.append((kind,x,y,(angle+rotation)%4))
    dx = origin[0]-min(x for x,y in cells)
    dy = origin[1]-min(y for x,y in cells)
    stamp = tuple((k,x+dx,y+dy,t) for k,x,y,t in oriented)
    return Plan(stamp,frozenset((x+dx,y+dy) for x,y in cells),
                tuple(sorted(cost.items())),hours,frozenset(gates))


class Sandbox:
    def __init__(self):
        self.land = {(x,y) for x in range(12) for y in range(12)}
        self.research = {"timber","water"}
        self.stock = Counter(logs=34,stone=32)
        self.occupant = {}
        self.plans = {}
        self.work = {}
        self.serial = 0

    def place(self, parts, origin, turns, preview):
        plan = quote(parts,origin,turns)
        bill = Counter(dict(plan.materials))
        if preview != plan or not plan.gates <= self.research or not bill <= self.stock:
            return None
        if not plan.cells <= self.land or not plan.cells.isdisjoint(self.occupant):
            return None
        self.serial += 1
        self.stock.subtract(bill)
        self.plans[self.serial] = plan
        self.work[self.serial] = 0
        self.occupant.update(dict.fromkeys(plan.cells,self.serial))
        return self.serial

    def shift(self, ticket, hours):
        if ticket not in self.plans or type(hours) is not int or not 0 < hours <= 8:
            return False
        plan = self.plans[ticket]
        if self.work[ticket]+hours > plan.hours:
            return False
        self.work[ticket] += hours
        return True

    def undo(self, ticket, proof):
        plan = self.plans.get(ticket)
        if not plan or plan != proof or self.work[ticket] != 0:
            return False
        if any(self.occupant.get(tile) != ticket for tile in plan.cells):
            return False
        for tile in plan.cells:
            del self.occupant[tile]
        self.stock.update(dict(plan.materials))
        del self.plans[ticket], self.work[ticket]
        return True


if __name__ == "__main__":
    parts = copy_district([("home",21,17,0),("well",24,17,0),("hall",21,21,0)])
    turn = parts
    for _ in range(4):
        q = quote(turn,(0,0),1)
        assert len(q.cells) == 16 and q.hours == 80
        turn = q.parts
    assert turn == parts and q.materials == (("logs",17),("stone",16))
    try:
        quote(parts+parts,(0,0),1)
        raise AssertionError("internal collision")
    except ValueError:
        pass
    city = Sandbox()
    rotated = quote(parts,(0,0),1)
    assert city.place(parts,(0,0),1,rotated) is None
    city.research.add("assembly")
    assert city.place(parts,(11,11),0,quote(parts,(11,11),0)) is None
    assert city.place(parts,(0,0),1,replace(rotated, materials=())) is None
    ticket = city.place(parts,(0,0),1,rotated)
    assert city.work[ticket] == 0
    assert city.place(parts,(0,0),1,rotated) is None
    assert not city.undo(ticket,q)
    assert city.undo(ticket,rotated) and not city.undo(ticket,rotated)
    assert city.stock == {"logs":34,"stone":32} and not city.occupant
    new = city.place(parts,(0,0),1,rotated)
    assert ticket != new and not city.undo(ticket,rotated)
    assert city.shift(new,8) and not city.undo(new,rotated)
    for _ in range(9):
        assert city.shift(new,8)
    assert city.work[new] == 80 and not city.shift(new,8)
    print("F10 PASS turns=4 tiles=16 logs=17 stone=16 hours=80 refunds=1")
