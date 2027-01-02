"""Compact population arrays, expandable on-disk history, bounded view cache."""
from array import array
from collections import Counter
from hashlib import sha256
import sqlite3
import tempfile
import time
import tracemalloc


class Store:
    def __init__(self, n, db):
        self.ids = array("I", range(1, n+1))
        self.household = array("I", (i//4 for i in range(n)))
        self.next_id = n+1
        self.db = db
        self.db.execute("CREATE TABLE deaths(id INTEGER PRIMARY KEY, family, day, cause)")

    def replace(self, slot, day, cause):
        with self.db:
            self.db.execute("INSERT INTO deaths VALUES(?,?,?,?)",
                            (self.ids[slot], self.household[slot], day, cause))
        self.ids[slot] = self.next_id
        self.next_id += 1

    def view(self, district):
        near = []
        far = Counter()
        for uid, family in zip(self.ids, self.household):
            zone = family // 64
            if district == zone:
                name = ("Asha", "Kabir", "Neel", "Mira")[uid % 4]
                near.append((uid, f"{name} {family}-{uid}", family))
            else:
                far[zone] += 1
        return near, far


def simulate(n):
    with tempfile.TemporaryDirectory() as temp:
        path = temp+"/history"
        db = sqlite3.connect(path)
        city = Store(n, db)
        digest = sha256()
        for day in range(1, 5):
            for slot in range(0, n, 1000):
                city.replace(slot, day, "age")
            visible, offscreen = city.view(day-1)
            assert len(visible) <= 256 and sum(offscreen.values())+len(visible) == n
            digest.update(repr((visible, sorted(offscreen.items()))).encode())
        db.close()
        archive = sqlite3.connect(path)
        rows = list(archive.execute("SELECT * FROM deaths ORDER BY id"))
        archive.close()
        assert len(rows) == 4*(n//1000) and rows[0] == (1, 0, 1, "age")
        assert rows[-1][2] == 4 and city.ids[0] == n+3*(n//1000)+1
        digest.update(repr(rows).encode())
        digest.update(city.ids.tobytes())
        return digest.hexdigest(), len(rows)


if __name__ == "__main__":
    for n in (1000, 10000, 100000):
        tracemalloc.start()
        start = time.perf_counter()
        result, deaths = simulate(n)
        elapsed = time.perf_counter()-start
        peak = tracemalloc.get_traced_memory()[1]
        tracemalloc.stop()
        assert (result, deaths) == simulate(n)
        print(f"F01 PASS live={n} archived={deaths} peak_python_bytes={peak} "
              f"ms={elapsed*1000:.2f} replay={result[:16]}")
