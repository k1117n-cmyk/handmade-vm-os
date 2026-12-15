"""Split sample: independent bytes, VM output, relocated labels and make dependencies."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ASM = str(Path(sys.argv[1]).resolve())
VM = str(Path(sys.argv[2]).resolve())
count = 0


def check(name, value):
    global count
    assert value, name
    count += 1
    print(f'PASS {count}: {name}')


def run(args, **kwargs):
    r = subprocess.run(args, capture_output=True, timeout=30, **kwargs)
    assert r.returncode == 0, (args,r)
    assert r.stderr == b'', (args,r)
    return r


expected = bytes.fromhex('690000080100000040100000400000186000000102000000') + b'Include!\n\0'
text = b'Include!\nCPU halted.\n'
with tempfile.TemporaryDirectory(prefix='include-demo-') as directory:
    root = Path(directory)
    for name in ['include-demo-flat','include-demo']:
        binary = root/(name+'.bin')
        r=run([ASM,str(ROOT/'programs'/(name+'.asm')),str(binary)])
        check(name+' fixed bytes/count', binary.read_bytes()==expected and b'assembled 6 instructions' in r.stdout)
        check(name+' checked-in bin', binary.read_bytes()==(ROOT/'programs'/(name+'.bin')).read_bytes())
        check(name+' VM output', run([VM,str(binary)]).stdout==text)
    # Insert an unreachable instruction before the routine in both layouts.
    flat=(ROOT/'programs/include-demo-flat.asm').read_text().replace('print_message:\n','INC R7\nprint_message:\n')
    (root/'flat.asm').write_text(flat)
    (root/'parts').mkdir()
    routine=(ROOT/'programs/parts/include-demo-routine.asm').read_text().replace('print_message:\n','INC R7\nprint_message:\n')
    (root/'parts/include-demo-routine.asm').write_text(routine)
    shutil.copyfile(ROOT/'programs/parts/include-demo-messages.asm',root/'parts/include-demo-messages.asm')
    shutil.copyfile(ROOT/'programs/include-demo.asm',root/'split.asm')
    inserted=bytes.fromhex('6900000c0100000020700000401000004000001c6000000102000000')+b'Include!\n\0'
    for source in ['flat','split']:
        run([ASM,str(root/(source+'.asm')),str(root/(source+'.bin'))])
        check(source+' inserted fixed bytes/relocated labels', (root/(source+'.bin')).read_bytes()==inserted)
        check(source+' inserted VM output', run([VM,str(root/(source+'.bin'))]).stdout==text)
    # Isolated normal make build; no real source or user media is modified.
    sandbox=root/'make'
    (sandbox/'tools').mkdir(parents=True)
    (sandbox/'programs/parts').mkdir(parents=True)
    shutil.copyfile(ROOT/'Makefile',sandbox/'Makefile')
    for name in ['small-asm.c','small-asm-source.h']:
        shutil.copyfile(ROOT/'tools'/name,sandbox/'tools'/name)
    for name in ['include-demo.asm','parts/include-demo-routine.asm','parts/include-demo-messages.asm']:
        shutil.copyfile(ROOT/'programs'/name,sandbox/'programs'/name)
    run(['make','programs/include-demo.bin'],cwd=sandbox)
    check('isolated build fixed bytes', (sandbox/'programs/include-demo.bin').read_bytes()==expected)
    for name in ['include-demo-routine.asm','include-demo-messages.asm']:
        binary=sandbox/'programs/include-demo.bin'
        stamp=binary.stat().st_mtime-10
        os.utime(binary,(stamp,stamp))
        part=sandbox/'programs/parts'/name
        part.write_text(part.read_text()+'; dependency changed\n')
        r=run(['make','programs/include-demo.bin'],cwd=sandbox)
        check('make dependency '+name, b'assembled 6 instructions' in r.stdout and binary.read_bytes()==expected)
    # Direct and monitor execution use a temporary cwd.
    check('monitor launch/return', run([VM],input=str(ROOT/'programs/include-demo.bin').encode()+b'\nquit\n',cwd=root).stdout==b'Welcome to Handmade VM\n>'+text+b'>Goodbye from Handmade VM\n')
print(f'include-demo: {count} cases passed')
