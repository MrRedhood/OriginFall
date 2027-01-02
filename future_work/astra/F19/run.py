"""Replayable integer education credits in game time. One day per six real seconds at 1x."""
import json

YEARS = {'fallback': 250, 'starter': 35, 'elementary': 30, 'high': 25, 'university': 15}
# Key -> cost and all required branch predecessors.
TREE = {'writing': (1, ()), 'counting': (1, ()), 'accounts': (2, ('writing', 'counting')),
        'archive': (2, ('accounts',)), 'geometry': (2, ('counting',))}
YEAR_DAYS = 365
MS_DAY = 6000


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
                or wall_ms < 0 or speed not in (0, 1, 2, 3, 5, 8, 30, 120)):
            raise ValueError('Invalid interval')
        days, self.clock = divmod(self.clock + wall_ms * speed, MS_DAY)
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
        return json.dumps(dict(vars(self), version=2), sort_keys=True)

    @classmethod
    def restore(cls, raw):
        row = json.loads(raw)
        version = row.pop('version')
        if version == 1:
            # Prototype v1 stored whole unboosted days and no sub-day clock.
            row['progress'] = {k: v * 100 for k, v in row.pop('days').items()}
            row['clock'] = 0
        elif version != 2:
            raise ValueError('Unknown version')
        model = cls()
        if set(row) != set(vars(model)) or set(row['progress']) != set(YEARS):
            raise ValueError('Unexpected fields')
        for k in ('day', 'clock', 'earned', 'spent'):
            if type(row[k]) is not int or row[k] < 0:
                raise ValueError('Invalid units')
        if row['clock'] >= MS_DAY or any(type(v) is not int or not 0 <= v < YEARS[k] * 36500
                                          for k, v in row['progress'].items()):
            raise ValueError('Invalid progress')
        # A clock upper bound rejects invented credit beyond full utilization.
        limit = sum(row['day'] * (100 if k == 'fallback' or version == 1 else 120)
                    // (YEARS[k] * YEAR_DAYS * 100) for k in YEARS)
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
    year = YEAR_DAYS * MS_DAY
    for tier, years in YEARS.items():
        model = Research()
        active = [] if tier == 'fallback' else [tier] * 10
        model.advance(year * years - 1, 1, active)
        assert not model.earned
        model.advance(1, 1, active)
        assert model.earned == 1
    snapshots = set()
    for speed in [1, 2, 3, 5, 8, 30, 120]:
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
    print('AS-F19 PASS speed_profiles=7 years=105 earned=11 spent=6 v1_migrations=1 rejected=3')
