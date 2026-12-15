"""Day 53 step 6: expanded production assembly, independent fixed expectations.
Legacy 048/049 vectors are executed unchanged except source and D2 relocation.
FS vectors remain in test-shared-filesystem-parts.py; no host wiring here.
"""
from pathlib import Path
import contextlib, io, json, os, re, subprocess, sys, tempfile

ASM, HARNESS, EXPAND = (str(Path(x).resolve()) for x in sys.argv[1:4])
LEDGER = Path(sys.argv[4])
ROOT = Path(__file__).resolve().parents[1]
r = subprocess.run([EXPAND, str(ROOT/'tools/disk-editor-probe.asm')], capture_output=True)
assert (r.returncode, r.stderr) == (0, b'')
expanded = r.stdout.decode()
ledger = []

# Reuse every existing input/expectation. Never derive expectations from new code.
for file, mode in [('test-multiline-parts.py', 'edit'), ('test-multiline-codecs.py', 'codec')]:
    text = (ROOT/'tools'/file).read_text()
    text = re.sub(r"Path\('programs/(?:stored-)?multiline-editor.asm'\).read_text\(\)", 'EXPANDED', text)
    text = re.sub(r'0x([0-9A-Fa-f]+)', lambda m: hex(int(m[1], 16)+0x3000)
                  if 0x1FFF <= int(m[1], 16) <= 0x2801 else m[0], text)
    text = re.sub(r'binary\.stat\(\)\.st_size\s*<\s*0x4fff', 'binary.stat().st_size <= 0x5000', text)
    original = sys.argv
    sys.argv = [file, ASM, HARNESS]
    os.environ['DISK_EDITOR_LEGACY'] = mode
    namespace = {'EXPANDED': expanded, '__name__': '__main__'}
    try:
        exec(compile(text, str(ROOT/'tools'/file), 'exec'), namespace)
    finally:
        sys.argv = original
        del os.environ['DISK_EDITOR_LEGACY']
    for name in sorted(namespace['seen']):
        ledger.append({'group': mode, 'case': name, 'source': 'tools/'+file,
                       'change': 'D2 address +0x3000 only; new backup flag checked separately'})

# Everything below compares the entire seeded range, including unused bytes.
with tempfile.TemporaryDirectory(prefix='disk-editor-parts-') as directory:
    root = Path(directory)
    cache = {}
    def seed():
        return bytearray([0xA5])*0x1800
    def put(data, address, value):
        data[address-0x5000:address-0x5000+len(value)] = value
    def check(name, code, initial, expected, regs=None, stdin=b'', stdout=b'CPU halted.\n', eof=False):
        assert not any(x['case'] == name and x['group'] == 'new' for x in ledger), name
        if code not in cache:
            src=root/f'{len(cache)}.asm'; binary=src.with_suffix('.bin')
            src.write_text(code+'\nHALT\n'+expanded.split(' HALT\n',1)[1])
            r=subprocess.run([ASM,str(src),str(binary)],capture_output=True)
            assert (r.returncode,r.stderr)==(0,b''),(name,r)
            assert binary.stat().st_size<=0x5000
            cache[code]=binary
        initial_path,out=root/'seed',root/'state';initial_path.write_bytes(initial)
        r=subprocess.run([HARNESS,str(cache[code]),str(initial_path),str(out)],input=stdin,
                         capture_output=True,cwd=root,timeout=15)
        assert (r.returncode,r.stdout,r.stderr)==(0,stdout,b''),(name,r)
        head,actual=out.read_bytes().split(b'\n',1);values=list(map(int,head.split()))
        assert actual==expected,(name,[(hex(i+0x5000),a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b][:12])
        for reg,value in (regs or {}).items():assert values[reg]==value,(name,values,reg,value)
        assert values[8]==(0xFFFFC if eof else 0x100000) and values[9]>=0xFFFF4
        assert sorted(x.name for x in root.iterdir() if x.is_dir())==[], name
        ledger.append({'group':'new','case':name,'min_sp':values[9],'sp':values[8]})
        print('disk editor parts: '+name+' OK')

    x=seed();e=x.copy()
    for a,b in [(0x5000,0x50C3),(0x5100,0x5320),(0x5400,0x5801),(0x5900,0x59B5)]:put(e,a,bytes(b-a))
    check('initialize declared ranges','CALLI initialize_editor',x,e,{0:0})
    x=seed();e=x.copy();put(e,0x5900,bytes(128));put(e,0x5903,b'\1')
    check('request clear and BE ABI','CALLI clear_request',x,e,{0:0})
    for length in [0,1,16,17,31,32,64,128,512]:
        x=seed();raw=(bytes(range(256))*2)[:length];put(x,0x5400,raw);e=x.copy();put(e,0x5600,raw)
        check(f'copy {length}',f'MOVI R1, 0x5400\nMOVI R2, 0x5600\nMOVI R3, {length}\nCALLI copy_bytes',x,e,{0:0})
    for n in [0,1,63,64,511,512]:
        for mismatch in ['none','length','first','last','tail']:
            x=seed();raw=bytes((i*17)%256 for i in range(n));put(x,0x5400,raw);put(x,0x6400,raw)
            m=n+(1 if n<512 else -1) if mismatch=='length' else n
            valid=mismatch in ['none','tail'] or (n==0 and mismatch in ['first','last'])
            if n and mismatch in ['first','last']:put(x,0x6400+(0 if mismatch=='first' else n-1),bytes([raw[0 if mismatch=='first' else n-1]^255]))
            if mismatch=='tail' and n<512:put(x,0x6400+n,b'!')
            check(f'backup compare {n} {mismatch}',f'MOVI R1, {n}\nMOVI R2, {m}\nCALLI compare_backup',x,x.copy(),{0:int(not valid)})
    ids=[b'0000000000000000',b'0123456789abcdef',b'ffffffffffffffff']
    invalid=[b'',b'0'*15,b'0'*17,b'ABCDEF0123456789',b'g'*16,b'0'*15+b'\t',b'0'*15+b'\x80']
    for kind in [1,2,3]:
        for ident in ids+invalid:
            for suffix in [b'',b' YES',b'   YES  ',b' yes',b' Yes',b' YES extra',b'\tYES',b' YES\t']:
                raw=b'  '+ident+suffix
                good=ident in ids and suffix in [b'',b' YES',b'   YES  ']
                x=seed();put(x,0x5000,raw+b'\0');e=x.copy()
                if good:
                    put(e,0x5080,bytes(64));put(e,0x5080,ident+b'\0')
                    put(e,0x5094,kind.to_bytes(4,'big'));put(e,0x5098,int(b'YES' in suffix).to_bytes(4,'big'))
                check(f'ID kind={kind} {ident!r} {suffix!r}',f'MOVI R6, 0x5000\nMOVI R7, {kind}\nCALLI parse_recovery_arguments',x,e,{0:int(not good)})
    for offset in [0,40,80,90]:
        raw=b' '*offset+ids[1]+b' YES'
        x=seed();put(x,0x5000,raw+b'\0');put(x,0x5300,b'memo.txt\0'+bytes(23));e=x.copy()
        put(e,0x5000,bytes(192));put(e,0x5000,(2).to_bytes(4,'big'));put(e,0x5038,(1).to_bytes(4,'big'))
        put(e,0x5040,ids[1]+b'\0');put(e,0x5054,b'memo.txt\0'+bytes(23))
        check(f'overlapping input staging offset {offset}','MOVI R6, 0x5000\nMOVI R7, 2\nCALLI parse_recovery_arguments\nCALLI begin_operation',x,e,{0:0})
    for kind in [1,2,3]:
        for ident in ids:
            for supplied_kind in [0,1,2,3]:
                for yes in [0,1]:
                    for same in [False,True]:
                        x=seed();put(x,0x5992,bytes([kind])+ident+b'\0');put(x,0x5080,(ident if same else b'1111111111111111')+b'\0')
                        e=x.copy();put(e,0x5992,bytes(18))
                        check(f'consume pending={kind}/{ident!r} kind={supplied_kind} YES={yes} same={same}',f'MOVI R1, {supplied_kind}\nMOVI R2, 0x5080\nMOVI R3, {yes}\nCALLI consume_confirmation',x,e,{0:int(not(supplied_kind==kind and yes and same))})
            x=seed();put(x,0x5080,ident+b'\0');e=x.copy();put(e,0x5992,bytes([kind])+ident+b'\0')
            check(f'arm {kind} {ident!r}',f'MOVI R1, {kind}\nMOVI R2, 0x5080\nCALLI arm_confirmation',x,e,{0:0})
    x=seed();e=x.copy();put(e,0x5992,bytes(18))
    check('clear confirmation preserves backup','CALLI clear_confirmation',x,e,{0:0})
    for n in range(9):
        x=seed();put(x,0x50C0,bytes([n]));check(f'print count {n}','CALLI print_line_count',x,x.copy(),{0:0},stdout=str(n).encode()+b'CPU halted.\n')
    for raw in [b'',b' ',b'   ',b'a',b' memo.txt ',b'a'*31,b'a'*32,b'a b',b'\ta',b'a\tb',b'\x80']:
        value=raw.strip(b' ');good=bool(value) and len(value)<=31 and value[:1].isalnum() and all(c in b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-' for c in value)
        x=seed();put(x,0x5000,raw+b'\0');e=x.copy()
        if value:
            put(e,0x5300,bytes(32))
            # Name helper may retain a validated prefix on rejection (K2 contract).
            prefix=b''
            for i,c in enumerate(value):
                if i>=31 or c not in (b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789' if i==0 else b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-'):break
                prefix+=bytes([c])
            put(e,0x5300,prefix)
        check(f'required name {raw!r}','MOVI R6, 0x5000\nCALLI prepare_required_name',x,e,{0:int(not good)})
    words=['save','load','records','backup','recover-text','recover-disk','forget','show','insert','replace','delete','help','quit']
    for operation,word in enumerate(words,1):
        for prefix in [b'',b' '*40]:
            for sep in [b'',b' ',b'   ',b'\t']:
                raw=prefix+word.encode()+sep+(b'arg' if sep else b'')
                good=sep!=b'\t'
                x=seed();put(x,0x5000,raw+b'\0');put(x,0x50C1,b'\0\0');e=x.copy()
                if sep in [b' ',b'   ']:put(e,0x5000+len(prefix)+len(word),b'\0')
                check(f'classify {word} prefix={len(prefix)} separator={sep!r}','CALLI classify_command',x,e,{0:int(not good),7:operation if good else 0})
    for raw in [b'',b'   ',b'RECORDS',b'recordsX',b'?',b'load\tname']:
        x=seed();put(x,0x5000,raw+b'\0');put(x,0x50C1,b'\0\0')
        check(f'unknown {raw!r}','CALLI classify_command',x,x.copy(),{0:1,7:0})
    for flag in [0x50C1,0x50C2]:
        x=seed();put(x,0x5000,b'load\0');put(x,0x50C1,b'\0\0');put(x,flag,b'\1')
        check(f'input rejection flag {flag:X}','CALLI classify_command',x,x.copy(),{0:1,7:0})
    # read_line consumes overflow/NUL through LF, ignores CR, stops at EOF.
    for raw,body,over,nul in [(b'\n',b'',0,0),(b'abc\r\n',b'abc',0,0),(b'x'*127+b'\n',b'x'*127,0,0),(b'x'*128+b'\n',b'x'*127,1,0),(b'a\0b\n',b'a\0b',0,1)]:
        x=seed();e=x.copy();put(e,0x50C1,bytes([over,nul]));put(e,0x5000,body+b'\0')
        check(f'read line {raw!r}','CALLI read_line',x,e,{0:0},stdin=raw)
    for raw in [b'',b'abc',b'\r',b'a\0']:
        x=seed();e=x.copy();put(e,0x50C1,b'\0\0');body=raw.replace(b'\r',b'');put(e,0x5000,body)
        if b'\0' in body:put(e,0x50C2,b'\1')
        check(f'EOF {raw!r}','CALLI read_line',x,e,stdin=raw,stdout=b'input EOF\n',eof=True)
    # Successful mutations invalidate the backup even if bytes do not change.
    x=seed();put(x,0x50C0,b'\1');put(x,0x5100,b'x\0'+bytes(510));put(x,0x5080,b'x\0'+bytes(62));e=x.copy();put(e,0x5991,b'\0')
    check('same-text replace invalidates backup','MOVI R6, 1\nMOVI R7, 1\nCALLI edit_line',x,e,{0:0})
    check('rejected edit retains backup','MOVI R6, 9\nMOVI R7, 1\nCALLI edit_line',x,x.copy(),{0:1})
    x=seed();put(x,0x5600,bytes(512));put(x,0x5800,b'\0');e=x.copy();put(e,0x5100,bytes(512));put(e,0x50C0,b'\0');put(e,0x5991,b'\0')
    check('commit invalidates backup','CALLI commit_lines',x,e,{0:0})

    # Complete management parsing consumes confirmation on every intervening input.
    management=[]
    for word,op in [('save',1),('load',2),('backup',4)]:
        for args,good,name in [(b'',word!='backup',b'lines.txt'),(b'   ',word!='backup',b'lines.txt'),(b' memo.txt  ',True,b'memo.txt'),(b' a'*1,True,b'a'),(b' a b',False,None),(b' a\tb',False,None)]:
            management.append((word.encode()+args,op,good,name,None,False))
    management += [(b'records',3,True,None,None,False),(b' records  ',3,True,None,None,False),(b'records extra',3,False,None,None,False)]
    for kind,(word,op) in enumerate([('recover-text',5),('recover-disk',6),('forget',7)],1):
        for suffix,valid in [(b'',True),(b' YES',True),(b' yes',False),(b' YES extra',False)]:
            for matches in [False,True]:
                management.append((b' '*40+word.encode()+b' '+ids[0]+suffix,op,valid and (suffix!=b' YES' or matches),None,kind,matches))
    # Unknown, empty, malformed, NUL and overflow clear pending in the same path.
    management += [(x,0,False,None,None,False) for x in [b'',b'  ',b'?',b'show',b'save\tname',b'backup']]
    for index,(raw,op,good,name,kind,matches) in enumerate(management):
        x=seed();put(x,0x5000,raw+b'\0');put(x,0x50C1,b'\0\0');put(x,0x5300,bytes(32))
        put(x,0x5992,bytes([kind or 1])+(ids[0] if matches else ids[1])+b'\0');e=x.copy();put(e,0x5992,bytes(18))
        # split_line changes the first delimiter only, after skipping leading spaces.
        start=len(raw)-len(raw.lstrip(b' '));delimiter=raw.find(b' ',start)
        if delimiter>=0:put(e,0x5000+delimiter,b'\0')
        if good:
            put(e,0x5000,bytes(192));put(e,0x5000,op.to_bytes(4,'big'))
            if kind:put(e,0x5040,ids[0]+b'\0');put(e,0x5038,int(raw.rstrip().endswith(b' YES')).to_bytes(4,'big'))
            if name:put(e,0x5300,name.ljust(32,b'\0'));put(e,0x5054,name.ljust(32,b'\0'))
        elif op in [1,2,4] and raw.endswith((b'a b',b'a\tb')):
            put(e,0x5300,b'a')
        if kind and raw.rstrip().endswith(b' YES') and not matches:
            put(e,0x5080,bytes(64));put(e,0x5080,ids[0]+b'\0');put(e,0x5094,kind.to_bytes(4,'big'));put(e,0x5098,(1).to_bytes(4,'big'))
        check(f'management {index} {raw!r} matching={matches}','CALLI prepare_management_input',x,e,{0:int(not good)})
    for flag in [0x50C1,0x50C2]:
        x=seed();put(x,0x5000,b'save\0');put(x,0x50C1,b'\0\0');put(x,flag,b'\1');e=x.copy();put(e,0x5992,bytes(18))
        check(f'management clears pending flag {flag:X}','CALLI prepare_management_input',x,e,{0:1})

LEDGER.parent.mkdir(parents=True,exist_ok=True)
LEDGER.write_text(json.dumps(ledger,ensure_ascii=False,indent=2)+'\n')
from collections import Counter
print('disk editor parts:', dict(Counter(x['group'] for x in ledger)), 'all passed; full memory/guards/SP; no storage syscalls')
