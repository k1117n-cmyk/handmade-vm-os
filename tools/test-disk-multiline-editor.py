"""Interactive Day 53 product: literal UI, independent media/records, live sessions.
Inherited K1 inputs/expectations are retained except help output uses D4-B; all runs use isolated cwd.
"""
from pathlib import Path
import ast, hashlib, json, os, re, subprocess, sys, tempfile, zlib
VM,BINARY,ASM,HARNESS,NATIVE,EXPAND=(str(Path(p).resolve()) for p in sys.argv[1:7])
LEDGER=Path(sys.argv[7]); ROOT=Path(__file__).resolve().parents[1]
P=b'Multiline> '; Q=b'Goodbye from multiline editor\nCPU halted.\n'; EF=b'Edit failed.\n'
ID='0011223344556677';NEW='1020304050607080'
EMPTY=b'HVFS'+bytes([1,9,16,8])+bytes(8184)
HELP=(b'Commands:\nhelp: show help\nshow [n]: print all lines or one line\n'
 b'insert n [text]: insert before n (end: count+1)\nreplace n [text]: replace line n\ndelete n: delete line n\n'
 b'save [name]: write lines (default: lines.txt)\nload [name]: read lines (default: lines.txt)\n'
 b'records: list recovery records and compare disk\nbackup name: back up current text\n'
 b'recover-text id [YES]: recover text from record\nrecover-disk id [YES]: restore disk from before record\n'
 b'forget id [YES]: delete recovery record\nquit: quit without saving\n')
ledger=[]; executions=[]; edges=set(); minimum=0x100000
r=subprocess.run([EXPAND,str(Path(BINARY).with_suffix('.asm'))],capture_output=True)
assert (r.returncode,r.stderr)==(0,b'')
labels={};pc=0;instructions=[];strings=[];padding=0
for raw in r.stdout.decode().splitlines():
 line=raw.split(';',1)[0].strip();m=re.match(r'^(\w+):\s*(.*)',line)
 if m:assert m[1] not in labels;labels[m[1]]=pc;line=m[2]
 if not line:continue
 if line.startswith('.string '):
  value=ast.literal_eval(line.split(None,1)[1]).encode()+b'\0';strings.append(value);pc+=len(value)
 elif line.startswith('.align '):
  pad=(-pc)%int(line.split()[1]);padding+=pad;pc+=pad
 else:assert pc%4==0;instructions.append((pc,line));pc+=4
blob=Path(BINARY).read_bytes()
assert pc==len(blob)<=0x5000 and len(labels)<=1024
calls={};syscalls=set()
for a,line in instructions:
 word=int.from_bytes(blob[a:a+4],'big')
 if line.startswith('CALLI '):assert word&0xfffff==labels[line.split()[1]];calls[a]=word&0xfffff
 if line.startswith('SYSCALL '):syscalls.add(word&0xfffff)
 assert word>>28!=7
assert syscalls=={1,2,3,14,15,16}
SYMBOLS=['command_loop','initialize_editor','read_line','clear_confirmation','split_line','compare_command','prepare_management_input','edit_line','encode_lines','decode_lines','commit_lines','fs_put','fs_get','fs_mount','arm_confirmation','storage_matches_command','recovery_matches_command','recovery_compare_protection','recovery_print_record','recovery_print_confirmation']
def image(entries):
 out=bytearray(EMPTY)
 for slot,(name,payload) in enumerate(entries):
  assert len(payload)<=512
  out[512+slot*64:576+slot*64]=b'\1'+name.ljust(32,b'\0')+len(payload).to_bytes(2,'big')+bytes(29)
  out[1024+slot*512:1536+slot*512]=payload.ljust(512,b'\0')
 return bytes(out)
def record(kind,payload,ident=ID,name=b'memo.txt'):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=kind;h[12:20]=bytes.fromhex(ident);h[20:24]=len(payload).to_bytes(4,'big');h[24]=len(name);h[25:25+len(name)]=name
 h[56:60]=zlib.crc32(h+payload).to_bytes(4,'big');return bytes(h)+payload
def rp(kind,ident=ID,temp=False):return f'.vm-recovery/{ident}/'+('.' if temp else '')+['','body.rec','before.rec','after.rec'][kind]+('.tmp' if temp else '')
def records(payload,before=None,after=None,ident=NEW,name=b'memo.txt'):
 out={'.vm-recovery':None,f'.vm-recovery/{ident}':None,rp(1,ident):record(1,payload,ident,name)}
 if before is not None:out[rp(2,ident)]=record(2,before,ident,name)
 if after is not None:out[rp(3,ident)]=record(3,after,ident,name)
 return out
BASE={'sentinel.txt':b'keep\0\xff','memo.txt':b'host fallback forbidden','lines.txt':b'host lines','sub':None,'sub/keep':b'keep'}
def tree(root):return {str(p.relative_to(root)):None if p.is_dir() else p.read_bytes() for p in root.rglob('*')}
def write(root,files):
 for name,data in files.items():
  p=root/name
  if data is None:p.mkdir(parents=True,exist_ok=True)
  else:p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data)
def display(rows):return b''.join(str(i).encode()+b': '+r+b'\n' for i,r in enumerate(rows,1)) if rows else b'Empty buffer.\n'
def notice(op='save',ident=NEW,result=0,state='valid',cleanup=''):
 first={'save':['Saved.','Save failed.','Save uncertain.'],'backup':['Text backed up.','Backup failed.','Backup uncertain.']}[op][0 if result==0 else 2 if result==8 else 1]
 return (first+'\nRecovery ID: '+(ident or 'none')+'\nText record: '+state+'\n'+cleanup+('Use records to inspect.\n' if result==8 else '')+(f'Use recover-text {ident} to review text recovery.\n' if state=='valid' else '')).encode()
def listing(ident=ID,name='memo.txt',text='valid',before='missing',after='missing',match='unavailable',cleanup='none',names='unknown'):
 return (f'{ident} name={name} text={text} before={before} after={after}\ndisk={match} cleanup={cleanup} partial=unreported names={names}\n').encode()
def query(op='recover-text',ident=ID,lines=0,protection='empty',item=None):
 out=f'Confirm: {op} {ident}\n'.encode()+(item if item is not None else listing(ident))
 if op=='recover-text':out+=f'Text name: memo.txt\nCurrent lines: {lines}\nText protection: {protection}\n'.encode()
 if op=='forget':out+=b"Delete this ID's known records and temporary disk image.\nCurrent text and disk will be kept.\n"
 return out+f'To confirm: {op} {ident} YES\n'.encode()

def session(root,data,output,rows,expected,*,instrument=True,native=True,fault=None,snapcheck=None):
 global minimum
 with tempfile.TemporaryDirectory(prefix='disk-editor-state-') as temp:
  temp=Path(temp);state=temp/'state';trace=temp/'trace';layout=temp/'symbols'
  layout.write_text(' '.join(str(labels[k]) for k in SYMBOLS)+'\n')
  env={k:v for k,v in os.environ.items() if not k.startswith('RH_')}
  env['RH_RANDOM_ID']=NEW
  if fault:env.update(fault)
  cmd=[NATIVE if native else HARNESS,BINARY,str(state),str(trace),str(layout)] if instrument else [VM,BINARY]
  r=subprocess.run(cmd,input=data,cwd=root,env=env,capture_output=True,timeout=90)
  assert (r.returncode,r.stdout,r.stderr)==(0,output,b''),(cmd,r,output)
  executions.append({'command':cmd,'input_hex':data.hex(),'stdout':r.stdout.decode('latin1'),'stderr':r.stderr.decode(),'exit':r.returncode,'fault':fault,'files':{k:None if v is None else hashlib.sha256(v).hexdigest() for k,v in tree(root).items()}})
  assert tree(root)==expected,('tree mismatch',set(tree(root))^set(expected),[(k,len(v or b''),len(expected.get(k) or b'')) for k,v in tree(root).items() if v!=expected.get(k)])
  if instrument:
   raw=state.read_bytes();assert len(raw)%0x1800==0
   snapshots=[raw[i:i+0x1800] for i in range(0,len(raw),0x1800)];last=snapshots[-1]
   assert last[0xc0]==len(rows) and last[0x100:0x300]==b''.join(r.ljust(64,b'\0') for r in rows).ljust(512,b'\0')
   assert snapshots[0][0xc0]==0 and snapshots[0][0x991:0x9a4]==bytes(19)
   text=trace.read_text();executions[-1]['trace']=text;executions[-1]['snapshots_sha256']=hashlib.sha256(raw).hexdigest();match=re.search(r'END SP=([A-F0-9]+) minSP=([A-F0-9]+)',text);assert match
   assert int(match[1],16)==(0xffffc if output.endswith(b'input EOF\n') else 0x100000)
   minimum=min(minimum,int(match[2],16))
   edges.update(tuple(int(x,16) for x in m) for m in re.findall(r'CALL ([A-F0-9]+) ([A-F0-9]+)',text))
   if snapcheck:snapcheck(snapshots,text)
   return snapshots,text

def case(name,commands,rows=(),*,initial=None,changes=None,removed=(),media=EMPTY,fault=None,native=False,snapcheck=None):
 assert name not in [x['case'] for x in ledger]
 fixtures=BASE|({'disk.img':media} if media is not None else {})|(initial or {})
 data=b''.join(c+b'\n' for c,o in commands)+b'quit\n';output=P+b''.join(o+P for c,o in commands)+Q
 expected=fixtures|(changes or {})
 for k in removed:del expected[k]
 for mode in (['native','product'] if native else ['fault-boundary']):
  with tempfile.TemporaryDirectory(prefix='disk-editor-session-') as tmp:
   root=Path(tmp);write(root,fixtures)
   session(root,data,output,rows,expected,instrument=mode!='product',native=native,fault=fault,snapcheck=snapcheck)
 ledger.append({'group':'interactive','case':name,'modes':['native','product'] if native else ['fault-boundary']})
 print('disk editor interactive: '+name+' OK')

# Preserve all 280 applicable K1 vectors, including monitor and EOF input cases.
ctx={'__name__':'k1_vectors'};captured=[]
def collect(name,data,output,rows,monitor=False):
 assert name not in ctx['seen'];ctx['seen'].add(name);captured.append((name,data,output,list(rows),monitor))
for node in ast.parse((ROOT/'tools/test-multiline-editor.py').read_text()).body:
 if isinstance(node,ast.With):break
 if isinstance(node,ast.FunctionDef) and node.name=='run_case':ctx['run_case']=collect;continue
 exec(compile(ast.Module(body=[node],type_ignores=[]),'tools/test-multiline-editor.py','exec'),ctx)
 if isinstance(node,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='HELP' for t in node.targets):ctx['HELP']=HELP
assert len(captured)==282
for name,data,output,rows,monitor in captured:
 if name in ("bad command b'save'","bad command b'load'"):continue
 with tempfile.TemporaryDirectory(prefix='disk-editor-inherited-') as tmp:
  root=Path(tmp);write(root,BASE)
  if monitor:
   r=subprocess.run([VM],input=data,cwd=root,capture_output=True,timeout=30)
   assert (r.returncode,r.stdout,r.stderr)==(0,output,b'') and tree(root)==BASE,(name,r)
  else:
   session(root,data,output,rows,BASE,native=True)
   session(root,data,output,rows,BASE,instrument=False)
 ledger.append({'group':'inherited-K1','case':name,'source':'tools/test-multiline-editor.py'})
 print('disk editor inherited: '+name+' OK')

case('help all recovery commands',[(b'help',HELP)],native=True)
for shape in [[],[b''],[b'alpha',b''],[b'x'*63]*8,[b'x'*63]*3+[b'y'*62]]:
 payload=b''.join(r+b'\n' for r in shape);after=image([(b'memo.txt',payload)])
 commands=[(b'insert '+str(i+1).encode()+b' '+row,b'') for i,row in enumerate(shape)]
 commands += [(b'save memo.txt',notice()),(b'load memo.txt',b'Loaded.\n'),(b'show',display(shape))]
 case('save load shape '+str(len(payload)),commands,shape,changes={'disk.img':after}|records(payload,EMPTY,after))
 case('native load shape '+str(len(payload)),[(b'load memo.txt',b'Loaded.\n'),(b'show',display(shape))],shape,media=after,native=True)
# Full normal-OS save with real random ID: validate the ID, then independent record bytes.
with tempfile.TemporaryDirectory(prefix='disk-editor-real-save-') as tmp:
 root=Path(tmp);write(root,BASE|{'disk.img':EMPTY})
 r=subprocess.run([VM,BINARY],input=b'insert 1 real\nsave memo.txt\nquit\n',cwd=root,capture_output=True)
 assert (r.returncode,r.stderr)==(0,b'')
 ids=re.findall(rb'Recovery ID: ([0-9a-f]{16})\n',r.stdout);assert len(ids)==1
 ident=ids[0].decode();after=image([(b'memo.txt',b'real\n')]);expected=BASE|{'disk.img':after}|records(b'real\n',EMPTY,after,ident)
 assert r.stdout==P+P+notice(ident=ident)+P+Q and tree(root)==expected
 # New instrumented process starts empty and explicit load reads the saved media.
 session(root,b'show\nload memo.txt\nshow\nquit\n',P+display([])+P+b'Loaded.\n'+P+display([b'real'])+P+Q,[b'real'],expected)
 # monitor starts two fresh VMs, restores only by explicit load, returns after quit.
 welcome=b'Welcome to Handmade VM\n>';data=BINARY.encode()+b'\nshow\nload memo.txt\nshow\nquit\n'+BINARY.encode()+b'\nshow\nquit\nquit\n'
 output=welcome+P+display([])+P+b'Loaded.\n'+P+display([b'real'])+P+Q+b'>'+P+display([])+P+Q+b'>Goodbye from Handmade VM\n'
 r=subprocess.run([VM],input=data,cwd=root,capture_output=True)
 assert (r.returncode,r.stdout,r.stderr)==(0,output,b'') and tree(root)==expected
ledger.append({'group':'interactive','case':'real random save direct restart monitor restart','modes':['product','native','monitor']})
for payload in [b'x',b'a\0\n',b'a\r\n',b'x'*64+b'\n',b'\n'*9,b'x'*512]:
 case('invalid LF '+repr(payload),[(b'insert 1 keep',b''),(b'load memo.txt',b'Load failed.\n'),(b'show',display([b'keep']))],[b'keep'],media=image([(b'memo.txt',payload)]),native=True)
for media in [None,b'',bytes(8191),bytes(8193),bytes(8192)]:
 case('invalid media '+str(None if media is None else len(media)),[(b'insert 1 keep',b''),(b'load memo.txt',b'Load failed.\n'),(b'show',display([b'keep']))],[b'keep'],media=media,native=True)
case('default and spaced names',[(b'  save    ',notice()),(b' load  ',b'Loaded.\n')],changes={'disk.img':image([(b'lines.txt',b'')])}|records(b'',EMPTY,image([(b'lines.txt',b'')]),name=b'lines.txt'))
for command,out in [(b'save ../bad',b'Save failed.\n'),(b'backup',b'Backup failed.\n'),(b'records extra',b'Records failed.\n'),(b'recover-text '+ID.encode()+b' yes',b'Recover text failed.\n'),(b'save\tfoo',b'Unknown command\n')]:
 case('reject '+repr(command),[(command,out)],native=True)
# Live confirmation consumption, rather than a seeded continuation process.
body=records(b'new\n',ident=ID)
case('text query YES same session',[(f'recover-text {ID}'.encode(),query()),(f'recover-text {ID} YES'.encode(),b'Text recovered.\n'),(b'show',display([b'new']))],[b'new'],initial=body,native=True)
for interrupt,out in [(b'',b'Unknown command\n'),(b' ',b'Unknown command\n'),(b'help',HELP),(b'show',display([])),(b'insert 0',EF),(b'unknown',b'Unknown command\n'),(b'x'*128,EF),(b'bad\0x',EF),(b'load absent',b'Load failed.\n')]:
 case('confirmation consumed by '+repr(interrupt),[(f'recover-text {ID}'.encode(),query()),(interrupt,out),(f'recover-text {ID} YES'.encode(),b'Recover text failed.\n')],initial=body,native=True)
case('confirm not retained on restart',[(f'recover-text {ID} YES'.encode(),b'Recover text failed.\n')],initial=body,native=True)
case('backup protection then recover',[(b'insert 1 old',b''),(b'backup old.txt',notice('backup')),(f'recover-text {ID}'.encode(),query(lines=1,protection='backed-up')),(f'recover-text {ID} YES'.encode(),b'Text recovered.\n'),(b'show',display([b'new']))],[b'new'],initial=body,changes=records(b'old\n',name=b'old.txt'))
for edit,response,newrows in [(b'replace 1 changed',b'',[b'changed']),(b'delete 1',b'',[]),(b'insert 0',EF,[b'old'])]:
 def verify(snaps,trace,good=response==b''):
  # after backup: flag valid; successful edit invalidates it, rejected edit retains it.
  assert snaps[2][0x991]==1 and snaps[3][0x991]==(0 if good else 1)
 case('backup association '+repr(edit),[(b'insert 1 old',b''),(b'backup old.txt',notice('backup')),(edit,response)],newrows,changes=records(b'old\n',name=b'old.txt'),snapcheck=verify)
case('records no auto selection',[(b'records',b'Recovery records:\n'+listing()+b'Records listed.\n')],initial=body,native=True)
case('forget confirmed',[(f'forget {ID}'.encode(),query('forget')),(f'forget {ID} YES'.encode(),b'Record forgotten.\n'),(b'records',b'Recovery records:\nNone.\nRecords listed.\n')],initial=body,removed=[rp(1),f'.vm-recovery/{ID}'],native=True)
for current in [EMPTY,None]:
 source=image([(b'older.txt',b'old\n')]);item=listing(text='missing',before='valid',match='missing' if current is None else 'different')
 dq=f'Confirm: recover-disk {ID}\n'.encode()+item+b'Scope: whole disk, including other files.\nCurrent text will be kept.\n'+(b'Current disk: missing\nCurrent disk backup: skipped (disk missing).\n' if current is None else b'Current disk: present\nCurrent disk backup: required.\n')+f'To confirm: recover-disk {ID} YES\n'.encode()
 result=f'Disk recovered.\nRecovery ID: {NEW}\nBefore record: '.encode()+(b'missing (disk was absent).\n' if current is None else b'current disk before restore.\n')+b'Current text was kept. A later save updates the restored disk.\n'
 initial={'.vm-recovery':None,f'.vm-recovery/{ID}':None,rp(2):record(2,source)}
 changes={'disk.img':source,f'.vm-recovery/{NEW}':None,rp(3,NEW):record(3,source,NEW)}
 if current is not None:changes[rp(2,NEW)]=record(2,current,NEW)
 case('disk confirmation and restore '+str(current is None),[(b'insert 1 keep',b''),(f'recover-disk {ID}'.encode(),dq),(f'recover-disk {ID} YES'.encode(),result),(b'show',display([b'keep']))],[b'keep'],initial=initial,changes=changes,media=current)
# A failed/uncertain save exits; a new VM recovers text with no auto-repair.
for fn,at,mode in [('write',1,'short'),('linkat',1,'pre'),('linkat',1,'post'),('fsync',2,'pre'),('unlinkat',1,'pre'),('renameat',1,'pre'),('renameat',1,'post'),('fsync',4,'pre')]:
 after=image([(b'memo.txt',b'kept\n')]);raw=record(3,after,NEW)
 success=fn=='unlinkat';uncertain=fn=='fsync' or (fn in ['linkat','renameat'] and mode=='post');result=0 if success else 8 if uncertain else 7
 changes=records(b'kept\n',EMPTY)
 if fn in ['write','linkat','fsync','unlinkat']:changes[rp(3,NEW,True)]=raw[:-1] if fn=='write' else raw
 if fn!='write' and not(fn=='linkat' and mode=='pre'):changes[rp(3,NEW)]=raw
 if fn=='fsync' and at==4:changes.pop(rp(3,NEW,True),None)
 replaced=success or (fn=='renameat' and mode=='post') or (fn=='fsync' and at==4)
 changes['disk.img']=after if replaced else EMPTY
 pending=rp(3,NEW,True) in changes
 fault={'RH_FAULT_FN':fn,'RH_FAULT_AT':str(at),'RH_FAULT_OP':'7','RH_FAULT_MODE':mode}
 case(f'commit failure exit {fn}/{at}/{mode}',[(b'insert 1 kept',b''),(b'save memo.txt',notice(result=result,cleanup='Cleanup pending.\n' if pending else ''))],[b'kept'],changes=changes,fault=fault)
 # New OS-boundary process starts at zero lines and performs explicit recovery.
 item=listing(NEW,before='valid',after='valid' if rp(3,NEW) in changes else 'temporary',match='after' if replaced else 'before',cleanup='pending' if pending else 'none',names='consistent')
 rq=query(ident=NEW,item=item)
 case(f'new VM recovery after {fn}/{at}/{mode}',[(b'show',display([])),(b'records',b'Recovery records:\n'+item+b'Records listed.\n'),(f'recover-text {NEW}'.encode(),rq),(f'recover-text {NEW} YES'.encode(),b'Text recovered.\n'),(b'show',display([b'kept']))],[b'kept'],initial=changes,media=changes['disk.img'],native=True)
 # In another fresh VM, explicitly restore the pre-save whole disk as well.
 restore='8899aabbccddeeff'
 dq=f'Confirm: recover-disk {NEW}\n'.encode()+item+b'Scope: whole disk, including other files.\nCurrent text will be kept.\nCurrent disk: present\nCurrent disk backup: required.\n'+f'To confirm: recover-disk {NEW} YES\n'.encode()
 dr=f'Disk recovered.\nRecovery ID: {restore}\nBefore record: current disk before restore.\nCurrent text was kept. A later save updates the restored disk.\n'.encode()
 restored={'disk.img':EMPTY,f'.vm-recovery/{restore}':None,rp(2,restore):record(2,changes['disk.img'],restore),rp(3,restore):record(3,EMPTY,restore)}
 case(f'new VM disk recovery after {fn}/{at}/{mode}',[(f'recover-disk {NEW}'.encode(),dq),(f'recover-disk {NEW} YES'.encode(),dr)],initial=changes,media=changes['disk.img'],changes=restored,fault={'RH_RANDOM_ID':restore})
# Published body survives save failure before media transaction begins.
for fn,at,mode,result,state,temporary,completed in [
 ('write',1,'short',7,'temporary',True,False),('linkat',1,'pre',7,'temporary',True,False),('linkat',1,'post',8,'valid',True,True),('fsync',2,'pre',8,'valid',True,True),('unlinkat',1,'pre',0,'valid',True,True)]:
 changes={'.vm-recovery':None,f'.vm-recovery/{NEW}':None};raw=record(1,b'kept\n',NEW)
 if temporary:changes[rp(1,NEW,True)]=raw[:-1] if fn=='write' else raw
 if completed:changes[rp(1,NEW)]=raw
 case(f'backup publish {fn}/{mode}',[(b'insert 1 kept',b''),(b'backup memo.txt',notice('backup',result=result,state=state,cleanup='Cleanup pending.\n'))],[b'kept'],changes=changes,fault={'RH_FAULT_FN':fn,'RH_FAULT_AT':str(at),'RH_FAULT_OP':'2','RH_FAULT_MODE':mode})
# Additional full-session boundaries fixed before execution.
zero='0000000000000000'
case('zero ID confirmation and recovery',[(f'recover-text {zero}'.encode(),query(ident=zero)),(f'recover-text {zero} YES'.encode(),b'Text recovered.\n')],[b'new'],initial=records(b'new\n',ident=zero),native=True)
case('second YES needs new confirmation',[(f'recover-text {ID}'.encode(),query()),(f'recover-text {ID} YES'.encode(),b'Text recovered.\n'),(f'recover-text {ID} YES'.encode(),b'Recover text failed.\n')],[b'new'],initial=body,native=True)
case('different operation consumes confirmation',[(f'recover-text {ID}'.encode(),query()),(f'forget {ID} YES'.encode(),b'Forget failed.\n'),(f'recover-text {ID} YES'.encode(),b'Recover text failed.\n')],initial=body,native=True)
case('text recovery with invalid disk',[(f'recover-text {ID}'.encode(),query()),(f'recover-text {ID} YES'.encode(),b'Text recovered.\n')],[b'new'],initial=body,media=bytes(8191),native=True)
for initial_media in [None,bytes(8192),bytes(8191)]:
 case('save does not initialize '+str(None if initial_media is None else len(initial_media)),[(b'insert 1 kept',b''),(b'save memo.txt',notice(result=7))],[b'kept'],media=initial_media,changes=records(b'kept\n',initial_media if initial_media is not None and len(initial_media)==8192 else None))
# Conservative static control-flow exploration follows both outcomes of every
# branch and all CALLI/RET pairs, including paths not reached by a live fixture.
ops={a:line.split() for a,line in instructions};pending=[(0,())];visited=set();static_depth=0
while pending:
 a,stack=pending.pop()
 if (a,stack) in visited:continue
 visited.add((a,stack));assert a in ops,('flow into data',a,stack)
 op=ops[a];name=op[0]
 if name=='HALT':continue
 if name=='RET':
  assert stack,('RET without CALLI',a)
  pending.append((stack[-1],stack[:-1]));continue
 if name=='CALLI':
  assert len(stack)<3,('excess static CALLI depth',a,stack)
  static_depth=max(static_depth,len(stack)+1);pending.append((labels[op[1]],stack+(a+4,)));continue
 if name in ['JUMP','JZ','JNZ']:
  pending.append((labels[op[1]],stack))
  if name=='JUMP':continue
 pending.append((a+4,stack))
assert static_depth==3
# All product call sites, including unvisited failure edges, remain explicit evidence.
static_edges=[{'pc':a,'target':t,'label':next(k for k,v in labels.items() if v==t),'executed':(a,t) in edges} for a,t in calls.items()]
LEDGER.parent.mkdir(parents=True,exist_ok=True)
LEDGER.write_text(json.dumps({'cases':ledger,'executions':executions,'counts':{g:sum(c['group']==g for c in ledger) for g in ['inherited-K1','interactive']},'artifact':{'bytes':len(blob),'instructions':len(instructions),'strings':len(strings),'string_bytes':sum(map(len,strings)),'align_bytes':padding,'labels':len(labels),'min_sp':minimum,'static_max_depth':static_depth,'static_flow_states':len(visited),'syscalls':sorted(syscalls)},'calls':static_edges},indent=2)+'\n')
print(f'disk editor interactive: {len(ledger)} cases passed; minSP={minimum:X}; {len(blob)} byte; {len(instructions)} instructions; {len(strings)} strings; {len(labels)} labels')
