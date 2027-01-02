"""Revisioned undirected network, integer travel time, bounded Dijkstra."""
from dataclasses import dataclass
from heapq import heappush, heappop
from time import perf_counter_ns


@dataclass(frozen=True)
class Route:
    revision: int
    path: tuple
    cost: int
    visits: int


class Roads:
    # (pedestrian seconds, vehicle seconds). None denies the mode.
    TIMES = {"foot": (5,None), "dirt": (8,6), "paved": (6,2),
             "bridge": (10,4), "tunnel": (None,3)}

    def __init__(self):
        self.adj = {}
        self.revision = 0

    def edit(self, a, b, grade, queued=0):
        if grade is not None and grade not in self.TIMES or queued < 0 or a == b:
            raise ValueError("bad edge")
        if grade is not None:
            for u,v in ((a,b),(b,a)):
                if v not in self.adj.get(u,{}) and len(self.adj.get(u,{})) >= 8:
                    raise ValueError("intersection degree limit")
        for u,v in ((a,b),(b,a)):
            edges = self.adj.setdefault(u,{})
            if grade is None:
                edges.pop(v, None)
            else:
                edges[v] = grade, queued
        self.revision += 1

    def route(self, start, goal, mode, limit=4096):
        index = {"walk":0, "drive":1}[mode]
        if not 0 < limit <= 4096:
            raise ValueError("invalid budget")
        if start not in self.adj or goal not in self.adj:
            return None
        queue = [(0, start)]
        parent = {start:None}
        best = {start:0}
        visited = 0
        while queue and visited < limit:
            cost, u = heappop(queue)
            if cost != best[u]:
                continue
            visited += 1
            if u == goal:
                path = []
                while u is not None:
                    path.append(u)
                    u = parent[u]
                return Route(self.revision, tuple(reversed(path)), cost, visited)
            for v, (grade, blocked) in self.adj.get(u,{}).items():
                t = self.TIMES[grade][index]
                if t is None:
                    continue
                new = cost+t+blocked*(1+index)
                if v not in best or new < best[v]:
                    best[v] = new
                    parent[v] = u
                    heappush(queue,(new,v))
        return None

    def valid(self, route):
        return route is not None and route.revision == self.revision


def grid(n):
    graph = Roads()
    for i in range(n*n):
        if i % n:
            graph.edit(i-1, i, "paved")
        if i >= n:
            graph.edit(i-n, i, "dirt")
    return graph


if __name__ == "__main__":
    graph = Roads()
    for a,b,k in [(0,1,"bridge"),(1,3,"tunnel"),(0,2,"dirt"),
                  (2,3,"dirt"),(0,3,"foot")]:
        graph.edit(a,b,k)
    route = graph.route(0,3,"drive")
    assert route.cost == 7 and graph.route(0,3,"walk").cost == 5
    graph.edit(0,1,"bridge",4)
    assert not graph.valid(route) and graph.route(0,3,"drive").cost == 12
    graph.edit(0,1,"bridge")
    graph.edit(1,3,None)
    reroute = graph.route(0,3,"drive")
    assert reroute.cost-route.cost == 5 and reroute.path == (0,2,3)
    assert graph.route(0,3,"drive",1) is None
    dense = grid(40)
    t = perf_counter_ns()
    routes = [dense.route(i,1599-i,"drive",1600) for i in range(100)]
    elapsed = perf_counter_ns()-t
    assert all(dense.valid(r) and r.visits <= 1600 for r in routes)
    print(f"F04 PASS queries=100 nodes=1600 reroute_seconds=5 mean_us={elapsed/100000:.1f}")
