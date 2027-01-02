"""Replayable integer education credits in game time. July start, twelve 180-second civil months."""
import json

YEARS = {'fallback': 250, 'starter': 35, 'elementary': 30, 'high': 25, 'university': 15}
# Key -> cost and all required branch predecessors.
TREE = {'writing': (1, ()), 'counting': (1, ()), 'accounts': (2, ('writing', 'counting')),
        'archive': (2, ('accounts',)), 'geometry': (2, ('counting',))}
YEAR_DAYS = 365
MONTH_MS = 180_000
YEAR_MS = MONTH_MS * 12
MONTHS = (31,31,30,31,30,31,31,28,31,30,31,30)
# Round each boundary up once. Never accumulate per-day rounding error.
START = [m * MONTH_MS + (d * MONTH_MS + n - 1) // n
         for m,n in enumerate(MONTHS) for d in range(n)] + [YEAR_MS]


def duration(day):
    i = day % YEAR_DAYS
    return START[i+1] - START[i]


class Research:
    def __init__(self):
        self.progress = dict.fromkeys(YEARS, 0)
        self.earned = 0
        self.spent = 0
        self.decisions = []
        self.clock = 0
        self.day = 0

    def advance(self, wall_ms, speed, schools, institutes=(), population=1):
        active = set(schools)
        if (not active <= set(YEARS) - {'fallback'} or type(wall_ms) is not int
                or wall_ms < 0 or type(speed) is not int or speed not in (0, 1, 2, 3, 5)
                or type(population) is not int or population < 0):
            raise ValueError('Invalid interval')
        institutes = tuple(institutes)
        if any(type(b) is not int for b in institutes):
            raise ValueError("Invalid boost")
        years, self.clock = divmod(self.clock + wall_ms * speed, YEAR_MS)
        days = years * YEAR_DAYS
        while self.clock >= duration(self.day + days):
            self.clock -= duration(self.day + days)
            days += 1
        self.day += days
        if population < 1:
            return
        bonus = min(20, max((max(3, b) for b in institutes if b > 0), default=0))
        for tier in sorted(active or {'fallback'}):
            work = days * (100 + (bonus if active else 0))
            points, self.progress[tier] = divmod(self.progress[tier] + work, YEARS[tier] * YEAR_DAYS * 100)
            self.earned += points

    def buy(self, key):
        if key not in TREE or key in self.decisions:
            return False
        cost, prior = TREE[key]
        if not set(prior) <= set(self.decisions) or self.spent + cost > self.earned:
            return False
        self.spent += cost
        self.decisions.append(key)
        return True

    def snapshot(self):
        return json.dumps(dict(vars(self), version=3), sort_keys=True)

    @classmethod
    def restore(cls, raw):
        row = json.loads(raw)
        if not isinstance(row, dict) or type(row.get("version")) is not int:
            raise ValueError("Invalid snapshot")
        version = row.pop('version')
        if version == 1:
            # Prototype v1 stored whole unboosted days and no sub-day clock.
            if ("clock" in row or "progress" in row or not isinstance(row.get("days"),dict)
                    or any(type(n) is not int for n in row["days"].values())):
                raise ValueError("Invalid historical clock")
            row['progress'] = {k: v * 100 for k, v in row.pop('days').items()}
            row['clock'] = 0
        elif version not in (2, 3):
            raise ValueError('Unknown version')
        model = cls()
        if (set(row) != set(vars(model)) or not isinstance(row['progress'],dict)
                or set(row['progress']) != set(YEARS) or not isinstance(row['decisions'],list)
                or not all(isinstance(k,str) for k in row['decisions'])):
            raise ValueError('Unexpected fields')
        for k in ('day', 'clock', 'earned', 'spent'):
            if type(row[k]) is not int or row[k] < 0:
                raise ValueError('Invalid units')
        if version == 2:
            if row['clock'] >= 6000:
                raise ValueError('Invalid legacy clock')
            row['clock'] = row['clock'] * duration(row['day']) // 6000
        if row['clock'] >= duration(row['day']) or any(type(v) is not int or not 0 <= v < YEARS[k] * 36500
                                          for k, v in row['progress'].items()):
            raise ValueError('Invalid progress')
        # A clock upper bound rejects invented credit beyond full utilization.
        # Fallback and staffed days are mutually exclusive. The highest
        # possible total uses the minimum required fallback days.
        base, remainder = divmod(row["progress"]["fallback"], 100)
        if remainder or base > row["day"]:
            raise ValueError("Invalid fallback work")
        rate = 100 if version == 1 else 120
        school_days = row["day"] - base
        tiers = [k for k in YEARS if k != "fallback"]
        if any(row["progress"][k] > school_days * rate for k in tiers):
            raise ValueError("Progress exceeds elapsed time")
        # Each additional 250-year fallback period displaces more than
        # one university award alone, so cannot increase this bound.
        limit = sum((school_days * rate - row["progress"][k]) //
                    (YEARS[k]*YEAR_DAYS*100) for k in tiers)
        if row['earned'] > limit:
            raise ValueError('Impossible credit history')
        model.earned = row['earned']
        for key in row['decisions']:
            if not model.buy(key):
                raise ValueError('Invalid serial prerequisite')
        if row['spent'] != model.spent:
            raise ValueError('Unbalanced purchases')
        model.clock, model.day, model.progress = row['clock'], row['day'], row['progress']
        return model


if __name__ == '__main__':
    year = YEAR_MS
    for tier, years in YEARS.items():
        model = Research()
        active = [] if tier == 'fallback' else [tier] * 10
        model.advance(year * years - 1, 1, active)
        assert not model.earned
        model.advance(1, 1, active)
        assert model.earned == 1
    snapshots = set()
    for speed in [1, 2, 3, 5]:
        m = Research()
        active = ['starter', 'university', 'university']
        ticks = 105 * year // speed
        m.advance(1, speed, active, [3, 10, 20, 45])
        m = Research.restore(m.snapshot())
        m.advance(ticks - 1, speed, active, [3, 10, 20, 45])
        assert m.earned == 11
        assert m.buy('writing') and not m.buy('accounts') and m.buy('counting')
        assert m.buy('accounts') and m.buy('archive') and not m.buy('archive')
        snapshots.add(m.snapshot())
    assert len(snapshots) == 1
    c = Research()
    c.advance(6000, 1, ['starter'], [1])
    assert c.progress['starter'] == 103
    c.advance(year * 250, 1, [], [20])
    assert c.earned == 1
    legacy = dict(version=1, day=35 * YEAR_DAYS + 1, days=dict.fromkeys(YEARS, 0),
                  earned=1, spent=1, decisions=['writing'])
    legacy['days']['starter'] = 1
    migrated = Research.restore(json.dumps(legacy))
    assert migrated.progress['starter'] == 100 and migrated.spent == 1
    for decisions in (['archive'], ['writing', 'writing'], []):
        try:
            Research.restore(json.dumps(dict(legacy, decisions=decisions)))
        except ValueError:
            pass
        else:
            raise AssertionError('Invalid ancestor accepted')
    print('AS-F19 PASS speed_profiles=4 years=105 earned=11 spent=6 v1_migrations=1 rejected=3')
