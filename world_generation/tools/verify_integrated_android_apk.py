#!/usr/bin/env python3
"""Fail closed if exported APK omitted an extension or duplicated OriginAI."""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import zipfile

LIBRARIES={'liboriginai.so','libworkforce.so','libcanonical.so'}
ABI_MACHINE={'arm64-v8a':(2,183),'armeabi-v7a':(1,40),'x86_64':(2,62)}
def verify_native(apk:Path,abi:str,native:dict)->dict:
    abis=sorted(ABI_MACHINE) if abi=='native-integrated' else [abi]
    if abi=='native-integrated' and set(native['libraries'])!=set(abis):
        raise ValueError('Incomplete native QA build manifest')
    found={}
    with zipfile.ZipFile(apk) as z:
        relevant=[name for name in z.namelist() if Path(name).name in LIBRARIES]
        if len(relevant)!=3*len(abis) or set(relevant)!={f'lib/{arch}/{n}' for arch in abis for n in LIBRARIES}:
            raise ValueError(f'Wrong or duplicated native dependencies: {relevant}')
        for arch in abis:
            expected=native['libraries'][arch]
            if set(expected)!=LIBRARIES:
                raise ValueError('Incomplete build-time native library manifest')
            per_abi={}
            for name in sorted(LIBRARIES):
                with z.open(f'lib/{arch}/{name}') as f:
                    header=f.read(20)
                    elf_class,machine=ABI_MACHINE[arch]
                    if len(header)!=20 or header[:4]!=b'\x7fELF' or header[4]!=elf_class or header[5]!=1 or struct.unpack_from('<H',header,18)[0]!=machine:
                        raise ValueError(f'Wrong ELF ABI: {arch}/{name}')
                    h=hashlib.sha256(header)
                    for block in iter(lambda:f.read(1<<20),b''):h.update(block)
                    digest=h.hexdigest()
                    if digest!=expected[name]:raise ValueError(f'Exported native library differs from compiled source: {arch}/{name}')
                    per_abi[name]=digest
            found[arch]=per_abi
        for extension in ('canonical.gdextension','workforce.gdextension'):
            if not any(n in z.namelist() for n in [f'assets/native/integrated/{extension}',f'assets/native/integrated/{extension}.remap']):
                raise ValueError(f'Missing GDExtension metadata: {extension}')
    return found if abi=='native-integrated' else found[abi]

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--apk',type=Path,required=True);p.add_argument('--abi',choices=[*ABI_MACHINE,"native-integrated"],required=True)
    p.add_argument('--native-manifest',type=Path,required=True);p.add_argument('--static-report',type=Path,required=True)
    a=p.parse_args()
    native=json.loads(a.native_manifest.read_text())
    report=json.loads(a.static_report.read_text())
    if report.get('ok') is not True or report.get('native_abi')!=a.abi or native.get('schema')!=1 or native.get('android_api')!=24:
        raise ValueError('Missing static or native API24 verification')
    if a.abi=='native-integrated' and set(report.get('native_abis',[]))!=set(ABI_MACHINE):
        raise ValueError('Missing exact native QA static ABI verification')
    with a.apk.open('rb') as f:
        if hashlib.file_digest(f,'sha256').hexdigest()!=report.get('sha256'):
            raise ValueError('APK differs from static verification')
    report['integrated_native_libraries']=verify_native(a.apk,a.abi,native)
    report['originai_ref']=native['originai_ref'];report['android_ndk']=native['ndk']
    report['runtime_execution']='not verified by static APK inspection'
    a.static_report.write_text(json.dumps(report,indent=2))
    print('INTEGRATED_NATIVE_APK_OK',a.abi,','.join(sorted(LIBRARIES)))
if __name__=='__main__':main()
