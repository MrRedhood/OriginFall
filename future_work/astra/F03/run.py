"""Rank open jobs, allocate once per day and release prior crews atomically."""
from dataclasses import dataclass


@dataclass
class Worker:
    uid: int
    x: int
    tier: int
    hours: int = 0
    available: bool = True


@dataclass
class Job:
    uid: int
    priority: int
    x: int
    skill: int
    remaining: int
    slots: int = 1


class Roster:
    def __init__(self, workers, jobs):
        self.workers = {w.uid:w for w in workers}
        self.jobs = {j.uid:j for j in jobs}
        if len(self.workers) != len(workers) or len(self.jobs) != len(jobs):
            raise ValueError("duplicate identity")
        self.shifts = {}
        self.day = 0

    def tick(self, day):
        if day != self.day+1:
            raise ValueError("nonsequential day")
        free = {i:w for i,w in self.workers.items() if w.available}
        for job in sorted(self.jobs.values(), key=lambda j:(-j.priority, j.uid)):
            for _ in range(job.slots):
                eligible = [w for w in free.values() if w.tier >= job.skill]
                if not eligible or not job.remaining:
                    break
                w = min(eligible, key=lambda w:(abs(w.x-job.x), w.uid))
                del free[w.uid]
                hours = min(job.remaining, 4 if w.tier == 0 else 8)
                self.shifts[day,w.uid] = job.uid, hours
                job.remaining -= hours
                w.hours += hours
                if w.tier < 2 and w.hours >= 8*(w.tier+1):
                    w.tier += 1
        self.day = day


def build(n):
    r = Roster([Worker(i,i,1) for i in range(n)], [Job(1,5,0,1,96,3)])
    while r.jobs[1].remaining and r.day < 20:
        r.tick(r.day+1)
    assert sum(hours for _,hours in r.shifts.values()) == 96
    return r.day


if __name__ == "__main__":
    r = Roster([Worker(1,0,0), Worker(2,2,1), Worker(3,9,2)],
               [Job(11,1,0,0,32), Job(12,9,0,1,32), Job(13,4,0,2,32)])
    r.tick(1)
    assert r.shifts == {(1,2):(12,8), (1,3):(13,8), (1,1):(11,4)}
    r.workers[2].available = False
    r.tick(2)
    assert (2,2) not in r.shifts and r.shifts[2,3][0] == 12
    assert r.workers[1].tier == 1 and r.jobs[13].remaining == 24
    r.tick(3)
    assert r.shifts[3,1][0] == 12 and r.shifts[3,3][0] == 13
    try:
        r.tick(3)
        raise AssertionError("duplicate work")
    except ValueError:
        pass
    assert (build(1), build(3)) == (12,4)
    print("F03 PASS labor=96 solo_days=12 crew_days=4 replacement=3 apprentice_tier=1")
