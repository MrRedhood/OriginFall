"""Pass a local, clean pinned upstream checkout. Never patch upstream."""
import os
from pathlib import Path
import subprocess as sp
import sys
import tempfile

if not __debug__:
    sys.exit("Run F30 with Python assertions enabled")
pin = '33020999be6d9322372675cea72cb85af9d36e24'
ai = Path(sys.argv[1]).resolve()
commit = sp.check_output(['git','rev-parse','HEAD'], cwd=ai, text=True).strip()
if commit != pin or sp.check_output(['git','status','--porcelain'], cwd=ai):
    sys.exit('Need a clean checkout at '+pin)
target = 'i686-linux-android'
build = (ai/'build.rs').read_text()
assert '"x86_64-linux-android" => "x86_64"' in build
assert target not in build and 'panic!("unsupported Android target")' in build

def contract(compiler, language, standard, width, *flags):
    sp.run([compiler, '-x', language, '-std='+standard, '-Werror', '-fsyntax-only',
            '-DEXPECT_POINTER='+str(width), *flags, '-I', ai/'include',
            Path(__file__).with_name('contract.c')], check=True)


for width in (4, 8):
    for cc, lang, standard in [('gcc','c','c11'), ('g++','c++','c++17')]:
        contract(cc, lang, standard, width, '-ffreestanding', f'-m{width*8}')
print('PASS Linux public header C11/C++17 x86/x86_64 layouts and 8 declarations')
with tempfile.TemporaryDirectory() as work:
    out = Path(work)/'decision'
    sp.run(['g++','-std=c++17','-m32','-O2','-ffreestanding','-nostdlib',
            '-static','-no-pie','-fno-stack-protector','-I',ai/'include',
            '-I',ai/'native',ai/'native/decision.cpp',ai/'native/cognition_v4.cpp',
            Path(__file__).with_name('probe.cpp'),'-o',out],check=True)
    raw = out.read_bytes()
    assert raw[:6] == b'\x7fELF\x01\x01' and raw[18:20] == b'\x03\x00'
    import errno
    import shutil
    try:
        sp.run([out],check=True)
        execution = 'host'
    except OSError as exc:
        if exc.errno != errno.ENOEXEC:
            raise
        execution = 'blocked-ENOEXEC'
        if shutil.which('qemu-i386'):
            sp.run(['qemu-i386',out],check=True)
            execution = 'qemu-i386'
    for src, test in [('decision','test'),('cognition_v4','cognition_v4_test')]:
        sp.run(['g++','-std=c++17','-m64',ai/f'native/{src}.cpp',ai/f'native/{test}.cpp','-o',out],check=True)
        sp.run([out],check=True)
ndk = Path(os.getenv('ANDROID_NDK_HOME','/absent'))
compiler = ndk/'toolchains/llvm/prebuilt/linux-x86_64/bin/i686-linux-android24-clang'
if compiler.is_file() and os.access(compiler,os.X_OK):
    contract(compiler, 'c', 'c11', 4)
    contract(compiler, 'c++', 'c++17', 4)
    print('PASS Android API 24 i686 public header only')
print('PASS pinned Linux ELF32 i386 link and 2 x86_64 native tests; i386_execution='+execution)
print('BLOCKED Android x86 upstream_target=false ndk_compiler='+str(compiler.exists()).lower()+' device_smoke=unrun')
