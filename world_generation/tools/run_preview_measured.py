#!/usr/bin/env python3
"""Capture actual Linux process wall/CPU/peak RSS around one command, preserving failure."""
import argparse
import json
import os
from pathlib import Path
import platform
import signal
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
        proc=subprocess.Popen(cmd,stdout=out,stderr=subprocess.STDOUT,start_new_session=True)
        # wait4 reports the exact child's usage, not cumulative RUSAGE_CHILDREN
        # inherited by a shell that execs the final command in a sequence.
        deadline=start+a.timeout
        while True:
            waited,status,r=os.wait4(proc.pid,os.WNOHANG)
            if waited==proc.pid:
                proc.returncode=os.waitstatus_to_exitcode(status)
                code=proc.returncode
                break
            if time.monotonic()>=deadline:
                timed_out=True
                try: os.killpg(proc.pid,signal.SIGKILL)
                except ProcessLookupError: pass
                _,status,r=os.wait4(proc.pid,0)
                proc.returncode=os.waitstatus_to_exitcode(status);code=124
                break
            time.sleep(0.05)
    report={"schema":1,"command":[str(c) for c in cmd],"exit_code":code,"timed_out":timed_out,"wall_seconds":time.monotonic()-start,"cpu_user_seconds":r.ru_utime,"cpu_system_seconds":r.ru_stime,"peak_child_rss_kib":r.ru_maxrss,"platform":platform.platform(),"machine":platform.machine(),"cpu_count":os.cpu_count(),"measurement_scope":"Linux wait4 exact child process (including its reaped descendants); headless measurements are NOT a physical phone FPS result"}
    a.report.write_text(json.dumps(report,indent=2))
    print(json.dumps(report))
    sys.exit(code)
if __name__=="__main__":main()
