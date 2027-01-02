"""Fictional settlement sickness meter. All weights are game tuning."""
import hashlib


def risk(crowd, clean, capacity):
    return min(90, 4 + max(0, crowd - 4) * 3 + (0 if clean else 25)
               + max(0, crowd - capacity) * 2)


def simulate(seed, groups, sick, clean, slots, days):
    residents = sorted(x for group in groups for x in group)
    assert slots >= 0 and len(residents) == len(set(residents))
    assert set(sick) <= set(residents)
    active = {person: 0 for person in sick}
    events = [(0, 'initial', x) for x in sorted(active)]
    immune = set()
    for day in range(1, days + 1):
        new = {}
        for group in sorted(sorted(g) for g in groups):
            contacts = [x for x in group if x in active]
            if not contacts:
                continue
            rate = risk(len(group), clean, slots)
            for x in group:
                if x in active or x in immune:
                    continue
                source = contacts[0]
                key = f'{seed}/{day}/{source}/{x}'.encode()
                roll = int.from_bytes(hashlib.sha256(key).digest()[:4], 'big') % 100
                if roll < rate:
                    new[x] = day
                    events.append((day, 'contact', x, source, rate, roll))
        # Only cases present at day opening can receive a clinic turn.
        for i, x in enumerate(sorted(active, key=lambda p: (active[p], p))):
            if i < slots or day - active[x] >= 6:
                reason = 'clinic' if i < slots else 'rest'
                events.append((day, reason, x, active.pop(x)))
                immune.add(x)
        active.update(new)
    return active, events


if __name__ == '__main__':
    assert risk(12, False, 1) > risk(12, True, 1) > risk(4, True, 1)
    assert risk(12, True, 1) > risk(12, True, 12)
    village = [list(range(20)), list(range(20, 40))]
    active, log = simulate(233, village, [0], False, 2, 20)
    assert (active, log) == simulate(233, [x[::-1] for x in village[::-1]], [0], False, 2, 20)
    assert not active and all(e[2] < 20 for e in log)
    onset = {0: 0}
    for e in log[1:]:
        day, kind, x = e[:3]
        if kind == 'contact':
            assert e[3] in onset and onset[e[3]] < day and e[5] < e[4]
            onset[x] = day
        else:
            assert onset[x] == e[3] and day > e[3]
    assert all(sum(e[:2] == (d, 'clinic') for e in log) <= 2 for d in range(1, 21))
    assert len(onset) > 1 and sum(e[1] in ('clinic','rest') for e in log) == len(onset)
    assert simulate(9, village, [], False, 0, 5) == ({}, [])
    print(f'AS-F15 PASS residents=40 cases={len(onset)} recovered={len(onset)} cross_group=0 replay=equal')
