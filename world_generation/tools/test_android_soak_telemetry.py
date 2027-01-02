#!/usr/bin/env python3
"""Host-only parser and collection checks; no device is claimed by fixtures."""
import json
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest
import sys
from unittest.mock import patch

import android_soak_telemetry as soak


def receipt(speed=1, identity="123", epoch=1798640000, seconds=15, **overrides):
    metrics = {"schema": 1, "sample_id": identity, "counter_samples": 31,
               "sampled_peaks": {key: None for key in soak.COUNTER_KEYS}}
    metrics["sampled_peaks"].update(draw_calls=75, submitted_primitives=120000, active_triangles=60000,
                                    active_citizens=30, citizen_r0=4, citizen_r1=26, citizen_r2=0,
                                    engine_static_bytes=100000000, engine_static_peak_bytes=130000000,
                                    loaded_chunks=61, detailed_chunks=25, background_tick_usec=340)
    summary = {"schema": 1, "sample_id": identity, "speed": speed, "window_km": 12, "start_day": 0, "end_day": 1,
               "quality": "low", "fps_cap": 60, "auto_quality": False, "duration_seconds": float(seconds),
               "requested_seconds": seconds, "frames": seconds*60, "observed_process_hz": 60.0,
               "p50_ms": 16.0, "p95_ms": 17.0, "p99_ms": 18.0, "max_ms": 20.0,
               "sample_cap_reached": False, "display_backend": "android", "renderer": "gl_compatibility",
               "os": "Android", "physical_device_verified": False}
    summary.update(overrides)
    prefix = f"{epoch}.123  1234  1235 I godot   : "
    return [prefix+soak.METRICS_MARKER+json.dumps(metrics,separators=(",",":")),
            prefix+soak.SAMPLE_MARKER+json.dumps(summary,separators=(",",":"))]


class Receipts(unittest.TestCase):
    def test_complete_ordered_speed_receipts_and_unknown_memory(self):
        rows = sum((receipt(speed, str(i)) for i,speed in enumerate((1,3,5),1)), [])
        data, seen=soak.parse_receipts("\n".join(rows))
        self.assertEqual([x["speed"] for x in data],[1,3,5])
        self.assertEqual(seen,{"1","2","3"})
        self.assertIsNone(data[0]["sampled_peaks"]["reported_vram_bytes"])
        self.assertEqual(data[0]["sampled_peaks"]["active_citizens"],30)

    def test_archived_high_speed_wire_only(self):
        # Old APK receipts remain readable. These are not current controls.
        rows=sum((receipt(speed,str(i)) for i,speed in enumerate((1,8,120),1)),[])
        data,_=soak.parse_receipts("\n".join(rows))
        self.assertEqual([x["speed"] for x in data],[1,8,120])

    def test_live_host_wire_requires_current_speed_order(self):
        def wire(speeds):
            lines=[]
            for i,speed in enumerate(speeds,1):
                metric,summary=receipt(speed,str(i),os="Linux",display_backend="headless")
                prefix,raw=metric.split(soak.METRICS_MARKER,1)
                metric_record=json.loads(raw)
                for key in ("fps","draw_calls","submitted_primitives","reported_vram_bytes"):
                    metric_record["sampled_peaks"][key]=None
                lines += [prefix+soak.METRICS_MARKER+json.dumps(metric_record,separators=(",",":")),summary]
            return "\n".join(lines)
        with tempfile.TemporaryDirectory() as directory:
            path=Path(directory)/"wire.log"
            path.write_text(wire([1,3,5]))
            verify_host_log(path,"headless")
            path.write_text(wire([1,8,120]))
            with self.assertRaisesRegex(RuntimeError,"three exact speed samples"):
                verify_host_log(path,"headless")

    def test_pending_and_invalid_wire(self):
        rows=receipt()
        self.assertEqual(soak.parse_receipts(rows[0]),([],{"123"}))
        invalid=[rows[1:], rows[:1]*2+rows[1:], rows+rows, [rows[0][:-3],rows[1]],
                 [rows[0],rows[1].replace('"sample_id":"123"','"sample_id":"124"')],
                 [rows[0],rows[1][:-1]+',"speed":8}'], [rows[0]+"x"*950,rows[1]],
                 [soak.ERROR_MARKER+'{"sample_id":"123"}']]
        for bad in invalid:
            with self.subTest(bad=str(bad)[-120:]),self.assertRaises(RuntimeError):
                soak.parse_receipts("\n".join(bad))

    def test_bad_measurement_is_not_accepted(self):
        for overrides in ({"p95_ms":19,"p99_ms":18},{"observed_process_hz":99},{"duration_seconds":10},
                          {"physical_device_verified":True},{"frames":0},{"end_day":-1},{"auto_quality":"yes"},
                          {"speed":7},{"window_km":16}):
            with self.subTest(overrides=overrides),self.assertRaises(RuntimeError):
                soak.parse_receipts("\n".join(receipt(**overrides)))

    def test_explicit_legacy_alias_is_process_rate_not_display_fps(self):
        rows=receipt()
        older=rows[1].replace('"observed_process_hz":60.0','"observed_fps":60.0')
        events,_=soak.parse_receipts("\n".join([rows[0],older]))
        self.assertEqual(events[0]["observed_process_hz"],60.0)
        self.assertNotIn("observed_fps",events[0])
        with self.assertRaises(RuntimeError):soak.parse_receipts("\n".join([rows[0],rows[1][:-1]+',"observed_fps":60.0}']))

    def test_exact_pid_only(self):
        lines=receipt()
        other=lines[0].replace("1234  1235","9999  1235")
        text="unrelated data\n"+other+"\n"+"\n".join(lines)
        self.assertEqual(soak.epoch_pid_lines(text,"1234"),"\n".join(lines))


class AndroidOS(unittest.TestCase):
    def test_pss_old_new_missing_and_memory(self):
        self.assertEqual(soak.parse_pss("TOTAL PSS: 446723\nTOTAL RSS: 620000"),446723)
        self.assertEqual(soak.parse_pss("   TOTAL  816135  90000\n"),816135)
        self.assertIsNone(soak.parse_pss("permission denied"))
        self.assertIsNone(soak.parse_pss("TOTAL PSS: 0"))
        self.assertEqual(soak.parse_mem_total("MemTotal:       2816132 kB\nMemFree: 123 kB"),2816132)

    def test_thermal_status_is_not_inferred_from_missing_service(self):
        report=soak.parse_thermal("Thermal Status: 2\nTemperature{mValue=43.0, mType=3, mName=skin, mStatus=2}")
        self.assertEqual(report["status"],2)
        self.assertEqual(report["temperatures"][0]["celsius"],43)
        self.assertIsNone(soak.parse_thermal("Can't find service: thermalservice"))
        self.assertIsNone(soak.parse_thermal("Thermal Status: 99\nTemperature{mValue=999, mType=3, mName=skin, mStatus=2}"))

    def test_conservative_time_alignment(self):
        e=soak.parse_receipts("\n".join(receipt(epoch=1798640000)))[0][0]
        rows=[{"device_epoch_before":1798639970,"device_epoch_after":1798639971,"pss_kib":999999,"thermal":None},
              {"device_epoch_before":1798639990,"device_epoch_after":1798639991,"pss_kib":500000,"thermal":{"status":2}},
              {"device_epoch_before":1798639995,"device_epoch_after":1798639996,"pss_kib":600000,"thermal":{"status":3}},
              {"device_epoch_before":1798640000,"device_epoch_after":1798640001,"pss_kib":900000,"thermal":{"status":5}}]
        actual=soak.align_os_samples(e,rows)
        self.assertEqual(actual["fully_contained_samples"],2)
        self.assertEqual(actual["observed_peak_pss_kib"],600000)
        self.assertEqual(actual["observed_peak_thermal_status"],3)
        self.assertEqual(actual["overlapping_samples"],3)
        null=soak.align_os_samples({**e,"device_completion_epoch":None},rows)
        self.assertIsNone(null["observed_peak_pss_kib"])
        self.assertIsNone(null["observed_peak_thermal_status"])


class FakeADB:
    def __init__(self, emulator=True, abi="x86_64", die=False):
        self.emulator=emulator;self.abi=abi;self.die=die;self.calls=[];self.poll_count=0
    def pid(self,_):
        return "" if self.die and self.poll_count else "1234"
    def prop(self,key):
        vals={"ro.build.version.sdk":"35","ro.kernel.qemu":"1" if self.emulator else "",
              "ro.boot.qemu":"","ro.product.model":"Android SDK built for x86_64" if self.emulator else "Phone",
              "ro.hardware":"ranchu" if self.emulator else "qcom","ro.product.cpu.abi":"x86_64" if self.emulator else "arm64-v8a",
              "ro.dalvik.vm.native.bridge":"libndk" if self.emulator else ""}
        return vals.get(key,"")
    def run(self,*args,**kwargs):
        self.calls.append(args)
        if args==("shell","dumpsys","package","com.originfall.preview"):return "primaryCpuAbi="+self.abi
        if args==("shell","cat","/proc/meminfo"):return "MemTotal: 2816132 kB"
        if args[:3]==("shell","dumpsys","meminfo"):return "TOTAL PSS: 600000"
        if args==("shell","dumpsys","thermalservice"):return "Thermal Status: 1"
        raise AssertionError(args)
    def device_epoch(self):return 1798639990
    def receipts(self,pid,api):
        self.poll_count+=1
        data=[]
        if self.poll_count>=2:data+=receipt(1,"100")
        if self.poll_count>=3:data+=receipt(3,"200")
        if self.poll_count>=4:data+=receipt(5,"300")
        return "\n".join(data)


class Collector(unittest.TestCase):
    def test_emulator_and_physical_claim_separated(self):
        em=soak.device_info(FakeADB(abi="arm64-v8a"),"com.originfall.preview")
        self.assertEqual(em["execution_kind"],"emulator_translated")
        self.assertFalse(em["physical_device_verified"])
        with self.assertRaises(RuntimeError):
            soak.device_info(FakeADB(),"com.originfall.preview",operator_physical=True)
        physical=soak.device_info(FakeADB(emulator=False,abi="arm64-v8a"),"com.originfall.preview",operator_physical=True)
        self.assertEqual(physical["execution_kind"],"operator_confirmed_physical")
        self.assertFalse(physical["physical_device_verified"])

    def test_three_speeds_and_no_mutating_adb_calls(self):
        with tempfile.TemporaryDirectory() as folder:
            adb=FakeADB()
            args=SimpleNamespace(package="com.originfall.preview",operator_physical=False,speeds=[1,3,5],
                                 seconds=15,window=12,timeout=60,poll=2,output=Path(folder)/"report.json")
            with patch.object(soak.time,"sleep"):
                result=soak.run_collection(args,adb)
            self.assertTrue(result["ok"])
            self.assertEqual([x["speed"] for x in result["samples"]],[1,3,5])
            self.assertTrue(all(x["android_os"]["observed_peak_pss_kib"]==600000 for x in result["samples"]))
            self.assertFalse(any("input" in call or "pm" in call or "logcat" in call for call in adb.calls))
            self.assertEqual(json.loads(args.output.read_text())["status"],"complete")

    def test_late_start_only_for_fresh_explicit_qa_package(self):
        class FreshQA(FakeADB):
            def prop(self,key):
                return "24" if key=="ro.build.version.sdk" else super().prop(key)
            def run(self,*args,**kwargs):
                if args==("shell","dumpsys","package","com.originfall.telemetryqa"):
                    return "primaryCpuAbi=x86_64"
                return super().run(*args,**kwargs)
            def receipts(self,pid,api):
                self.poll_count+=1
                rows=receipt(1,"100")
                if self.poll_count>=2:rows+=receipt(3,"200")
                if self.poll_count>=3:rows+=receipt(5,"300")
                return "\n".join(rows)
        with tempfile.TemporaryDirectory() as folder:
            args=SimpleNamespace(package="com.originfall.telemetryqa",operator_physical=False,speeds=[1,3,5],
                                 seconds=15,window=12,timeout=30,poll=2,include_existing_fixture=True,output=Path(folder)/"qa.json")
            with patch.object(soak.time,"sleep"):
                actual=soak.run_collection(args,FreshQA())
            self.assertTrue(actual["ok"])
            self.assertEqual(actual["completed_before_collector"],1)
            self.assertEqual([x["speed"] for x in actual["samples"]],[1,3,5])
            with self.assertRaisesRegex(RuntimeError,"Existing fixture observations"):
                soak.run_collection(SimpleNamespace(**{**vars(args),"package":"com.originfall.preview","output":Path(folder)/"bad.json"}),FreshQA())

    def test_app_loss_writes_failed_report(self):
        with tempfile.TemporaryDirectory() as folder:
            args=SimpleNamespace(package="com.originfall.preview",operator_physical=False,speeds=[1,3,5],
                                 seconds=15,window=12,timeout=60,poll=2,output=Path(folder)/"failed.json")
            with self.assertRaisesRegex(RuntimeError,"died or changed"):
                soak.run_collection(args,FakeADB(die=True))
            self.assertFalse(json.loads(args.output.read_text())["ok"])


def verify_host_log(path, display):
    text=Path(path).read_text()
    events,_=soak.parse_receipts(text)
    expected=[1,3,5]
    if [e["speed"] for e in events]!=expected:
        raise RuntimeError("Host soak must report the three exact speed samples")
    for e in events:
        peaks=e["sampled_peaks"]
        if e["os"]!="Linux" or e["window_km"]!=12 or e["duration_seconds"]<15 or e["sample_cap_reached"] or e["renderer"]!="gl_compatibility":
            raise RuntimeError("Host sample workload/interval differs")
        if display=="headless":
            if e["display_backend"]!="headless" or any(peaks[k] is not None for k in ("fps","draw_calls","submitted_primitives","reported_vram_bytes")):
                raise RuntimeError("Headless result incorrectly claims display/GPU observations")
        elif e["display_backend"]=="headless" or not all(soak.finite_number(peaks[k],1) for k in ("fps","draw_calls","submitted_primitives")):
            raise RuntimeError("Rendered host result must contain actual renderer submissions")
        if not all(soak.finite_number(peaks[k],1) for k in ("active_triangles","engine_static_bytes","active_citizens","loaded_chunks")):
            raise RuntimeError("Missing actual resident geometry/memory workload")
    print("ANDROID_SOAK_HOST_WIRE_QA",json.dumps({"display":display,"samples":3,"failures":0,"reports":events},sort_keys=True))


if __name__=="__main__":
    if len(sys.argv)==4 and sys.argv[1]=="--godot-log" and sys.argv[3] in ("headless","rendered"):
        verify_host_log(sys.argv[2],sys.argv[3])
    else:
        unittest.main()
