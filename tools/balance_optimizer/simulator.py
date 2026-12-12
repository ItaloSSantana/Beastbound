"""Parallel adapter for the audited independent simulator."""
from concurrent.futures import ProcessPoolExecutor
from functools import partial
from .. import independent_balance_audit as engine
from .. import independent_fidelity_rules as rules
from .behavior import cohort
from .registry import build_registry


def _simulate(job, *, values, daily, exact, deadline, difficulties, stop):
    if rules.TUNING != values:
        rules.TUNING = values
        rules.enemies.cache_clear()
    task, behavior = job
    if stop.exists():
        raise TimeoutError("Experimento interrompido pelo operador")
    return engine.simulate(task,difficulties,daily,exact,behavior,deadline)


class Simulator:
    def __init__(self, workers):
        self.workers = workers
        self.pool = None
        self.original = {key:parameter.original for key,parameter in build_registry().items()}

    def __enter__(self):
        if self.workers > 1:
            self.pool = ProcessPoolExecutor(max_workers=self.workers)
        return self

    def __exit__(self, *exc):
        if self.pool:
            self.pool.shutdown(cancel_futures=True)
        rules.TUNING = {}
        rules.enemies.cache_clear()

    def evaluate(self, values, config, seed, deadline, stop, prune=None):
        jobs = cohort(config,seed)
        task = partial(_simulate,values=self.original | values,
                       daily={key:row["minutes"] for key,row in config["profiles"].items()},
                       exact=config["exact_daily"], deadline=deadline,difficulties=tuple(config["difficulties"]),stop=stop)
        rows = []
        chunk = max(10,self.workers*2) if prune else len(jobs)
        for offset in range(0,len(jobs),chunk):
            batch = jobs[offset:offset+chunk]
            rows.extend(self.pool.map(task,batch,chunksize=1) if self.pool else map(task,batch))
            if len(rows)<len(jobs) and prune and prune(rows):
                break
        return rows
