"""Execute the exact guest leaves; byte expectations are independent of assembly."""
from pathlib import Path
import subprocess
import tempfile
import sys
ASM,HARNESS=(str(Path(p).resolve()) for p in sys.argv[1:3])
source=Path('programs/block-demo.asm').read_text()
parts=source.split('; BEGIN_BLOCK_PARTS\n')[1].split('; END_BLOCK_PARTS')[0]
seen=set()
with tempfile.TemporaryDirectory(prefix='block-parts-') as directory:
    root=Path(directory)
    def check(name,code,seed,expected,result=None,raw=b''):
        assert name not in seen;seen.add(name)
        asm,binary,initial,out=(root/n for n in ['part.asm','part.bin','seed','state'])
        asm.write_text(code+'\nHALT\n'+parts);initial.write_bytes(seed)
        r=subprocess.run([ASM,str(asm),str(binary)],capture_output=True,timeout=10)
        assert (r.returncode,r.stderr)==(0,b''),(name,r)
        r=subprocess.run([HARNESS,str(binary),str(initial),str(out)],input=raw,capture_output=True,timeout=10)
        eof=b'\n' not in raw and 'read_line' in code
        assert (r.returncode,r.stdout,r.stderr)==(0,b'input EOF\n' if eof else b'CPU halted.\n',b''),(name,r)
        header,data=out.read_bytes().split(b'\n',1);regs=list(map(int,header.split()))
        assert data==expected,(name,[(i,a,b) for i,(a,b) in enumerate(zip(data,expected)) if a!=b][:10])
        if result is not None:assert regs[0]==result,(name,regs)
        assert regs[8]==0x100000-(4 if eof else 0) and regs[9]==0xFFFFC
    blank=bytes([0xA5])*0x282
    pattern=bytes(range(256))*2
    expected=bytearray(blank);expected[:512]=pattern
    check('fill all bytes','CALLI fill_pattern',blank,expected,0)
    for offset in [None,0,1,255,256,510,511]:
        seed=bytearray(expected)
        if offset is not None:seed[offset]^=1
        check('verify '+str(offset),'CALLI verify_pattern',seed,seed,int(offset is not None))
    for a,b in [(b'',b''),(b'read',b'read'),(b'read',b'readX'),(b'readX',b'read'),(b'Read',b'read'),(b'',b'quit'),(b'\xff',b'\xff')]:
        seed=bytearray(blank);seed[512:512+len(a)+1]=a+b'\0';seed[576:576+len(b)+1]=b+b'\0'
        check('compare '+repr((a,b)),'MOVI R1, 0x5200\nMOVI R2, 0x5240\nCALLI compare_command',seed,seed,int(a==b))
    inputs=[b'',b'abc',b'\r',b'\n',b'\r\n',b'read\r\n',b'\0\n',b'a\0b\n',b'\xff\n']
    inputs += [b'x'*n+suffix for n in [0,1,126,127,128,300] for suffix in [b'\n',b'']]
    inputs += [b'x'*127+b'\r\n',b'x'*128+b'\0\n']
    for i,raw in enumerate(inputs):
        expected=bytearray(blank);expected[0x280:]=b'\0\0';pos=0
        for ch in raw:
            if ch==10:expected[512+pos]=0;break
            if ch==13:continue
            if ch==0:expected[0x281]=1;continue
            if pos==127:expected[0x280]=1;continue
            expected[512+pos]=ch;pos+=1
        check('read '+str(i),'CALLI read_line',blank,expected,raw=raw)
print(f'block guest parts: {len(seen)} cases passed; exact bytes/guards/SP checked')
