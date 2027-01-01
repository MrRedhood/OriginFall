#!/usr/bin/env python3
"""Parser regression fixtures only. Not Android build/runtime evidence."""
import hashlib
from pathlib import Path
import struct
import tempfile
import unittest
import zipfile

from verify_integrated_android_apk import ABI_MACHINE,LIBRARIES,verify_native
class NativeVerifier(unittest.TestCase):
    def fixture(self,abi,problem=None):
        root=tempfile.TemporaryDirectory();self.addCleanup(root.cleanup)
        apk=Path(root.name)/'fixture.apk'
        elf_class,machine=ABI_MACHINE[abi]
        data={}
        for n in LIBRARIES:
            header=bytearray(20);header[:4]=b'\x7fELF';header[4]=elf_class;header[5]=1
            struct.pack_into('<H',header,18,machine)
            data[n]=bytes(header)+n.encode()
        expected={n:hashlib.sha256(v).hexdigest() for n,v in data.items()}
        with zipfile.ZipFile(apk,'w') as z:
            for n,v in data.items():
                if n=='liboriginai.so' and problem=='missing':continue
                if n=='liboriginai.so' and problem=='changed':v+=b'changed'
                if n=='liboriginai.so' and problem=='architecture':v=v[:4]+bytes([3-v[4]])+v[5:]
                z.writestr('lib/'+abi+'/'+n,v)
            if problem=='duplicate':z.writestr('assets/native/liboriginai.so',data['liboriginai.so'])
            z.writestr('assets/native/integrated/canonical.gdextension','fixture')
            if problem!='metadata':z.writestr('assets/native/integrated/workforce.gdextension','fixture')
        return apk,{'libraries':{abi:expected}}
    def universal_fixture(self,problem=None):
        single=[self.fixture(abi,problem if abi=='x86_64' else None) for abi in ABI_MACHINE]
        root=tempfile.TemporaryDirectory();self.addCleanup(root.cleanup)
        apk=Path(root.name)/'universal.apk'
        libraries={}
        with zipfile.ZipFile(apk,'w') as z:
            for source,native in single:
                libraries.update(native['libraries'])
                with zipfile.ZipFile(source) as inp:
                    for n in inp.namelist():
                        if n.startswith('lib/') or n not in z.namelist():
                            z.writestr(n,inp.read(n))
        return apk,{'libraries':libraries}
    def test_native_qa_all_three_supported_abis(self):
        apk,native=self.universal_fixture()
        self.assertEqual(verify_native(apk,'native-integrated',native),native['libraries'])
    def test_native_qa_reject_missing_changed_wrong_duplicate(self):
        for bad in ['missing','changed','architecture','duplicate']:
            apk,native=self.universal_fixture(bad)
            with self.assertRaises(ValueError,msg=bad):verify_native(apk,'native-integrated',native)
        apk,native=self.universal_fixture()
        del native['libraries']['x86_64']
        with self.assertRaises(ValueError):verify_native(apk,'native-integrated',native)
    def test_all_abis(self):
        for abi in ABI_MACHINE:
            apk,native=self.fixture(abi);self.assertEqual(verify_native(apk,abi,native),native['libraries'][abi])
    def test_reject_invalid(self):
        for bad in ['missing','changed','architecture','duplicate','metadata']:
            apk,native=self.fixture('x86_64',bad)
            with self.assertRaises(ValueError,msg=bad):verify_native(apk,'x86_64',native)

if __name__=='__main__':unittest.main()
