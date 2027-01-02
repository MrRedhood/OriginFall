"""Read-only host sampler. Use --serial and --package together for live adb."""
import argparse
import json
import re
import subprocess
import time


def number(text, pattern):
    m = re.search(pattern, text, re.M)
    return int(m[1]) if m else None


def parse(fields, label='fixture'):
    sdk = int(fields['sdk'])
    if sdk < 24:
        raise ValueError('API 24 minimum')
    gles = int(fields['gles'] or '0', 0)
    thermal = number(fields['thermal'],r'(?i)^\s*Thermal Status:\s*(\d+)')
    pss = number(fields['memory'], r'^\s*TOTAL(?: PSS:)?\s+([0-9]+)\b')
    available = number(fields['system'],r'^MemAvailable:\s*(\d+)')
    total = number(fields['system'],r'^MemTotal:\s*(\d+)')
    qemu = fields['qemu']
    return dict(source=label,device='emulator' if qemu=='1' else 'unverified hardware',
                api=sdk,abi=fields['abi'].split(','),gles3=gles>=0x30000 if gles else None,
                pss_kib=pss,thermal=thermal if thermal in range(7) else None,
                available_pct=round(100*available/total,2) if total and available is not None else None,
                pid=fields['pid'].split()[0] if fields['pid'] else None)


class Monitor:
    def __init__(self):
        self.pressure = False
        self.good = 0
        self.pid = None

    def sample(self, row):
        flags = []
        pct = row['available_pct']
        if row['pid'] and self.pid and row['pid'] != self.pid:
            flags.append('process-changed')
        if row['pid']:
            self.pid = row['pid']
        if pct is not None and pct < 10 and not self.pressure:
            flags.append('pressure')
            self.pressure = True
        healthy = pct is not None and pct >= 16 and row['pid'] and row['pss_kib'] is not None
        self.good = self.good + 1 if healthy else 0
        if self.pressure and self.good >= 2:
            flags.append('memory-recovered')
            self.pressure = False
        return flags


def live(serial, package):
    if not re.fullmatch(r'[a-zA-Z][\w]*(?:\.[a-zA-Z][\w]*)+',package):
        raise ValueError('package name')
    def read(*args):
        response = subprocess.run(['adb','-s',serial,'shell',*args],text=True,
                                  capture_output=True,timeout=12)
        return response.stdout.strip() if response.returncode == 0 else ''
    data = {k: read('getprop',p) for k,p in dict(sdk='ro.build.version.sdk',
            abi='ro.product.cpu.abilist',gles='ro.opengles.version',qemu='ro.kernel.qemu').items()}
    data.update(system=read('cat','/proc/meminfo'),memory=read('dumpsys','meminfo',package),
                pid=read('pidof',package),thermal=read('dumpsys','thermalservice'))
    return parse(data,'adb')


def test():
    data = dict(sdk='24',abi='x86,armeabi-v7a',gles='196608',qemu='1',
                memory='  TOTAL  33411  123',pid='813',thermal='permission denied')
    trace = Monitor()
    output = []
    for pct, pid in [(20,'813'),(9,'813'),(20,''),(18,'817'),(17,'817')]:
        data.update(system=f'MemTotal: 1000 kB\nMemAvailable: {pct*10} kB',pid=pid)
        row = parse(data)
        assert row['pss_kib']==33411 and row['gles3'] and row['device']=='emulator'
        assert row['thermal'] is None and row['source']=='fixture'
        output.append(trace.sample(row))
    assert output==[[],['pressure'],[],['process-changed'],['memory-recovered']]
    data.update(sdk='33',qemu='0',memory=' TOTAL PSS: 41000',thermal='Thermal Status: 4',gles='')
    row = parse(data)
    assert row['device']=='unverified hardware' and row['thermal']==4 and row['gles3'] is None
    assert row['pss_kib']==41000
    data.update(memory='',system='',sdk='24')
    assert parse(data)['available_pct'] is None and parse(data)['pss_kib'] is None
    data['sdk']='23'
    try:
        parse(data)
        raise AssertionError
    except ValueError:
        pass
    print('PASS fixtures API=24,33 rejected=23 pressure=1 restart=1 recovery=1 failures=0 live=unrun')


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--serial')
    cli.add_argument('--package')
    cli.add_argument('--samples',type=int,default=12)
    args = cli.parse_args()
    if args.serial and args.package and 1 <= args.samples <= 600:
        monitor = Monitor()
        for i in range(args.samples):
            sample = live(args.serial,args.package)
            print(json.dumps(dict(sample,time=time.time(),flags=monitor.sample(sample))),flush=True)
            if i+1 < args.samples:
                time.sleep(2)
    elif args.serial or args.package:
        cli.error('Supply both --serial and --package, 1 to 600 samples')
    else:
        test()
