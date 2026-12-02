"""Day 49: inherit K1 edit vectors, then verify named LF round trips and failures."""
from pathlib import Path
import ast,json,struct,subprocess,sys,tempfile
VM,BINARY,ASM,HARNESS=(str(Path(p).resolve()) for p in sys.argv[1:5])
P=b'Multiline> ';Q=b'Goodbye from multiline editor\nCPU halted.\n';SF=b'Save failed.\n';LF=b'Load failed.\n';EF=b'Edit failed.\n'
DIRECTORY=object();seen=set();counts={'inherited':0,'storage':0}
def display(rows):return b''.join(str(i).encode()+b': '+r+b'\n' for i,r in enumerate(rows,1)) if rows else b'Empty buffer.\n'
def snapshot(root):return {str(p.relative_to(root)):p.read_bytes() if p.is_file() else None for p in root.rglob('*')}
def run_case(group,name,data,output,rows,initial=None,final=None,monitor=False):
 assert (group,name) not in seen;seen.add((group,name))
 initial={} if initial is None else initial;final={} if final is None else final
 baseline={'line.txt':b'old\0line\n','memo.txt':b'old memo','sub':DIRECTORY,'sub/keep':b'keep'};baseline.update(initial)
 expected=baseline.copy();expected.update(final)
 wanted={k:None if v is DIRECTORY else v for k,v in expected.items()}
 for instrument in ([False] if monitor else [False,True]):
  with tempfile.TemporaryDirectory(prefix='multiline-storage-') as directory,tempfile.TemporaryDirectory(prefix='multiline-state-') as state_dir:
   root=Path(directory);dump=Path(state_dir)/'state'
   for path,value in baseline.items():
    p=root/path
    if value is DIRECTORY:p.mkdir(parents=True,exist_ok=True)
    else:p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(value)
   command=[HARNESS,BINARY,'--session',str(dump)] if instrument else [VM] if monitor else [VM,BINARY]
   r=subprocess.run(command,input=data,cwd=root,capture_output=True,timeout=30)
   assert (r.returncode,r.stdout,r.stderr)==(0,output,b''),(group,name,instrument,r,output)
   assert snapshot(root)==wanted,(group,name,instrument,snapshot(root),wanted)
   if instrument:
    header,state=dump.read_bytes().split(b'\n',1);values=list(map(int,header.split()))
    row_bytes=b''.join(row.ljust(64,b'\0') for row in rows).ljust(512,b'\0')
    assert state[0xC1]==len(rows) and state[0x101:0x301]==row_bytes,(name,rows,state)
    assert state[0x100]==state[0x802]==0xA5,(name,'guards')
    assert values[8]==(0xFFFFC if output.endswith(b'input EOF\n') else 0x100000) and values[9]>=0xFFFF4,(name,values)
 counts[group]+=1;print(f'multiline {group}: {name} OK')

# Load existing K1 vectors without executing its runner or its old binary layout check.
# Only bare save/load cease being unknown commands; all other edit vectors are retained.
ctx={'__name__':'k1_vectors'};captured=[]
def collect(name,data,output,rows,monitor=False):
 assert name not in ctx['seen'];ctx['seen'].add(name);captured.append((name,data,output,list(rows),monitor))
for node in ast.parse(Path('tools/test-multiline-editor.py').read_text()).body:
 if isinstance(node,ast.With):break
 if isinstance(node,ast.FunctionDef) and node.name=='run_case':ctx['run_case']=collect;continue
 exec(compile(ast.Module(body=[node],type_ignores=[]),'tools/test-multiline-editor.py','exec'),ctx)
 if isinstance(node,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='HELP' for t in node.targets):
  ctx['HELP']=ctx['HELP'].replace(b'quit: quit without saving\n',b'save [name]: write lines (default: lines.txt)\nload [name]: read lines (default: lines.txt)\nquit: quit without saving\n')
assert len(captured)==282
for name,data,output,rows,monitor in captured:
 if name in ("bad command b'save'","bad command b'load'"):continue
 run_case('inherited',name,data,output,rows,monitor=monitor)
assert counts['inherited']==280

def steps(name,commands,rows,initial=None,final=None):
 data=b''.join(command+b'\n' for command,response in commands)+b'quit\n';output=P+b''.join(response+P for command,response in commands)+Q
 run_case('storage',name,data,output,rows,initial,final)
steps('empty save default',[(b'save',b'Saved.\n')],[],final={'lines.txt':b''})
steps('empty load clears live rows',[(b'insert 1 old',b''),(b'load',b'Loaded.\n'),(b'show',display([]))],[],initial={'lines.txt':b''})
steps('specified alpha and last empty round trip',[(b'insert 1 alpha',b''),(b'insert 2',b''),(b'save memo.txt',b'Saved.\n'),
 (b'replace 1 temporary',b''),(b'delete 2',b''),(b'load memo.txt',b'Loaded.\n'),(b'show',b'1: alpha\n2: \n')],[b'alpha',b''],final={'memo.txt':b'alpha\n\n'})
steps('explicit name does not become default',[(b'insert 1 A',b''),(b'save other.txt',b'Saved.\n'),(b'replace 1 B',b''),(b'save',b'Saved.\n'),
 (b'load other.txt',b'Loaded.\n'),(b'show',b'1: A\n'),(b'load',b'Loaded.\n'),(b'show',b'1: B\n')],[b'B'],final={'other.txt':b'A\n','lines.txt':b'B\n'})
for name in [b'a',b'a'*31,b'A0.z_-',b'line.txt',b'memo.txt',b'lines.txt']:
 filename=name.decode()
 steps(f'named round trip {filename}',[(b'insert 1 hello',b''),(b'save '+name,b'Saved.\n'),(b'replace 1 changed',b''),
       (b'load '+name,b'Loaded.\n'),(b'show',b'1: hello\n')],[b'hello'],final={filename:b'hello\n'})
valid=[([],b''),([b''],b'\n'),([b'',b''],b'\n\n'),([b'alpha',b''],b'alpha\n\n'),([b'x'*63]*8,(b'x'*63+b'\n')*8),
 ([b'x'*63]*7+[b'y'*62],(b'x'*63+b'\n')*7+b'y'*62+b'\n'),([b' \t\x01\x7f\x80\xff"\\ '],b' \t\x01\x7f\x80\xff"\\ \n')]
for i,(rows,raw) in enumerate(valid):
 steps(f'valid load {i} bytes={len(raw)}',[(b'insert 1 old',b''),(b'load',b'Loaded.\n'),(b'show',display(rows)),(b'save copy.txt',b'Saved.\n')],rows,
       initial={'lines.txt':raw},final={'copy.txt':raw})
invalid=[b'abc',b'a\nb',b'a\r\n',b'\r',b'a\0b\n',b'\n\0',b'\n'*9,b'\n'*8+b'a\n',b'x'*64+b'\n',b'x'*512,b'x'*513,
         (b'x'*63+b'\n')*8+b'\n',b'a'*4096]
for i,raw in enumerate(invalid):
 steps(f'invalid load {i} bytes={len(raw)}',[(b'insert 1 keep',b''),(b'insert 2',b''),(b'load',LF),(b'show',b'1: keep\n2: \n'),
       (b'save copy.txt',b'Saved.\n')],[b'keep',b''],initial={'lines.txt':raw},final={'copy.txt':b'keep\n\n'})
steps('missing load preserves then editing continues',[(b'insert 1 keep',b''),(b'load',LF),(b'replace 1 next',b''),(b'show',b'1: next\n')],[b'next'])
for op in (b'save',b'load'):
 for name in [b'a'*32,b'a'*100,b'../memo.txt',b'.hidden',b'a/b',b'a\\b',b'a b',b'a\tb',b'"memo.txt"',b'\x80',b'a\xff']:
  steps(f'bad name {op!r} {name[:35]!r}/{len(name)}',[(b'insert 1 keep',b''),(op+b' '+name,SF if op==b'save' else LF),
       (b'show',b'1: keep\n')],[b'keep'])
 for length in (126,127,128,4096):
  line=b' '*(length-len(op)-len(b' memo.txt'))+op+b' memo.txt';good=length<=127
  steps(f'whole input {op!r} length {length}',[(b'insert 1 keep',b''),(line,(b'Saved.\n' if op==b'save' else b'Loaded.\n') if good else EF),
       (b'show',b'1: restored\n' if good and op==b'load' else b'1: keep\n')],
       [b'restored'] if good and op==b'load' else [b'keep'],initial={'memo.txt':b'restored\n'},final={'memo.txt':b'keep\n'} if good and op==b'save' else {})
 for position in (0,1,63,126,127,128):
  line=b' '*position+op+b' memo.txt\0'
  steps(f'NUL {op!r} position {position}',[(b'insert 1 keep',b''),(line,EF),(b'show',b'1: keep\n')],[b'keep'])
 for name in [b'a',b'lines.txt']:
  steps(f'directory failure {op!r} {name!r}',[(b'insert 1 keep',b''),(op+b' '+name,SF if op==b'save' else LF),(b'show',b'1: keep\n')],
       [b'keep'],initial={name.decode():DIRECTORY})
 steps(f'name spaces {op!r}',[(b'insert 1 keep',b''),(b'  '+op+b'   memo.txt   ',b'Saved.\n' if op==b'save' else b'Loaded.\n')],
       [b'keep'] if op==b'save' else [b'other'],initial={'memo.txt':b'other\n'},final={'memo.txt':b'keep\n'} if op==b'save' else {})
 steps(f'bare name spaces {op!r}',[(b'insert 1 keep',b''),(op+b'   ',b'Saved.\n' if op==b'save' else b'Loaded.\n')],
       [b'keep'] if op==b'save' else [b'other'],initial={'lines.txt':b'other\n'},final={'lines.txt':b'keep\n'} if op==b'save' else {})
for command in (b'savex a',b'loadx a',b'save\tmemo.txt',b'load\tmemo.txt'):
 steps(f'unknown token {command!r}',[(command,b'Unknown command\n')],[])
for pending in (b'save',b'load',b'save memo.txt',b'load memo.txt',b'save memo.txt\0',b' '*128+b'save'):
 run_case('storage',f'EOF no file operation {pending[:30]!r}/{len(pending)}',b'insert 1 keep\n'+pending,P+P+b'input EOF\n',[b'keep'])
steps('quit without save',[(b'insert 1 lost',b'')],[b'lost'])
steps('no auto load',[(b'show',display([]))],[],initial={'lines.txt':b'existing\n'})
steps('CR ignored in name',[(b'insert 1 keep',b''),(b'sa\rve me\rmo.txt\r',b'Saved.\n')],[b'keep'],final={'memo.txt':b'keep\n'})
maxrows=[bytes([65+i])*63 for i in range(8)];maxraw=b''.join(r+b'\n' for r in maxrows)
steps('maximum save 512 bytes',[(b'insert '+str(i+1).encode()+b' '+r,b'') for i,r in enumerate(maxrows)]+[(b'save',b'Saved.\n')],maxrows,final={'lines.txt':maxraw})
steps('100 round trips with stale transfer tails',[(c,r) for _ in range(100) for c,r in [
 (b'load long.txt',b'Loaded.\n'),(b'load short.txt',b'Loaded.\n'),(b'show',b'1: z\n'),(b'save',b'Saved.\n')]],
 [b'z'],initial={'long.txt':maxraw,'short.txt':b'z\n'},final={'lines.txt':b'z\n'})
welcome=b'Welcome to Handmade VM\n>';end=b'>Goodbye from Handmade VM\n'
input_data=BINARY.encode()+b'\ninsert 1 alpha\ninsert 2\nsave\nquit\n'+BINARY.encode()+b'\nshow\nload\nshow\nquit\nquit\n'
wanted=welcome+P*3+b'Saved.\n'+P+Q+b'>'+P+b'Empty buffer.\n'+P+b'Loaded.\n'+P+b'1: alpha\n2: \n'+P+Q+end
run_case('storage','monitor save restart explicit load',input_data,wanted,[b'alpha',b''],final={'lines.txt':b'alpha\n\n'},monitor=True)
# Rebuild independently and check complete data table and syscall set.
with tempfile.TemporaryDirectory(prefix='stored-layout-') as directory:
 rebuilt=Path(directory)/'rebuilt.bin';r=subprocess.run([ASM,str(Path(BINARY).with_suffix('.asm')),str(rebuilt)],capture_output=True)
 assert (r.returncode,r.stderr)==(0,b''),r
 blob=Path(BINARY).read_bytes();assert blob==rebuilt.read_bytes() and len(blob)<=0x2000
 code_size=blob.index(P+b'\0');assert code_size%4==0
 strings=[P,ctx['HELP'][:ctx['HELP'].index(b'replace n')],ctx['HELP'][ctx['HELP'].index(b'replace n'):],Q[:-len(b'CPU halted.\n')],EF,b'Unknown command\n',b'Empty buffer.\n',
          b'insert',b'replace',b'delete',b'show',b'help',b'quit',b'lines.txt',b'save',b'load',b'Saved.\n',b'Loaded.\n',SF,LF]
 assert blob[code_size:]==b''.join(s+b'\0' for s in strings)
 instructions=struct.unpack('>'+str(code_size//4)+'I',blob[:code_size]);assert {v&0xFFFFF for v in instructions if v>>20==0x600}=={1,2,3,12,13}
 print(f'stored multiline layout: {code_size//4} instructions / {code_size} code bytes + {len(strings)} strings / {len(blob)-code_size} data bytes = {len(blob)} bytes <= 0x2000; reassembly equality OK')
for group,count in counts.items():print(f'multiline I/O {group}: {count} cases passed')
print(f'multiline I/O total: {sum(counts.values())} cases passed; unique names; files/live rows/guards/stack checked')
