#!/usr/bin/env python3
"""Capture actual Linux process wall/CPU/peak RSS around one command, preserving failure."""
import argparse
import json
import os
from pathlib import Path
import platform
import resource
import subprocess
import sys
import time

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--log", required=True, type=Path)
    p.add_argument("--report", required=True, type=Path)
    p.add_argument("--timeout", default=600, type=int)
    p.add_argument("command", nargs=argparse.REMAINDER)
    a=p.parse_args()
    cmd=a.command[1:] if a.command and a.command[0]=="--" else a.command
    if not cmd:p.error("command required after --")
    a.log.parent.mkdir(parents=True,exist_ok=True)
    a.report.parent.mkdir(parents=True,exist_ok=True)
    start=time.monotonic()
    timed_out=False
    with a.log.open("wb") as out:
        try:
            result=subprocess.run(cmd,stdout=out,stderr=subprocess.STDOUT,timeout=a.timeout,check=False)
            code=result.returncode
        except subprocess.TimeoutExpired:
            timed_out=True;code=124
    r=resource.getrusage(resource.RUSAGE_CHILDREN)
    report={"schema":1,"command":[str(c) for c in cmd],"exit_code":code,"timed_out":timed_out,"wall_seconds":time.monotonic()-start,"cpu_user_seconds":r.ru_utime,"cpu_system_seconds":r.ru_stime,"peak_child_rss_kib":r.ru_maxrss,"platform":platform.platform(),"machine":platform.machine(),"cpu_count":os.cpu_count(),"measurement_scope":"Linux child process; headless measurements are NOT a physical phone FPS result"}
    a.report.write_text(json.dumps(report,indent=2))
    print(json.dumps(report))
    sys.exit(code)
if __name__=="__main__":main()
