"""Emergency requests reserve one qualified crew and a vehicle until return."""
from dataclasses import dataclass
from pathlib import Path
from runpy import run_path
import json

Roads = run_path(str(Path(__file__).resolve().parents[1]/"F04"/"run.py"))["Roads"]


@dataclass
class Unit:
    service: str
    base: int
    fuel: int
    free_at: int = 0


class Fleet:
    def __init__(self, graph, units, crew):
        self.graph = graph
        self.units = units
        self.crew = crew
        self.ready = {uid:0 for uid in crew}
        self.receipts = {}

    def schedule(self, incident, service, destination, now):
        if incident in self.receipts:
            return None
        choices = []
        for uid, unit in self.units.items():
            if unit.service != service:
                continue
            route = self.graph.route(unit.base, destination, "drive")
            if not route:
                continue
            fuel = 2*(len(route.path)-1)
            if unit.fuel < fuel:
                continue
            for person, (station, skills) in self.crew.items():
                if station == unit.base and service in skills:
                    depart = max(now, unit.free_at, self.ready[person])
                    choices.append((depart+route.cost,uid,person,depart,fuel,route))
        if not choices:
            return None
        arrival,uid,person,depart,fuel,r = min(choices)
        end = arrival+3+r.cost
        trip = dict(id="trip/"+incident, vehicle=uid, staff=person, depart=depart,
                    arrival=arrival, returned=end, fuel=fuel, path=list(r.path),
                    revision=r.revision, service=service, status="scheduled")
        self.units[uid].fuel -= fuel
        self.units[uid].free_at = self.ready[person] = end
        self.receipts[incident] = trip
        return dict(trip, path=trip["path"].copy())

    def attend(self, incident, now):
        leg = self.receipts[incident]
        if leg["status"] != "scheduled" or now < leg["arrival"]:
            return False
        if leg["revision"] != self.graph.revision:
            leg["status"] = "aborted"
            return False
        leg["status"] = "served"
        return True


if __name__ == "__main__":
    road = Roads()
    road.edit(0,1,"paved")
    road.edit(1,2,"bridge")
    fleet = Fleet(road, {"a":Unit("ambulance",1,2,15), "b":Unit("ambulance",0,4),
                         "c":Unit("fire",0,4), "d":Unit("maintenance",0,4)},
                  {"Asha":(0,["fire","ambulance"]), "Jia":(1,["ambulance"])})
    first = fleet.schedule("a1","ambulance",2,0)
    assert first["vehicle"] == "b" and first["arrival"] == 6
    assert fleet.schedule("a1","fire",2,0) is None
    first["path"].clear()
    assert fleet.receipts["a1"]["path"] == [0,1,2]
    fire = fleet.schedule("f1","fire",2,0)
    assert fire["depart"] == first["returned"] == 15
    assert fleet.schedule("f2","fire",2,1) is None
    assert fleet.schedule("m1","maintenance",1,2) is None
    fleet.crew["Kai"] = (0,["maintenance"])
    fleet.ready["Kai"] = 7
    repair = fleet.schedule("m1","maintenance",1,2)
    assert repair["depart"] == 7 and not fleet.attend("a1",5)
    assert fleet.attend("a1",6) and not fleet.attend("a1",7)
    assert fleet.attend("m1",9)
    road.edit(1,2,None)
    assert not fleet.attend("f1",21) and fleet.receipts["f1"]["status"] == "aborted"
    rows = json.loads(json.dumps(fleet.receipts))
    assert rows == fleet.receipts and len({r["id"] for r in rows.values()}) == 3
    assert sum(u.fuel for u in fleet.units.values())+sum(r["fuel"] for r in rows.values()) == 14
    print("F05 PASS trips=3 served=2 aborted=1 fuel_reserved=10 original_fuel=14")
