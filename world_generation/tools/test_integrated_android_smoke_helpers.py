#!/usr/bin/env python3
"""Test host-side install/stream acceptance only; this is not Android runtime evidence."""
import json
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import smoke_integrated_android as smoke
import smoke_android_preview as common

class InstallTests(unittest.TestCase):
    def run_case(self, size, pm_output, push_failure=False):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);apk=root/"test.apk";apk.write_bytes(b"abc")
            outputs=[]
            def shell(*args,**kwargs):
                outputs.append(args)
                if args[:2]==('df','/data'):return 'test disk'
                if args[:2]==('wc','-c'):return str(size)+' /data/local/tmp/apk'
                if args[:2]==('pm','install'):return pm_output
                if args[:2]==('pm','path'):return 'package:/data/app/test.apk'
                if args[:2]==('rm','-f'):return ''
                raise AssertionError(args)
            with patch.object(common,'shell',side_effect=shell),patch.object(common,'adb') as adb:
                if push_failure:adb.side_effect=subprocess.TimeoutExpired('adb push',600)
                if size==3 and pm_output=='Success' and not push_failure:
                    smoke.install_checked_apk(apk,root)
                    self.assertTrue(json.loads((root/'install.json').read_text())['ok'])
                    self.assertEqual(adb.call_args.args[0],'push')
                else:
                    with self.assertRaises((RuntimeError,subprocess.TimeoutExpired)):
                        smoke.install_checked_apk(apk,root)
                    self.assertFalse(json.loads((root/'install.json').read_text())['ok'])
                self.assertEqual(outputs[-1][:2],('rm','-f'))
    def test_success(self):self.run_case(3,'Success')
    def test_wrong_transfer(self):self.run_case(2,'Success')
    def test_pm_failure(self):self.run_case(3,'Failure [INSTALL_FAILED_INVALID_APK]')
    def test_push_timeout(self):self.run_case(3,'Success',True)
    def test_stream_predicate(self):
        base={'scene':'native_canonical_preview','canonical_extension':True,'workforce_extension':True,'population':5,'day':1,'pending_days':0,'ids':['1','2','3','4','5'],'names':['Ananya','Ishita','Kavya','Mira','Om'],'terrain_chunks':1,'terrain_expected':1,'terrain_pending':0,'terrain_matches_plan':True,'visual_nodes':1,'renderer':'gl_compatibility','os':'Android','hash':'a'*64}
        self.assertTrue(smoke.valid_founders(base,1))
        for bad in [{'terrain_pending':1},{'terrain_expected':10,'terrain_chunks':10},{'terrain_chunks':0},{'terrain_matches_plan':False},{'visual_nodes':0}]:
            self.assertFalse(smoke.valid_founders({**base,**bad},1))

if __name__=='__main__':unittest.main()
