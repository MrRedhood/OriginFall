"""Run every future-only case from a clean checkout, without touching the player."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

cli = argparse.ArgumentParser()
cli.add_argument('--originai', required=True, type=Path, help='clean OriginAI checkout at the pin in F30')
args = cli.parse_args()
base = Path(__file__).resolve().parent
failures = []
for number in range(1,33):
    case = f'F{number:02}'
    cmd = [sys.executable, '-B', str(base/case/'run.py')]
    if number==30:
        cmd.append(str(args.originai.resolve()))
    print('===',case,flush=True)
    result = subprocess.run(cmd,cwd=base.parents[1],timeout=240,
                            env=dict(os.environ,PYTHONOPTIMIZE='',PYTHONHASHSEED='0'))
    if result.returncode:
        failures.append(case)
for flags in (["-B"], ["-O", "-B"]):
    if subprocess.run([sys.executable, *flags, str(base/"verify_fixes.py")], timeout=30).returncode:
        failures.append("regressions " + " ".join(flags))
    if subprocess.run([sys.executable, *flags, str(base/"F31"/"recovery.py")], timeout=30).returncode:
        failures.append("recovery " + " ".join(flags))
print('Harness failures', failures)
print('Android live sampling and exact Android x86 smoke require separate verification.')
sys.exit(bool(failures))
