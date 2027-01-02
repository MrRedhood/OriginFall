"""BLD-000159 vertical slice, powered plywood press, one active batch."""
from collections import Counter
from copy import deepcopy

STAGES = (
    (229, Counter(concrete_mix=82)),
    (458, Counter(fired_brick=103, structural_steel_beam=56)),
    (229, Counter(glass_pane=13, steel_rebar=22)),
)
UPKEEP = Counter(fired_brick=11, structural_steel_beam=6)
MOTOR = Counter(electric_motor=1)
BILL = Counter(oak_plank=6, pine_plank=6)
PRODUCT = Counter(plywood=10)
WORKERS = {'Ira': 'operator', 'Noor': 'operator', 'Ravi': 'builder', 'Ada': 'mechanic'}


class Press:
    def __init__(self):
        self.store = sum((bill for _, bill in STAGES), Counter()) + MOTOR + UPKEEP
        self.store.update(oak_plank=24, pine_plank=24, electricity=50)
        self.stage = self.hours = self.wear = self.power_used = self.clock = 0
        self.motor = False
        self.job = None
        self.buffer = Counter()
        self.dispatch = 0
        self.paid = {}
        self.construction = {}
        self.maintenance = {}
        self.offcuts = 0

    def build(self, worker):
        if self.stage == len(STAGES) or WORKERS.get(worker) != 'builder':
            return False
        required, bill = STAGES[self.stage]
        if not self.hours:
            if not self.store >= bill:
                return False
            self.store -= bill
        self.hours += 1
        self.clock += 1
        if self.hours == required:
            self.construction[self.stage] = worker, self.clock, dict(bill)
            self.stage += 1
            self.hours = 0
        return True

    def service(self, worker):
        if self.stage != len(STAGES) or WORKERS.get(worker) != 'mechanic' or self.job:
            return False
        if self.motor and self.wear != 2:
            return False
        bill = UPKEEP if self.motor else MOTOR
        if not self.store >= bill:
            return False
        self.store -= bill
        self.clock += 8
        self.maintenance[self.clock] = worker, self.clock, dict(bill)
        self.motor, self.wear = True, 0
        return True

    def start(self, key, recipe, era, tech):
        if (recipe != 'plywood_panel' or era != 'Industrial' or tech != 'wood.panels'
                or type(key) is not str or not key.strip() or key in self.paid or self.job or self.wear >= 2
                or not self.motor or self.buffer or not self.store >= BILL):
            return False
        self.store -= BILL
        self.job = dict(key=key, hours=0, labor=0, shifts=[])
        return True

    def hour(self, crew):
        if (not self.job or not isinstance(crew, (list, tuple)) or not 1 <= len(crew) <= 2
                or not all(type(w) is str for w in crew) or len(set(crew)) != len(crew)
                or any(WORKERS.get(w) != 'operator' for w in crew)
                or self.store['electricity'] < 2):
            return False
        self.store['electricity'] -= 2
        self.power_used += 2
        self.clock += 1
        j = self.job
        j['hours'] += 1
        j['labor'] += len(crew)
        j['shifts'].append((self.clock, tuple(crew)))
        if j['hours'] >= 5 and j['labor'] >= 8:
            self.buffer.update(PRODUCT)
            self.offcuts += sum(BILL.values()) - sum(PRODUCT.values())
            self.paid[j['key']] = j
            self.wear += 1
            self.job = None
        return True

    def ship(self):
        if self.buffer != PRODUCT:
            return False
        self.dispatch += self.buffer.pop('plywood')
        return True


def run():
    f = Press()
    args = ('plywood_panel', 'Industrial', 'wood.panels')
    assert not f.service('Ada') and not f.start('a', *args)
    for _ in range(916):
        assert f.build('Ravi')
    assert f.stage == 3 and not f.build('Ravi')
    assert not f.service('Ravi') and f.service('Ada')
    assert not f.start('x', 'steel_beam', *args[1:]) and not f.start('x', *args[:2], '')
    assert f.start('a', *args)
    outage = deepcopy(f)
    outage.store['electricity'] = 1
    assert not outage.hour(['Ira']) and outage.job['hours'] == 0
    assert not f.hour(['Noor', 'Noor']) and not f.hour(['Ada'])
    for key, workers, duration in [('a', ['Ira'], 8), ('b', ['Noor', 'Ira'], 5), ('c', ['Noor'], 8)]:
        if key == 'c':
            assert not f.start(key, *args) and f.service('Ada')
        if key != 'a':
            assert f.start(key, *args)
        for _ in range(duration):
            assert not f.buffer
            assert f.hour(workers)
        assert f.paid[key]['hours'] == duration
        assert not f.start('next', *args) and f.ship() and not f.ship()
        assert not f.start(key, *args)
    assert f.dispatch == 30 and f.store['electricity'] + f.power_used == 50
    assert f.store['pine_plank'] == f.store['oak_plank'] == 6
    assert f.offcuts == 6 and f.dispatch + f.offcuts == sum(BILL.values()) * 3
    print("AS-F24 PASS build_hours=916 batches=3 plywood=30 loss=6 energy=42 buffer_cap=10 failures=0")


if __name__ == '__main__':
    run()
