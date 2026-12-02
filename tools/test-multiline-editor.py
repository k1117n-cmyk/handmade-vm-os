"""Day 48 I/O and instrumented state checks; literal outputs and Python list oracle."""
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile

VM, BINARY, ASM, HARNESS = (str(Path(p).resolve()) for p in sys.argv[1:5])
P = b'Multiline> '
Q = b'Goodbye from multiline editor\nCPU halted.\n'
FAIL = b'Edit failed.\n'
UNKNOWN = b'Unknown command\n'
HELP = (b'Commands:\nhelp: show help\nshow [n]: print all lines or one line\n'
        b'insert n [text]: insert before n (end: count+1)\n'
        b'replace n [text]: replace line n\ndelete n: delete line n\nquit: quit without saving\n')
seen = set()


def display(rows):
    return b''.join(str(i).encode()+b': '+row+b'\n' for i,row in enumerate(rows,1)) if rows else b'Empty buffer.\n'


def tree(root):
    return {str(p.relative_to(root)): p.read_bytes() if p.is_file() else None for p in root.rglob('*')}


def run_case(name, data, output, rows, monitor=False):
    assert name not in seen, name
    seen.add(name)
    with tempfile.TemporaryDirectory(prefix='multiline-io-') as directory:
        root=Path(directory); (root/'sub').mkdir()
        (root/'line.txt').write_bytes(b'old\0line\n'); (root/'memo.txt').write_bytes(b'old memo')
        (root/'sub'/'keep').write_bytes(b'keep')
        before=tree(root)
        r=subprocess.run([VM] if monitor else [VM,BINARY],input=data,cwd=root,capture_output=True,timeout=20)
        assert (r.returncode,r.stdout,r.stderr)==(0,output,b''),(name,r,output)
        assert tree(root)==before,(name,'files changed')
        if not monitor:
            # Keep the harness dump outside the filesystem whose preservation we check.
            with tempfile.TemporaryDirectory(prefix='multiline-state-') as state_dir:
                dump=Path(state_dir)/'state'
                r=subprocess.run([HARNESS,BINARY,'--session',str(dump)],input=data,cwd=root,capture_output=True,timeout=20)
                assert (r.returncode,r.stdout,r.stderr)==(0,output,b''),(name,'instrumented',r,output)
                header,state=dump.read_bytes().split(b'\n',1); values=list(map(int,header.split()))
                expected=b''.join(row.ljust(64,b'\0') for row in rows).ljust(512,b'\0')
                assert state[0xC1]==len(rows) and state[0x101:0x301]==expected,(name,rows,state)
                assert state[0x100]==state[0x301]==0xA5,(name,'guards')
                expected_sp=0xFFFFC if output.endswith(b'input EOF\n') else 0x100000
                assert values[8]==expected_sp and values[9]>=0xFFFF8,(name,'stack',values)
            assert tree(root)==before,(name,'instrumented files changed')
    print(f'multiline I/O: {name} OK')


def steps(name, commands, rows):
    data=b''.join(command+b'\n' for command,response in commands)+b'quit\n'
    output=P+b''.join(response+P for command,response in commands)+Q
    run_case(name,data,output,rows)


steps('initial empty',[(b'show',display([]))],[])
steps('help',[(b'help',HELP)],[])
steps('specified operation example',[(b'insert 1 alpha',b''),(b'insert 2 gamma',b''),(b'insert 2 beta',b''),
      (b'show',b'1: alpha\n2: beta\n3: gamma\n'),(b'replace 2 B',b''),(b'insert 4',b''),
      (b'show 4',b'4: \n'),(b'delete 1',b''),(b'show',b'1: B\n2: gamma\n3: \n')],[b'B',b'gamma',b''])
steps('empty row and empty document',[(b'insert 1',b''),(b'show',b'1: \n'),(b'replace 1 ',b''),
      (b'show',b'1: \n'),(b'delete 1',b''),(b'show',display([]))],[])
steps('prefix middle suffix shifts',[(b'insert 1 B',b''),(b'insert 1 A',b''),(b'insert 3 D',b''),
      (b'insert 3 C',b''),(b'show',b'1: A\n2: B\n3: C\n4: D\n'),(b'delete 2',b''),
      (b'delete 3',b''),(b'delete 1',b''),(b'show',b'1: C\n')],[b'C'])
steps('shorter and empty replacement',[(b'insert 1 '+b'x'*63,b''),(b'replace 1 z',b''),
      (b'show',b'1: z\n'),(b'replace 1',b''),(b'show',b'1: \n')],[b''])
for length in (0,1,62,63,64,65,127,128,4096):
    body=b'x'*length; good=length<=63
    steps(f'insert body length {length}',[(b'insert 1 '+body,b'' if good else FAIL),(b'show',display([body] if good else []))],[body] if good else [])
    steps(f'replace body length {length}',[(b'insert 1 keep',b''),(b'replace 1 '+body,b'' if good else FAIL),
          (b'show',display([body] if good else [b'keep']))],[body] if good else [b'keep'])
for count in (0,1,7,8):
    rows=[bytes([65+i])*63 for i in range(count)]
    setup=[(b'insert '+str(i+1).encode()+b' '+row,b'') for i,row in enumerate(rows)]
    for token in (b'',b'0',b'1',str(count).encode(),str(count+1).encode(),b'8',b'9',b'10',b'01',b'-1',b'+1',b'1x',b'1\t'):
        for command in (b'insert',b'replace',b'delete',b'show'):
            # The tuple's unique identity includes token; duplicate tokens from count are deduplicated.
            name=f'number count={count} command={command!r} token={token!r}'
            if name in seen: continue
            n=int(token) if token in tuple(bytes([c]) for c in range(49,58)) else 0
            current=rows.copy()
            if command==b'insert':
                good=1<=n<=count+1 and count<8
                response=b'' if good else FAIL
                if good: current.insert(n-1,b'')
            elif command==b'replace':
                good=1<=n<=count; response=b'' if good else FAIL
                if good: current[n-1]=b''
            elif command==b'delete':
                good=1<=n<=count; response=b'' if good else FAIL
                if good: del current[n-1]
            else:
                response=display(rows) if token==b'' else (str(n).encode()+b': '+rows[n-1]+b'\n' if 1<=n<=count else FAIL)
            steps(name,setup+[(command+b' '+token,response),(b'show',display(current))],current)
for body in (b'  a  ',b'\ttext\t',b'"quote" \\tail', '日本語'.encode(),b'\x01\x7f\x80\xff'):
    steps(f'body bytes {body!r}',[(b'  insert   1 '+body,b''),(b'  show   1  ',b'1: '+body+b'\n'),(b'show',display([body]))],[body])
for command in (b'help x',b'quit x',b'delete 1 x',b'show 1 x',b'insert',b'replace',b'delete',b'show\t1',
                b'',b'   ',b'save',b'load',b'set a',b'insertx 1 a',b'HELP',b'insert\t1 a'):
    token=command.split(b' ',1)[0]
    response=FAIL if token in (b'help',b'quit',b'insert',b'replace',b'delete') or command==b'show 1 x' else UNKNOWN
    steps(f'bad command {command!r}',[(b'insert 1 keep',b''),(command,response),(b'show',b'1: keep\n')],[b'keep'])
for length in (126,127,128,4096):
    for command in (b'insert 1 a',b'replace 1 b',b'delete 1',b'show',b'help',b'quit',b'unknown'):
        line=b' '*(length-len(command))+command
        name=f'whole input {length} {command!r}'
        if length>127:
            steps(name,[(b'insert 1 keep',b''),(line,FAIL),(b'show',b'1: keep\n')],[b'keep'])
        elif command==b'quit':
            run_case(name,line+b'\n',P+Q,[])
        elif command==b'insert 1 a': steps(name,[(line,b''),(b'show',b'1: a\n')],[b'a'])
        elif command==b'replace 1 b': steps(name,[(b'insert 1 keep',b''),(line,b''),(b'show',b'1: b\n')],[b'b'])
        elif command==b'delete 1': steps(name,[(b'insert 1 keep',b''),(line,b''),(b'show',display([]))],[])
        else: steps(name,[(line,HELP if command==b'help' else display([]) if command==b'show' else UNKNOWN)],[])
for offset in (0,1,8,63,126,127,128,4096):
    line=b' '*offset+b'\0quit'
    steps(f'NUL position {offset}',[(b'insert 1 keep',b''),(line,FAIL),(b'show',b'1: keep\n'),(b'help',HELP)],[b'keep'])
for line in (b'insert 1 a\0b',b'quit\0',b'unknown\0',b'replace 1\0x',b'delete 1\0x'):
    steps(f'NUL token/body {line!r}',[(b'insert 1 keep',b''),(line,FAIL),(b'show',b'1: keep\n')],[b'keep'])
steps('CRLF and inline CR',[(b'\rinsert\r 1 a\rb\r',b''),(b'show\r',b'1: ab\n')],[b'ab'])
for pending in (b'',b'insert 1 lost',b'replace 1 lost',b'delete 1',b'quit',b' '*128,b'insert 1 a\0b'):
    run_case(f'EOF pending {pending[:30]!r}/{len(pending)}',b'insert 1 keep\n'+pending,P+P+b'input EOF\n',[b'keep'])
steps('all eight maximum lines and overflow',[(b'insert '+str(i).encode()+b' '+bytes([64+i])*63,b'') for i in range(1,9)]+
      [(b'insert 1 ninth',FAIL),(b'insert 9 ninth',FAIL),(b'show',display([bytes([65+i])*63 for i in range(8)]))],
      [bytes([65+i])*63 for i in range(8)])
steps('1000 cycles no leaked count or stack',[(c,r) for _ in range(1000) for c,r in [(b'insert 1 a',b''),(b'delete 1',b'')]]+[(b'show',display([]))],[])
# Deterministic valid operation sequences; list slicing is independent of slot shifting.
rng=random.Random(48); rows=[]; commands=[]
for index in range(250):
    op=rng.choice(['insert','replace','delete','show'])
    if not rows: op='insert'
    if len(rows)==8 and op=='insert': op='delete'
    n=rng.randrange(1,len(rows)+2 if op=='insert' else len(rows)+1)
    body=rng.choice([b'',b' x ',b'z'*63,bytes([65+index%26])])
    cmd=op.encode()+b' '+str(n).encode()
    if op=='insert': cmd+=b' '+body; rows.insert(n-1,body); response=b''
    elif op=='replace': cmd+=b' '+body; rows[n-1]=body; response=b''
    elif op=='delete': del rows[n-1]; response=b''
    else: response=str(n).encode()+b': '+rows[n-1]+b'\n'
    commands.extend([(cmd,response),(b'show',display(rows))])
steps('250 mixed operations checked after every step',commands,rows)
welcome=b'Welcome to Handmade VM\n>'
monitor_end=b'>Goodbye from Handmade VM\n'
run_case('monitor return and fresh restart',BINARY.encode()+b'\ninsert 1 lost\nquit\n'+BINARY.encode()+b'\nshow\nquit\nquit\n',
         welcome+P+P+Q+b'>'+P+display([])+P+Q+monitor_end,[],True)
with tempfile.TemporaryDirectory(prefix='multiline-layout-') as directory:
    rebuilt=Path(directory)/'rebuilt.bin'
    r=subprocess.run([ASM,str(Path(BINARY).with_suffix('.asm')),str(rebuilt)],capture_output=True,timeout=10)
    assert (r.returncode,r.stderr)==(0,b''),r
    blob=Path(BINARY).read_bytes(); assert rebuilt.read_bytes()==blob
    strings=[P,HELP[:HELP.index(b'replace n')],HELP[HELP.index(b'replace n'):],Q[:-len(b'CPU halted.\n')],FAIL,UNKNOWN,b'Empty buffer.\n',
             b'insert',b'replace',b'delete',b'show',b'help',b'quit']
    data=b''.join(s+b'\0' for s in strings); assert blob.endswith(data)
    code_size=len(blob)-len(data); assert code_size%4==0 and len(blob)<=0x2000
    instructions=struct.unpack('>'+str(code_size//4)+'I',blob[:code_size])
    assert {inst&0xFFFFF for inst in instructions if inst>>20==0x600}=={1,2,3}
    print(f'multiline layout: {code_size//4} instructions / {code_size} code bytes + {len(strings)} strings / {len(data)} data bytes = {len(blob)} bytes <= 0x2000; reassembly equality OK')
print(f'multiline I/O: {len(seen)} cases passed; unique names; stdout/stderr/exit/files/state/stack checked')
