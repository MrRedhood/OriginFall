#!/usr/bin/env python3
"""Static exact ABI contracts and mocked package-manager lane selection.
This is host verification only; actual install and device ABI evidence are CI.
"""
import json
from pathlib import Path
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import patch
from verify_android_preview_apk import verify_native_tree, verify_size_budget, verify_application_label
import smoke_android_preview as smoke
import test_android_soak_stage as stage
import prepare_android_soak_stage as prepare

class UniversalAPKTests(unittest.TestCase):
    def test_installed_app_label_exact(self):
        self.assertEqual(verify_application_label("package: name='com.originfall.preview'\napplication-label:'OriginFall'\n"),"OriginFall")
        for label in ["OriginFall Preview", "OriginFall Test", "", "OriginFall Planet"]:
            with self.assertRaisesRegex(RuntimeError,"Unexpected launcher application label"):
                verify_application_label("application-label:'"+label+"'\n")
        with self.assertRaises(RuntimeError): verify_application_label("native-code:'x86'")
    def test_exact_abi_set_and_each_real_godot_library(self):
        abis=['x86_64','arm64-v8a','armeabi-v7a','x86']
        libs=[f'lib/{abi}/libgodot_android.so' for abi in abis]
        self.assertEqual(verify_native_tree('universal',abis,libs),libs)
        self.assertEqual(verify_native_tree('x86_64',[abis[0]],[libs[0]]),[libs[0]])
        for wrong_abis,wrong_libs in ((abis[:-1],libs), (abis+[abis[0]],libs), (abis,libs[:-1]), (abis,libs[:-1]+['lib/x86/not_godot.so']), (abis,libs+['lib/riscv64/libgodot_android.so'])):
            with self.assertRaises(RuntimeError):verify_native_tree('universal',wrong_abis,wrong_libs)

    def test_internal_native_qa_distinct_from_universal_player(self):
        abis=['x86_64','arm64-v8a','armeabi-v7a']
        libs=[f'lib/{abi}/libgodot_android.so' for abi in abis]
        self.assertEqual(verify_native_tree('native-integrated',abis,libs),libs)
        with self.assertRaises(RuntimeError):verify_native_tree('universal',abis,libs)
        with self.assertRaises(RuntimeError):verify_native_tree('native-integrated',abis+['x86'],libs+['lib/x86/libgodot_android.so'])
        with self.assertRaises(RuntimeError):verify_native_tree('native-integrated',abis[:-1],libs[:-1])
    def test_universal_budget_preserves_original_per_abi_and_full_limits(self):
        m=1024**2
        def e(name,packed,raw):return SimpleNamespace(filename=name,compress_size=packed*m,file_size=raw*m)
        abis=['x86_64','arm64-v8a','armeabi-v7a','x86']
        libs=[e(f'lib/{abi}/libgodot_android.so',25,70) for abi in abis]
        _, rows=verify_size_budget('universal',460*m,libs+[e('assets/content',360,390)])
        self.assertTrue(all(row['equivalent_apk_bytes']==385*m and row['equivalent_unpacked_bytes']==460*m for row in rows.values()))
        # Full cap remains separate even if each equivalent would fit.
        big=[e(f'lib/{abi}/libgodot_android.so',60,170) for abi in abis]
        with self.assertRaisesRegex(RuntimeError,'complete package cap'):verify_size_budget('universal',513*m,big)
        with self.assertRaisesRegex(RuntimeError,'complete unpacked cap'):verify_size_budget('universal',480*m,big+[e('assets/content',120,350)])
        with self.assertRaisesRegex(RuntimeError,'original 400 MiB'):verify_size_budget('universal',476*m,libs)
        with self.assertRaisesRegex(RuntimeError,'original 700 MiB'):verify_size_budget('universal',460*m,libs+[e('assets/content',360,631)])
        with self.assertRaisesRegex(RuntimeError,'original 400 MiB'):verify_size_budget('x86_64',401*m,[libs[0]])

    def test_universal_install_forces_lane_and_rejects_wrong_installed_abi(self):
        for expected,actual in [('x86_64','x86_64'),('armeabi-v7a','armeabi-v7a'),('arm64-v8a','arm64-v8a'),('arm64-v8a','x86_64'),('arm64-v8a','')]:
            with self.subTest(expected=expected,actual=actual), tempfile.TemporaryDirectory() as folder:
                root=Path(folder);apk=root/'test.apk';apk.write_bytes(b'abc');calls=[]
                def shell(*args,**kwargs):
                    calls.append(args)
                    if args[:2]==('df','/data'):return 'disk'
                    if args[:2]==('wc','-c'):return '3 /data/local/tmp/originfall-ci.apk'
                    if args[:2]==('pm','install'):return 'Success'
                    if args[:2]==('pm','path'):return 'package:/data/app/base.apk'
                    if args[:2]==('dumpsys','package'):return '\n primaryCpuAbi='+actual+'\n' if actual else 'not found'
                    if args[:2]==('rm','-f'):return ''
                    raise AssertionError(args)
                with patch.object(smoke,'shell',side_effect=shell),patch.object(smoke,'adb'):
                    if actual==expected:smoke.install_checked_apk(apk,root,expected)
                    else:
                        with self.assertRaises(RuntimeError):smoke.install_checked_apk(apk,root,expected)
                self.assertIn(('pm','install','-r','--abi',expected,'/data/local/tmp/originfall-ci.apk'),calls)
                self.assertEqual(json.loads((root/'install.json').read_text())['ok'],actual==expected)
                self.assertTrue((root/'installed-package-abi.txt').is_file())

    def test_four_preset_qa_isolation(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder);source,repo=stage.StageSafety().fixture(root);out=root/'qa'
            preset=source/'export_presets.cfg';preset.write_text(preset.read_text()+'name="OriginFall Preview Universal"\npackage/unique_name="com.originfall.preview"\npackage/name="OriginFall"\n')
            before=preset.read_bytes();prepare.prepare(source,out,repo)
            self.assertEqual(preset.read_bytes(),before)
            self.assertEqual((out/'export_presets.cfg').read_text().count('package/unique_name="com.originfall.telemetryqa"'),4)

if __name__=='__main__':unittest.main()
