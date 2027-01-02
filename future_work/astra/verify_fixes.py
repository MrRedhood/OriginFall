"""Focused regressions that also run when Python assertions are disabled."""
import json
from pathlib import Path
from runpy import run_path
import tempfile
import unittest


def case(i):
    return run_path(str(Path(__file__).parent / f"F{i:02}" / "run.py"))


class Defects(unittest.TestCase):
    def setUp(self):
        self.roads = case(4)["Roads"]()
        self.roads.edit(0, 1, "paved")
        self.roads.edit(1, 2, "bridge")

    def test_dispatch(self):
        m = case(5)
        fleet = m["Fleet"](self.roads, {"van": m["Unit"]("fire", 0, 20)}, {"A": (0, ["fire"])})
        fleet.schedule("a", "fire", 2, 0)["path"].clear()
        self.assertEqual(fleet.receipts["a"]["path"], [0, 1, 2])

    def test_bridge(self):
        bus = case(6)["Traffic"](self.roads, 2, {0})
        bus.enter(1, [0, 2])
        bus.tick()
        self.roads.edit(1, 2, None)
        for _ in range(4):
            bus.tick()
        self.assertEqual(bus.finished, 0)
        self.roads.edit(1, 2, "bridge")
        for _ in range(3):
            bus.tick()
        self.assertEqual(bus.finished, 1)

    def test_refuge(self):
        m = case(9)
        home = m["Home"](1, (2,))
        for second in (m["Home"](2, (2,)), m["Home"](1, (3,))):
            with self.assertRaises(ValueError):
                m["Works"]([home, second], 10, 2)
        work = m["Works"]([home], 10, 1)
        work.begin(1)
        work.close(1, False)
        self.assertEqual(work.refuge, {})

    def test_heat(self):
        m = case(13)
        stock = {"logs": 1}
        with self.assertRaises(ValueError):
            m["supply"]([m["Home"]("A", 0, 1)], -20, {0: 0}, {}, stock, ["logs", "electricity"])
        self.assertEqual(stock, {"logs": 1})

    def test_calendar(self):
        research = case(19)["Research"]
        for speed in (1, 2, 3, 5):
            model = research()
            model.advance(180000, 0, [])
            days = 0
            for n in (31,31,30,31,30,31,31,28,31,30,31,30):
                model.advance(180000//speed-1, speed, [])
                self.assertEqual(model.day, days+n-1)
                model = research.restore(model.snapshot())
                model.advance(1, speed, [])
                days += n
                self.assertEqual((model.day, model.clock), (days, 0))
        legacy = dict(json.loads(research().snapshot()), version=2, clock=5999)
        model = research.restore(json.dumps(legacy))
        self.assertEqual((model.day, model.clock), (0,5806))
        for speed in (8,30,120):
            with self.assertRaises(ValueError):
                model.advance(1, speed, [])

    def test_credits(self):
        research = case(19)["Research"]
        row = json.loads(research().snapshot())
        row["progress"]["university"] = 15*36500-1
        with self.assertRaises(ValueError):
            research.restore(json.dumps(row))
        row["day"] = 1
        row["progress"].update(university=100, fallback=100)
        with self.assertRaises(ValueError):
            research.restore(json.dumps(row))

    def test_regions(self):
        world = case(20)["World"]
        for km in (500,1000,1500):
            w = world(km)
            edge = km*1000 - 1
            self.assertEqual(w.address(edge, edge), (km//10)**2-1)
            self.assertEqual(w.address(9999, 0), 0)
            self.assertEqual(w.address(10000, 0), 1)
            self.assertEqual(len(w.foreground(edge, edge)), 4)
            for x,z in ((km*500, 10000), (km*500+5000, 15000), (edge,edge)):
                ids = w.foreground(x,z)
                before = {i:w.stock(i) for i in ids}
                w.step_at(x,z)
                w = world.load(w.save())
                self.assertEqual((w.x_m, w.z_m), (x,z))
                self.assertEqual(before, {i:w.stock(i) for i in ids})
            with self.assertRaises(ValueError):
                w.address(edge+1, 0)

    def test_cargo(self):
        world = case(20)["World"]
        row = json.loads(world().save())
        for change in (dict(shipped=999999), dict(region_m=12000), dict(active=0), dict(day=True)):
            with self.assertRaises(ValueError):
                world.load(json.dumps(dict(row, **change)))

    def test_receipts(self):
        store = case(31)["Store"]
        with tempfile.TemporaryDirectory() as folder:
            initial = {"a":2, "b":0}
            s = store.create(folder, initial)
            event = dict(n=1, prev=s.head, units=1, receipt="one", to="b", **{"from":"a"})
            s.apply(event, True)
            event["units"] = 3
            copy = s.state()
            copy["events"][0]["units"] = 4
            copy["balances"]["b"] = 30
            s.compact()
            reopened = store(folder, initial)
            self.assertEqual(reopened.balances, {"a":1, "b":1})
            self.assertEqual(reopened.events[0]["units"], 1)


if __name__ == "__main__":
    unittest.main()
