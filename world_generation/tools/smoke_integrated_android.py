#!/usr/bin/env python3
"""Actual API24 x86_64 integrated APK; passive Godot markers + real ADB touch."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import time

from smoke_android_preview import landscape_home, APP, adb, shell, getprop, pid, logs_for_pid, find_marker, tap, screenshot, install_checked_apk, prepare_ci_immersive_confirmation, restore_ci_immersive_confirmation, dismiss_immersive_education

def wait(process,marker,seconds=90,predicate=lambda data:True):
    return find_marker(process,marker,time.monotonic()+seconds,predicate)

def menu_scroll_gesture(play, target):
    """Aim a bounded physical swipe toward the button, including recovery from overshoot."""
    a, b = play["swipe_start"], play["swipe_end"]
    top, bottom = min(a[1], b[1]), max(a[1], b[1])
    middle = (top + bottom) / 2
    delta = play[target][1] - middle
    distance = min(bottom-top, max(20, abs(delta)*0.5))
    direction = 1 if delta >= 0 else -1
    x = a[0]
    return [x, round(middle+direction*distance/2)], [x, round(middle-direction*distance/2)]


def reach_native_menu_button(process, play, target, visible, enabled, attempts=8):
    for _ in range(attempts):
        if not play.get(enabled) or type(play.get("sequence")) is not int:
            raise RuntimeError(f"Invalid or disabled menu target {target}")
        if play.get(visible):
            return play
        old = play[target]
        sequence = play["sequence"]
        a, b = menu_scroll_gesture(play, target)
        shell("input", "swipe", *a, *b, 350)
        # find_marker searches all retained PID log records. A different
        # coordinate alone can match an older receipt and reverse progress.
        play = wait(process, "ORIGINFALL_NATIVE_PLAY ", 15,
                    lambda x: type(x.get("sequence")) is int and x["sequence"] > sequence
                    and x.get(enabled) is True
                    and (x.get(visible) is True or x.get(target) != old))
    if play.get(visible):
        return play
    raise RuntimeError(f"Native menu target {target} not reachable after {attempts} physical swipes")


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

def valid_checkpoint(state, day, state_hash, previous_sequence):
    receipt=state.get("checkpoint_receipt") or {}
    generation=receipt.get("generation")
    return (state.get("day")==day and state.get("hash")==state_hash
            and state.get("sequence",0)>previous_sequence and isinstance(generation,str)
            and generation.isdigit() and int(generation)>0 and receipt.get("day")==day
            and receipt.get("pending_days")==0 and receipt.get("hash")==state_hash)

def valid_weather(receipt,state,source="",min_sequence=0):
    def integer(key,lo,hi):
        v=receipt.get(key)
        return type(v) is int and lo<=v<=hi
    return (receipt.get("schema")==1 and receipt.get("day")==state.get("day") and receipt.get("hash")==state.get("hash") and receipt.get("source")==source and integer("x",-20000000,20000000) and integer("y",-20000000,20000000)
            and integer("temperature_deci_c",-750,650) and integer("rainfall_mm",0,80) and integer("wind_kmh",3,95) and integer("heat_exposure",0,100) and integer("cold_exposure",0,100)
            and type(receipt.get("drought")) is bool and type(receipt.get("storm")) is bool
            and not (receipt["drought"] and (receipt["rainfall_mm"]!=0 or receipt["storm"])) and not (receipt["storm"] and receipt["rainfall_mm"]==0)
            and integer("particles",0,420) and (receipt["rainfall_mm"]>0 or receipt["particles"]==0)
            and integer("queries",1,1000000) and integer("state_sequence",min_sequence+1,1000000))

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--apk',type=Path,required=True);p.add_argument('--static-report',type=Path,required=True);p.add_argument('--output',type=Path,required=True)
    p.add_argument('--expected-api',type=int,default=24)
    p.add_argument('--expected-abi',choices=['x86_64','armeabi-v7a','arm64-v8a'],default='x86_64')
    args=p.parse_args();out=args.output;out.mkdir(parents=True,exist_ok=True)
    report=json.loads(args.static_report.read_text())
    if report.get('native_abi')!='native-integrated' or args.expected_abi not in report.get('native_abis',[]) or set(report.get('integrated_native_libraries',{}).get(args.expected_abi,{}))!={'libcanonical.so','libworkforce.so','liboriginai.so'}:
        raise RuntimeError('No verified matching integrated ABI APK report')
    with args.apk.open('rb') as f:
        if hashlib.file_digest(f,'sha256').hexdigest()!=report.get('sha256'):
            raise RuntimeError('APK differs from checked artifact')
    api=int(getprop('ro.build.version.sdk'));primary=getprop('ro.product.cpu.abi')
    abi_list=getprop('ro.product.cpu.abilist').split(',');bridge=getprop('ro.dalvik.vm.native.bridge')
    translated=args.expected_abi!=primary
    if api!=args.expected_api or primary!='x86_64' or getprop('ro.kernel.qemu') not in ('1','true'):
        raise RuntimeError('Dedicated x86_64 CI emulator of expected API required; never a physical phone')
    if args.expected_abi not in abi_list or (translated and bridge in ('','0')):
        raise RuntimeError('Requested integrated ABI is not advertised/supported by this dedicated guest')
    context={'schema':1,'api':api,'emulator_gpu_request':'swangle','guest_opengles_version_property':getprop('ro.opengles.version'),'apk_abi':args.expected_abi,'device_primary_abi':primary,'device_abis':abi_list,'native_bridge':bridge,'emulator':True,'translated_execution':translated,'physical_android':False,'apk_sha256':report['sha256'],'originai_ref':report['originai_ref']}
    process=''
    started=time.monotonic()
    education=None
    try:
        education=prepare_ci_immersive_confirmation(api)
        if education is not None:context['ci_fullscreen_education']=education
        if shell('pm','list','packages',APP).strip():
            if 'Success' not in adb('uninstall',APP,check=False):raise RuntimeError('Could not remove CI-only package')
        install_checked_apk(args.apk,out,args.expected_abi)
        adb('logcat','-c')
        (out/'launch.txt').write_text(shell('am','start','-W','-n',APP+'/'+report['launcher_activity'],timeout=120))
        deadline=time.monotonic()+60
        while not process and time.monotonic()<deadline:
            process=pid()
            if not process:time.sleep(.5)
        if not process:raise RuntimeError('Native APK never started')
        home=wait(process,'ORIGINFALL_NATIVE_HOME ',90,landscape_home)
        if api>=34 and dismiss_immersive_education(out):
            context['dismissed_system_fullscreen_education']=True
            home=wait(process,'ORIGINFALL_NATIVE_HOME ',30,landscape_home)
        if home.get('canonical_extension') is not True or home.get('workforce_extension') is not True or home.get('os')!='Android':
            raise RuntimeError(f'Native class registration failed: {home}')
        screenshot(out/'native_menu_home.png');tap(home['play'])
        play=wait(process,'ORIGINFALL_NATIVE_PLAY ')
        if not play.get('enabled'):raise RuntimeError('Native menu is disabled')
        play=reach_native_menu_button(process,play,"native_button","in_scroll_view","enabled")
        screenshot(out/'native_menu_play.png');tap(play['native_button'])
        ready=wait(process,'ORIGINFALL_NATIVE_STATE ',90,lambda x:'New founders' in x.get('buttons',{}))
        tap(ready['buttons']['New founders'])
        initial=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,0))
        context["initial"]=initial
        context["weather_initial"]=wait(process,"ORIGINFALL_NATIVE_WEATHER ",45,lambda r:valid_weather(r,initial))
        screenshot(out/'native_founders_day0.png')
        tap(initial['buttons']['+1 day'])
        day1=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,1))
        context["day1"]=day1
        context["weather_day1"]=wait(process,"ORIGINFALL_NATIVE_WEATHER ",45,lambda r:valid_weather(r,day1))
        if day1['hash']==initial['hash']:raise RuntimeError('Native simulation hash did not advance')
        tap(day1['buttons']['Save'])
        saved=wait(process,'ORIGINFALL_NATIVE_STATE ',60,lambda x:valid_checkpoint(x,1,day1['hash'],day1['sequence']))
        context["save"]=saved
        tap(saved['buttons']['+1 day'])
        day2=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,2))
        context["day2"]=day2
        tap(day2['buttons']['Load'])
        restored=wait(process,'ORIGINFALL_NATIVE_STATE ',120,lambda x:valid_founders(x,1) and x['hash']==day1['hash'] and x.get('sequence',0)>day2['sequence'])
        context["restored"]=restored
        context["weather_restored"]=wait(process,"ORIGINFALL_NATIVE_WEATHER ",45,lambda r:valid_weather(r,restored,min_sequence=day2["sequence"]))
        tap(restored['buttons']['Inspect'])
        # Day-1 screenshot: close-up choice reaches real actor model on loaded native state.
        inspected=wait(process,'ORIGINFALL_NATIVE_STATE ',90,lambda x:valid_founders(x,1) and x.get('inspect_close') is True and x.get('sequence',0)>restored['sequence'])
        context["inspected"]=inspected
        screenshot(out/'native_restored_day1.png')
        frame_sample=wait(process,'ORIGINFALL_NATIVE_FRAME_SAMPLE ',90,lambda x:x.get('hash')==restored['hash'] and x.get('day')==1 and x.get('sample_count',0)>0 and x.get('window_ms',0)>=8000)
        context["frame_observation"]=frame_sample
        logs=logs_for_pid(process)
        if re.search(r'(SCRIPT ERROR:|FATAL EXCEPTION|Fatal signal|Unable to load GDExtension|SceneShaderGLES3: Program linking failed|Fragment shader active uniforms exceed)',logs):raise RuntimeError('Native game reported runtime/renderer failure; exact PID log retained')
        mem=shell('dumpsys','meminfo',APP,timeout=60);(out/'meminfo.txt').write_text(mem)
        match=re.search(r'TOTAL PSS:\s*(\d+)',mem) or re.search(r'^\s*TOTAL\s+(\d+)',mem,re.M)
        context.update(ok=True,status='runtime_verified',initial=initial,day1=day1,day2=day2,restored=restored,inspected=inspected,frame_observation=frame_sample,save=saved,total_pss_kib=int(match.group(1)) if match else None,elapsed_s=round(time.monotonic()-started,3),test_path='actual APK install and adb menu/touch -> five canonical founders -> advance day -> save -> advance -> restore same native hash')
        print('ANDROID_INTEGRATED_RUNTIME_OK',api,day1['hash'])
    except Exception as exc:
        context.update(ok=False,status='failed',error=str(exc))
        raise
    finally:
        (out/'runtime.json').write_text(json.dumps(context,indent=2))
        if not context.get('ok',False):
            try:(out/'startup-full-logcat.txt').write_text(adb('logcat','-d','-b','all','-v','threadtime','-t','3000',timeout=60,check=False))
            except Exception as exc:(out/'startup-log-error.txt').write_text(str(exc))
            try:screenshot(out/'failure_screen.png')
            except Exception as exc:(out/'failure-screen-error.txt').write_text(str(exc))
        if process:
            try:(out/'pid-logcat.txt').write_text(logs_for_pid(process))
            except Exception as exc:(out/'logcat-error.txt').write_text(str(exc))
        try:restore_ci_immersive_confirmation(education)
        except Exception as exc:(out/'immersive-cleanup-error.txt').write_text(str(exc))
if __name__=='__main__':main()
