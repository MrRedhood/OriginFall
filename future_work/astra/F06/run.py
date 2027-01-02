"""Fixed-stop shuttles. Each intersection discharges at most one vehicle per tick."""
from collections import Counter, defaultdict, deque
from pathlib import Path
from runpy import run_path
from time import perf_counter_ns

grid = run_path(str(Path(__file__).resolve().parents[1]/"F04"/"run.py"))["grid"]


class Traffic:
    def __init__(self, graph, cap, window):
        self.graph = graph
        self.cap = cap
        self.window = window
        self.seen = set()
        self.lines = {}
        self.revisions = {}
        self.queues = defaultdict(deque)
        self.off_window = Counter()
        self.boardings = Counter()
        self.waiting = Counter()
        self.riders = Counter()
        self.delivered = self.finished = 0

    def enter(self, uid, stops):
        if uid in self.seen or len(stops) < 2 or len(stops) > 16:
            return False
        if any(stop not in self.graph.adj for stop in stops):
            return False
        # Distant service is summarized by endpoint districts only.
        if self.window.isdisjoint(stops):
            self.off_window[stops[0]//100,stops[-1]//100] += 1
            self.seen.add(uid)
            return True
        if len(self.lines) >= self.cap:
            return False
        path = []
        for start,end in zip(stops,stops[1:]):
            r = self.graph.route(start,end,"drive")
            if not r or len(r.path)<2:
                return False
            path.extend(r.path[:-1])
        path.append(stops[-1])
        self.seen.add(uid)
        self.revisions[uid] = self.graph.revision
        self.lines[uid] = (deque(path),deque(stops))
        self.queues[path[0]].append(uid)
        return True

    def tick(self):
        # Freeze departures first. Never let the same shuttle move twice.
        go = [(node,q.popleft()) for node,q in sorted(self.queues.items()) if q]
        moved = 0
        for node,uid in go:
            path,stops = self.lines[uid]
            if path[0] != node:
                raise RuntimeError("queue and vehicle positions disagree")
            if len(path) > 1 and self.revisions[uid] != self.graph.revision:
                # Rebuild from the current intersection through every pending stop.
                # Keep passengers and the old itinerary intact during a closure.
                replacement = [node]
                for stop in stops:
                    if stop == replacement[-1]:
                        continue
                    route = self.graph.route(replacement[-1], stop, "drive")
                    if not route:
                        replacement = None
                        break
                    replacement.extend(route.path[1:])
                else:
                    path = deque(replacement)
                    self.lines[uid] = path, stops
                if replacement is None:
                    self.queues[node].append(uid)
                    continue
                self.revisions[uid] = self.graph.revision
            path.popleft()
            moved += 1
            if not path:
                self.delivered += self.riders.pop(uid,0)
                self.finished += 1
                del self.lines[uid], self.revisions[uid]
                continue
            if node == stops[0]:
                stops.popleft()
                seats = min(self.waiting[node],8-self.riders[uid])
                self.waiting[node] -= seats
                self.riders[uid] += seats
                self.boardings[node] += seats
            self.queues[path[0]].append(uid)
        return moved


if __name__ == "__main__":
    test = grid(2)
    bus = Traffic(test,1,{0})
    bus.waiting[0] = 4
    assert bus.enter(1, (0,1,3)) and bus.tick()==1
    test.edit(1,3,None)
    test.edit(1,0,None)
    assert bus.tick()==0 and bus.riders[1]==4 and bus.finished==0
    test.edit(1,0,"paved")
    for _ in range(4):
        bus.tick()
    assert bus.finished == 1 and bus.delivered == 4 and not bus.revisions
    g = grid(50)
    timings = []
    for i in range(200):
        t = perf_counter_ns()
        r = g.route(i,2499-i,"drive",2500)
        timings.append(perf_counter_ns()-t)
        assert r and r.visits <= 2500
    sim = Traffic(g,32,set(range(500)))
    sim.waiting.update({0:100,10:120})
    for i in range(32):
        assert sim.enter(i,(0,10,24))
    assert not sim.enter(501,(0,10,24))
    for i in range(32,500):
        assert sim.enter(i,(1100,1200,1400))
    assert not sim.enter(32,(1100,1200,1400))
    assert len(sim.lines) == 32 and sim.off_window[11,14] == 468
    assert sim.tick() == 1 and len(sim.queues[0]) == 31
    for _ in range(60):
        sim.tick()
    assert sim.finished == 32 and sim.delivered == 220 and not sim.lines
    assert sim.boardings == {0:100,10:120}
    print(f"F06 PASS nodes=2500 routes=200 p95_us={sorted(timings)[189]/1000:.1f} "
          "active_cap=32 offscreen=468 passengers=220")
