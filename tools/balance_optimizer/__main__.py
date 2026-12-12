"""Run via python -B -m tools.balance_optimizer from the project root."""
import argparse
from dataclasses import asdict
import json
from pathlib import Path
import sys

from . import exporter, optimizer, reporter
from .registry import build_registry
from .validator import defaults


def load(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def run(config, directory, progress=print):
    state = optimizer.optimize(config,directory,progress)
    reporter.report(state,Path(directory))
    return state


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action",required=True)
    actions.add_parser("defaults")
    actions.add_parser("registry")
    actions.add_parser("dashboard")
    search = actions.add_parser("run")
    search.add_argument("config",type=Path)
    search.add_argument("directory",type=Path)
    export = actions.add_parser("export")
    export.add_argument("directory",type=Path)
    export.add_argument("patch",type=Path)
    apply = actions.add_parser("apply")
    apply.add_argument("directory",type=Path)
    apply.add_argument("patch",type=Path)
    apply.add_argument("--approve",required=True)
    args = parser.parse_args()
    if args.action == "defaults":
        print(json.dumps(defaults(),indent=2))
    elif args.action == "registry":
        print(json.dumps([asdict(p) for p in build_registry().values()],ensure_ascii=False,indent=2))
    elif args.action == "dashboard":
        from .dashboard import launch
        launch()
    elif args.action == "run":
        state = run(load(args.config),args.directory,lambda message:print(message,flush=True))
        print(f"{state['status']}: {state['used']} simulações completas",flush=True)
        return 2 if state["status"]=="interrupted" else 0
    else:
        state = load(args.directory/"checkpoint.json")
        if args.action == "export":
            digest,files = exporter.prepare(state,args.patch)
            print(f"SHA-256 {digest}\n"+"\n".join(files))
        else:
            print("\n".join(exporter.apply(state,args.patch,args.approve)))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (KeyError,TypeError,ValueError,OSError,RuntimeError) as error:
        print(f"Balance Optimizer: {error}",file=sys.stderr)
        sys.exit(1)
