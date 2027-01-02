"""Independent distribution networks, integer thermal work and shared input account."""
from collections import deque
from dataclasses import dataclass


@dataclass(frozen=True)
class Home:
    family: str
    node: int
    insulation: int  # degrees of correction per unit


def coverage(edges, max_hops):
    links = {}
    for a, b in edges:
        links.setdefault(a, []).append(b)
        links.setdefault(b, []).append(a)
    hops = {0: 0}
    queue = deque([0])
    while queue:
        node = queue.popleft()
        if hops[node] >= max_hops:
            continue
        for target in links.get(node, []):
            if target not in hops:
                hops[target] = hops[node] + 1
                queue.append(target)
    return hops


def supply(homes, outside, heat, cool, stock, preference):
    if (not {'electricity','logs'} <= stock.keys() or
            any(type(stock[k]) is not int for k in ('electricity','logs')) or
            sorted(preference) != ['electricity', 'logs'] or
            len({h.family for h in homes}) != len(homes) or
            any(h.insulation < 1 for h in homes) or min(stock.values()) < 0):
        raise ValueError('Invalid household account')
    network = heat if outside < 18 else cool
    sources = preference if outside < 18 else ['electricity']
    budget = 60
    ledger = {}
    target = min(26, max(18, outside))
    for h in sorted(homes, key=lambda h: (network.get(h.node, 999), h.family)):
        paid = {}
        need = (abs(target - outside) + h.insulation - 1) // h.insulation
        if h.node in network:
            for fuel in sources:
                units = min(stock[fuel], need, budget)
                stock[fuel] -= units
                budget -= units
                need -= units
                paid[fuel] = units
        delta = min(abs(target - outside), sum(paid.values()) * h.insulation)
        indoor = outside + (delta if outside < 18 else -delta)
        ledger[h.family] = (indoor, 18 <= indoor <= 26, paid)
    return ledger


if __name__ == '__main__':
    heat = coverage([(0, 1), (1, 2), (2, 3)], 2)
    cool = coverage([(0, 2), (2, 3)], 2)
    assert set(heat) == {0, 1, 2} and set(cool) == {0, 2, 3}
    homes = [Home('A', 1, 1), Home('B', 2, 2), Home('C', 3, 1)]
    stock = {'logs': 50, 'electricity': 12}
    winter = supply(homes, -22, heat, cool, stock, ['logs', 'electricity'])
    assert winter['A'] == (18, True, {'logs': 40, 'electricity': 0})
    assert winter['B'] == (18, True, {'logs': 10, 'electricity': 10})
    assert winter['C'] == (-22, False, {}) and sum(stock.values()) == 2
    stock = {'logs': 100, 'electricity': 15}
    summer = supply(homes, 50, heat, cool, stock, ['electricity', 'logs'])
    assert summer['A'][0] == 50 and summer['B'][1] and summer['C'][0] == 47
    assert stock == {'logs': 100, 'electricity': 0}
    before = stock.copy()
    assert all(row[1] for row in supply(homes, 21, heat, cool, stock, list(stock)).values())
    assert stock == before
    first = supply(homes, 10, heat, cool, {'logs': 100, 'electricity': 10}, ['electricity', 'logs'])
    assert first['A'][2]['electricity'] == 8
    print('AS-F13 PASS cold=-22 hot=50 comfortable_winter=2 comfortable_summer=1 neutral_cost=0')
