"""Balanced cohort construction with configurable player policies."""
from itertools import combinations
from ..independent_balance_audit import PROFILES
from ..independent_fidelity_rules import HEROES


def cohort(config, seed):
    cells = [(profile,duo) for profile in config["profiles"] for duo in combinations(HEROES,2)]
    jobs = []
    for index,(profile,duo) in enumerate(cells*config["repeats"]):
        job = (index,duo,profile,seed+index*7919,config["days"],None)
        jobs.append((job,config["profiles"][profile]))
    return jobs
