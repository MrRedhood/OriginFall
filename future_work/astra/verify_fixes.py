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


class Supply(unittest.TestCase):
    def test_invalid_keys_do_not_reserve(self):
        route = case(21)["Route"]()
        trade = case(22)
        market = trade["Market"]()
        for key in (1, True, [], {}, " ", None):
            self.assertFalse(route.book(key, 5))
            self.assertFalse(route.cancel(key))
            self.assertFalse(market.contract(key, trade["Order"](5, 6)))
            self.assertFalse(market.close(key, "deliver"))
        self.assertEqual(route.stocks["farm"], 24)
        self.assertEqual((market.cash, market.goods, market.held), (100, 30, {}))
        self.assertTrue(market.contract("1", trade["Order"](5, 6)))
        self.assertFalse(market.close(True, "deliver"))
        self.assertTrue(market.close("1", "cancel"))
        self.assertEqual((market.cash, market.goods), (100, 30))

    def test_route_closure_and_reopening(self):
        route = case(21)["Route"]()
        self.assertTrue(route.book("a", 10))
        with self.assertRaises(ValueError):
            route.tick(["unknown"])
        self.assertEqual((route.fuel, route.day), (20, 0))
        route.tick()
        self.assertFalse(route.cancel("a"))
        for _ in range(6):
            route.tick(["ship"])
        self.assertEqual((route.cargo["a"].owner, route.cargo["a"].units), ("port", 9))
        self.assertEqual((route.fuel, route.spoiled), (19, 1))
        for _ in range(9):
            route.tick()
        self.assertEqual(route.receipts, {"a": (15, "market", 6)})
        self.assertEqual((route.fuel, route.spoiled, route.stocks["market"]), (10, 4, 6))
        self.assertFalse(route.cancel("a"))

    def test_freight_matrix(self):
        from itertools import product
        freight = case(21)
        sizes = range(1, 11)
        for a, b, fuel, mode in product(sizes, sizes, range(21), freight["MODES"]):
            with self.subTest(a=a, b=b, fuel=fuel, mode=mode):
                r = freight["Route"]()
                r.fuel = fuel
                self.assertTrue(r.book("a", a) and r.book("b", b))
                for day in range(23):
                    r.tick([mode] if 2 <= day < 7 else [])
                    units = sum(c.units for c in r.cargo.values())
                    self.assertEqual(sum(r.stocks.values()) + units + r.spoiled, 24)
                    self.assertTrue(0 <= r.fuel <= fuel)
                for key in list(r.cargo):
                    self.assertTrue(r.cancel(key))
                self.assertEqual(len(r.receipts) + len(r.cancelled), 2)
                self.assertEqual(sum(r.stocks.values()) + r.spoiled, 24)
                if fuel == 20:
                    self.assertEqual(r.stocks["market"], max(a-4, 0) + max(b-4, 0))

    def test_cancel_stranded_load(self):
        route = case(21)["Route"]()
        route.fuel = 1
        self.assertTrue(route.book("a", 10))
        for _ in range(5):
            route.tick()
        self.assertTrue(route.cancel("a"))
        self.assertFalse(route.cancel("a"))
        self.assertFalse(route.book("a", 1))
        self.assertEqual(route.cancelled, {"a": (5, "port", 9)})
        self.assertEqual((route.stocks["farm"], route.stocks["port"], route.spoiled), (14, 9, 1))
        self.assertEqual(route.fuel, 0)
        self.assertTrue(route.book("b", 5))
        self.assertTrue(route.cancel("b"))
        self.assertEqual(route.stocks["farm"], 14)

    def test_warehouse_priority(self):
        distributor = case(23)["Distributor"]
        for invalid in (-1, True, 0.5):
            with self.assertRaises(ValueError):
                distributor(invalid)
        d = distributor(1)
        for bad in (("milk", "milk", "bread", "linen"), {"milk", "bread", "linen"}, ("bread",)):
            with self.assertRaises(ValueError):
                d.tick(0, bad)
        self.assertEqual((d.power, d.load, d.store["milk"]), (1, [], 60))
        d.tick(4, iter(("bread", "milk", "linen")))
        self.assertEqual(d.load, [{"bread": 16}])
        d.tick(20)
        self.assertEqual((d.power, d.waste["milk"], d.store["milk"]), (0, 6, 54))

    def test_factory_payment_and_shortages(self):
        f = case(24)["Press"]()
        args = ("plywood_panel", "Industrial", "wood.panels")
        f.store["concrete_mix"] -= 1
        self.assertFalse(f.build("Ravi"))
        self.assertEqual((f.hours, f.clock, f.store["concrete_mix"]), (0, 0, 81))
        f.store["concrete_mix"] += 1
        for _ in range(916):
            self.assertTrue(f.build("Ravi"))
        self.assertEqual(len(f.construction), 3)
        self.assertTrue(f.service("Ada"))
        for invalid in (True, {}, " "):
            self.assertFalse(f.start(invalid, *args))
        self.assertEqual(f.store["oak_plank"], 24)
        for name, crew, hours in (("service-945", ["Ira"], 8), ("b", ["Ira","Noor"], 5)):
            self.assertTrue(f.start(name, *args))
            power = f.store["electricity"]
            f.store["electricity"] = 1
            self.assertFalse(f.hour(crew))
            self.assertEqual((f.job["hours"], f.store["electricity"]), (0, 1))
            f.store["electricity"] = power
            for _ in range(hours):
                self.assertTrue(f.hour(crew))
            self.assertTrue(f.ship())
        f.store["fired_brick"] -= 1
        self.assertFalse(f.service("Ada"))
        self.assertEqual((f.clock, f.wear, f.store["structural_steel_beam"]), (937, 2, 6))
        f.store["fired_brick"] += 1
        self.assertTrue(f.service("Ada"))
        self.assertEqual(f.paid["service-945"]["hours"], 8)
        self.assertEqual(f.maintenance[945][0], "Ada")
        self.assertEqual((f.dispatch, f.offcuts, f.power_used), (20, 4, 26))
        self.assertFalse(f.start("service-945", *args))


if __name__ == "__main__":
    unittest.main()
