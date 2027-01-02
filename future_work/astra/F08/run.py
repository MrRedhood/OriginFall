"""Tile-level service and congestion indicators with editable district policy."""
from dataclasses import dataclass, replace


@dataclass(frozen=True)
class Policy:
    min_service: int = 75
    max_load: int = 80
    pressure_limit: int = 115

    def edit(self, **changes):
        draft = replace(self, **changes)
        for v in vars(draft).values():
            if type(v) is not int or not 1 <= v <= 200:
                raise ValueError("threshold")
        if draft.min_service > 100:
            raise ValueError("service exceeds 100%")
        return draft


def heatmap(cells, policies, industrial=False):
    out = {}
    for xy, (zone, homes, served, trips, road_capacity, demand) in cells.items():
        p = policies[zone]
        if not (0 <= served <= homes and homes > 0 and road_capacity > 0 and
                trips >= 0 and demand >= 0):
            raise ValueError("invalid observation")
        service = 100*served//homes
        load = 100*trips//road_capacity
        flags = []
        if service < p.min_service:
            flags.append("add service")
        if load > p.max_load:
            flags.append("divert traffic")
        # Relative scores only. They authorize no payments.
        value = max(1, 100+service//2-load//3) if industrial else None
        pressure = value*demand//homes if industrial else None
        if industrial and pressure > p.pressure_limit:
            flags.append("plan homes")
        out[xy] = dict(service=service, load=load, value=value, pressure=pressure,
                       policy=vars(p).copy(), recommendations=flags)
    return out


if __name__ == "__main__":
    policies = {"hill":Policy(), "valley":Policy()}
    city = {(x,y):("hill" if x<8 else "valley",20,15,8,10,24)
            for x in range(16) for y in range(16)}
    city[15,15] = ("valley",20,8,30,10,10)
    early = heatmap(city, policies)
    assert early[0,0]["value"] is None and early[0,0]["recommendations"] == []
    late = heatmap(city, policies, True)
    assert late[0,0]["pressure"] == 133 and late[0,0]["recommendations"] == ["plan homes"]
    assert late[15,15]["recommendations"] == ["add service","divert traffic"]
    policies["hill"] = policies["hill"].edit(min_service=76, max_load=79, pressure_limit=140)
    changed = heatmap(city, policies, True)
    assert changed[0,0]["recommendations"] == ["add service","divert traffic"]
    assert sum(late[k] != changed[k] for k in late) == 128
    try:
        policies["hill"].edit(min_service=101)
        raise AssertionError("bad threshold")
    except ValueError:
        pass
    print("F08 PASS tiles=256 edited_tiles=128 pressure=133 overloaded_pct=300")
