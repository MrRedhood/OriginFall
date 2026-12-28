#!/usr/bin/env python3
"""Actual API24 x86_64 integrated APK; passive Godot markers + real ADB touch."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import time

from smoke_android_preview import APP, adb, shell, getprop, pid, logs_for_pid, find_marker, tap, screenshot

def wait(process,marker,seconds=90,predicate=lambda data:True):
    return find_marker(process,marker,time.monotonic()+seconds,predicate)

def valid_founders(state,day):
    return (state.get('scene')=='native_canonical_preview' and state.get('canonical_extension') is True
            and state.get('workforce_extension') is True and state.get('population')==5 and state.get('day')==day
            and state.get('pending_days')==0 and state.get('ids')==['1','2','3','4','5']
            and state.get('names')==['Ananya','Ishita','Kavya','Mira','Om']
            and type(state.get('terrain_expected')) is int and 1<=state['terrain_expected']<=9
            and state.get('terrain_chunks')==state['terrain_expected'] and state.get('terrain_pending')==0
            and state.get('terrain_matches_plan') is True and state.get('visual_nodes',0)>0
            and state.get('renderer')=='gl_compatibility' and state.get('os')=='Android'
            and re.fullmatch(r'[a-fA-F0-9]{64}',state.get('hash','')) is not None)

def install_checked_apk(apk,out):
    """API24 predates modern install streaming. Separate transfer and PM work.
    Record both durations and guest capacity; fail explicitly at either stage.
    Only called after dedicated-emulator/API/ABI verification in main().
    """
    remote='/data/local/tmp/originfall-integrated-ci.apk'
    stats={'host_bytes':apk.stat().st_size,'method':'adb_push_then_pm_install'}
    receipt=out/'install.json'
    (out/'guest-data-disk.txt').write_text(shell('df','/data',timeout=30,check=False))
    start=time.monotonic()
    try:
        # Large API24 APKs can spend several minutes in transfer or extraction.
        # No streaming ambiguity, no hidden retries, and no success on timeout.
        adb('push',apk,remote,timeout=600)
        stats['transfer_s']=round(time.monotonic()-start,3)
        remote_bytes=shell('wc','-c',remote,timeout=30).split()[0]
        if not remote_bytes.isdigit() or int(remote_bytes)!=stats['host_bytes']:
            raise RuntimeError('APK guest transfer size mismatch')
        stats['guest_bytes']=int(remote_bytes)
        stage=time.monotonic()
        output=shell('pm','install','-r',remote,timeout=720)
        stats['package_manager_s']=round(time.monotonic()-stage,3)
        stats['package_manager_result']=output[-400:]
        if 'Success' not in output.splitlines():
            raise RuntimeError('Native APK install did not report Success: '+output[-300:])
        if not shell('pm','path',APP,timeout=30).startswith('package:'):
            raise RuntimeError('Native package not installed after package manager response')
        stats['ok']=True
    except Exception as exc:
        stats.update(ok=False,error=str(exc))
        raise
    finally:
        receipt.write_text(json.dumps(stats,indent=2))
        try:shell('rm','-f',remote,timeout=30,check=False)
        except Exception as exc:(out/'install-cleanup-error.txt').write_text(str(exc))

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--apk',type=Path,required=True);p.add_argument('--static-report',type=Path,required=True);p.add_argument('--output',type=Path,required=True)
    args=p.parse_args();out=args.output;out.mkdir(parents=True,exist_ok=True)
    report=json.loads(args.static_report.read_text())
    if report.get('native_abi')!='x86_64' or set(report.get('integrated_native_libraries',{}))!={'libcanonical.so','libworkforce.so','liboriginai.so'}:
        raise RuntimeError('No verified x86_64 integrated APK report')
    with args.apk.open('rb') as f:
        if hashlib.file_digest(f,'sha256').hexdigest()!=report.get('sha256'):
            raise RuntimeError('APK differs from checked artifact')
    api=int(getprop('ro.build.version.sdk'));primary=getprop('ro.product.cpu.abi')
    if api!=24 or primary!='x86_64' or getprop('ro.kernel.qemu') not in ('1','true'):
        raise RuntimeError('Dedicated native x86_64 API24 emulator required; never a physical phone')
    context={'schema':1,'api':api,'apk_abi':'x86_64','device_primary_abi':primary,'emulator':True,'translated_execution':False,'physical_android':False,'apk_sha256':report['sha256'],'originai_ref':report['originai_ref']}
    process=''
    started=time.monotonic()
    try:
        if shell('pm','list','packages',APP).strip():
            if 'Success' not in adb('uninstall',APP,check=False):raise RuntimeError('Could not remove CI-only package')
        install_checked_apk(args.apk,out)
        adb('logcat','-c')
        shell('am','start','-W','-n',APP+'/'+report['launcher_activity'],timeout=120)
        deadline=time.monotonic()+60
        while not process and time.monotonic()<deadline:
            process=pid()
            if not process:time.sleep(.5)
        if not process:raise RuntimeError('Native APK never started')
        home=wait(process,'ORIGINFALL_NATIVE_HOME ')
        if home.get('canonical_extension') is not True or home.get('workforce_extension') is not True or home.get('os')!='Android':
            raise RuntimeError(f'Native class registration failed: {home}')
        screenshot(out/'native_menu_home.png');tap(home['play'])
        play=wait(process,'ORIGINFALL_NATIVE_PLAY ')
        if not play.get('enabled'):raise RuntimeError('Native menu is disabled')
        for i in range(8):
            if play.get('in_scroll_view'):break
            a,b=play['swipe_start'],play['swipe_end'];old=play['native_button']
            shell('input','swipe',*a,*b,350)
            play=wait(process,'ORIGINFALL_NATIVE_PLAY ',10,lambda x:x.get('in_scroll_view') or x.get('native_button')!=old)
        if not play.get('in_scroll_view'):raise RuntimeError('Native entry button not accessible in menu')
        screenshot(out/'native_menu_play.png');tap(play['native_button'])
        ready=wait(process,'ORIGINFALL_NATIVE_STATE ',90,lambda x:'New founders' in x.get('buttons',{}))
        tap(ready['buttons']['New founders'])
        initial=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,0))
        screenshot(out/'native_founders_day0.png')
        tap(initial['buttons']['+1 day'])
        day1=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,1))
        if day1['hash']==initial['hash']:raise RuntimeError('Native simulation hash did not advance')
        tap(day1['buttons']['Save'])
        saved=wait(process,'ORIGINFALL_NATIVE_STATE ',60,lambda x:x.get('day')==1 and str(x.get('status','')).startswith('Native checkpoint generation '))
        tap(saved['buttons']['+1 day'])
        day2=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,2))
        tap(day2['buttons']['Load'])
        restored=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,1) and x['hash']==day1['hash'] and x.get('sequence',0)>day2['sequence'])
        tap(restored['buttons']['Inspect'])
        # Day-1 screenshot: close-up choice reaches real actor model on loaded native state.
        inspected=wait(process,'ORIGINFALL_NATIVE_STATE ',90,lambda x:valid_founders(x,1) and x.get('inspect_close') is True and x.get('sequence',0)>restored['sequence'])
        screenshot(out/'native_restored_day1.png')
        logs=logs_for_pid(process)
        if re.search(r'(SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|Unable to load GDExtension)',logs):raise RuntimeError('Native game reported runtime failure')
        mem=shell('dumpsys','meminfo',APP,timeout=60);(out/'meminfo.txt').write_text(mem)
        match=re.search(r'TOTAL PSS:\s*(\d+)',mem) or re.search(r'^\s*TOTAL\s+(\d+)',mem,re.M)
        context.update(ok=True,status='runtime_verified',initial=initial,day1=day1,day2=day2,restored=restored,inspected=inspected,save=saved,total_pss_kib=int(match.group(1)) if match else None,elapsed_s=round(time.monotonic()-started,3),test_path='actual APK install and adb menu/touch -> five canonical founders -> advance day -> save -> advance -> restore same native hash')
        print('ANDROID_INTEGRATED_RUNTIME_OK',api,day1['hash'])
    except Exception as exc:
        context.update(ok=False,status='failed',error=str(exc))
        raise
    finally:
        (out/'runtime.json').write_text(json.dumps(context,indent=2))
        if process:
            try:(out/'pid-logcat.txt').write_text(logs_for_pid(process))
            except Exception as exc:(out/'logcat-error.txt').write_text(str(exc))
if __name__=='__main__':main()
