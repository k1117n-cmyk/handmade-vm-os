"""Stage 7: actual expanded guest code + production VM/FS/host.
Expected LF, FS images, record headers/CRC and complete notices are independent
fixed fixtures. Each case has a fresh process/directory and full tree comparison.
"""
from pathlib import Path
import ast, json, os, re, subprocess, sys, tempfile, zlib
HARNESS,NATIVE,BIN=(str(Path(p).resolve()) for p in sys.argv[1:4])
LEDGER=Path(sys.argv[4]);ledger=[]
EXPAND=str(Path(sys.argv[5]).resolve())
expanded=subprocess.run([EXPAND,os.environ.get('DISK_EDITOR_PROBE', str(Path(__file__).resolve().with_name('disk-editor-storage-probe.asm')))],capture_output=True)
assert expanded.returncode==0 and not expanded.stderr
labels={};address=0
for raw in expanded.stdout.decode().splitlines():
 line=raw.split(';',1)[0].strip()
 match=re.match(r'^([A-Za-z_][A-Za-z_0-9]*):\s*(.*)$',line)
 if match:labels[match[1]]=address;line=match[2]
 if not line:continue
 if line.startswith('.string '):address+=len(ast.literal_eval(line.split(None,1)[1]).encode('ascii'))+1
 elif line.startswith('.align '):address+=(-address)%int(line.split()[1])
 else:assert address%4==0;address+=4
assert address==Path(BIN).stat().st_size
assert address <= 0x5000 and len(labels) <= 1024
phase_symbols=['prepare_management_input','encode_lines','decode_lines','commit_lines','fs_put','fs_get','storage_matches_command']
ID='0011223344556677';OTHER='ffeeddccbbaa9988'
HEADER=b'HVFS'+bytes([1,9,16,8])+bytes(504);EMPTY=HEADER+bytes(7680)
def word(n):return n.to_bytes(4,'big')
def image(entries):
 data=bytearray(EMPTY)
 for slot,(name,payload) in enumerate(entries):
  data[512+slot*64:576+slot*64]=b'\1'+name.ljust(32,b'\0')+len(payload).to_bytes(2,'big')+bytes(29)
  data[1024+slot*512:1536+slot*512]=payload.ljust(512,b'\0')
 return bytes(data)
def record(kind,payload,ident=ID,name=b'memo.txt'):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=kind;h[12:20]=int(ident,16).to_bytes(8,'big')
 h[20:24]=word(len(payload));h[24]=len(name);h[25:25+len(name)]=name
 h[56:60]=word(zlib.crc32(h+payload));return bytes(h)+payload
def record_path(kind,ident=ID,temp=False):
 return f'.vm-recovery/{ident}/'+('.' if temp else '')+['','body.rec','before.rec','after.rec'][kind]+('.tmp' if temp else '')
def tree(root):
 return {str(p.relative_to(root)):None if p.is_dir() else p.read_bytes() for p in root.rglob('*')}
def write_files(root,files):
 for name,value in files.items():
  p=root/name
  if value is None:p.mkdir(parents=True,exist_ok=True)
  else:p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(value)
def notices(operation,result=0,ident=ID,state='valid',cleanup=None,full=False):
 line={'save':('Saved.','Save failed.','Save uncertain.'),'backup':('Text backed up.','Backup failed.','Backup uncertain.')}[operation][0 if result==0 else 2 if result==8 else 1]
 out=f'{line}\nRecovery ID: {ident if ident else "none"}\nText record: {state}\n'
 if cleanup:out+=cleanup+'\n'
 if result==8:out+='Use records to inspect.\n'
 if full:out+='Recovery records full. Review records before forgetting an ID.\n'
 if state=='valid':out+=f'Use recover-text {ident} to review text recovery.\n'
 return out.encode()+b'CPU halted.\n'

def check(name,command,rows=(),media=EMPTY,*,after=None,new=None,output=None,result=0,stage=None,
          association=False,loaded=None,fr=0,fw=0,fault=None,extra=None,native=False,trace=None,random_id=ID,associated=True):
 assert name not in [x['case'] for x in ledger],name
 initial=bytearray([0xA5])*0x1800
 def put(a,v):initial[a-0x5000:a-0x5000+len(v)]=v
 live=b''.join(row.ljust(64,b'\0') for row in rows).ljust(512,b'\0')
 put(0x5000,bytes(192));put(0x5000,command+b'\0');put(0x50c0,bytes([len(rows),0,0]));put(0x5100,live)
 put(0x5900,bytes(0xb5));put(0x5980,OTHER.encode()+b'\0'+bytes([associated]));put(0x5992,b'\2'+OTHER.encode()+b'\0')
 fixtures={'sentinel.txt':b'unchanged\0\xff',record_path(1,OTHER):record(1,b'other\n',OTHER,b'other.txt')}
 if media is not None:fixtures['disk.img']=media
 fixtures.update(extra or {})
 with tempfile.TemporaryDirectory(prefix='disk-editor-storage-') as tmp:
  base=Path(tmp);root=base/'cwd';root.mkdir();write_files(root,fixtures)
  expected=tree(root)
  if after is not None:expected['disk.img']=after
  expected.update(new or {})
  seed=base/'seed';seed.write_bytes(initial);state=base/'state';tr=base/'trace'
  phases=base/'phases';phases.write_text(' '.join(str(labels[key]) for key in phase_symbols)+'\n')
  env={k:v for k,v in os.environ.items() if not k.startswith('RH_')};env['RH_RANDOM_ID']=random_id;env['STORAGE_POISON_FAILED']='1'
  if fault:env.update(fault)
  cmd=[NATIVE if native else HARNESS,BIN,str(seed),str(state),str(tr),str(fr),str(fw),str(phases)]
  r=subprocess.run(cmd,cwd=root,capture_output=True,env=env,timeout=20)
  ident=random_id
  if native:
   ids=[p.name for p in (root/'.vm-recovery').iterdir() if p.name!=OTHER]
   if any(ID in p for p in (new or {})):
    assert len(ids)==1 and re.fullmatch('[0-9a-f]{16}',ids[0]),(name,ids)
    ident=ids[0]
  if ident!=ID:
   replaced={}
   for path,value in expected.items():
    if ID in path and value is not None and path.endswith(('.rec','.tmp')) and value[:8]==b'HVMREC01':
     raw=bytearray(value);raw[12:20]=int(ident,16).to_bytes(8,'big');raw[56:60]=bytes(4);raw[56:60]=word(zlib.crc32(raw));value=bytes(raw)
    replaced[path.replace(ID,ident)]=value
   expected=replaced
   output=output.replace(ID.encode(),ident.encode())
  assert (r.returncode,r.stdout,r.stderr)==(0,output,b''),(name,r.returncode,r.stdout,r.stderr,output,tr.read_text() if tr.exists() else '')
  meta,actual=state.read_bytes().split(b'\n',1);sp,low=map(int,meta.split());assert sp==0x100000 and low>=0xffff4
  def get(a,n):return actual[a-0x5000:a-0x5000+n]
  if loaded is None:assert get(0x50c0,1)==bytes([len(rows)]) and get(0x5100,512)==live,name
  else:
   want=b''.join(row.ljust(64,b'\0') for row in loaded).ljust(512,b'\0')
   assert get(0x50c0,1)==bytes([len(loaded)]) and get(0x5100,512)==want,name
  assert get(0x5980,17)==((ident if association else OTHER).encode()+b'\0'),name
  assert get(0x5991,1)==bytes([0 if loaded is not None else 1 if association else associated]),name
  assert get(0x5992,18)==bytes(18),name
  assert get(0x59a4,1)==b'\0',name
  if stage is not None:assert get(0x500c,4)==word(stage),(name,get(0x500c,4),stage)
  actual_tree=tree(root)
  assert actual_tree==expected,(name,'tree mismatch', {p:('unexpected' if p not in expected else [(i,a,b) for i,(a,b) in enumerate(zip(v or b'',expected[p] or b'')) if a!=b][:12]) for p,v in actual_tree.items() if p not in expected or expected[p]!=v},[p for p in expected if p not in actual_tree])
  calls=tr.read_text().splitlines()
  host_ops=[int(line[2:]) for line in calls if line.startswith('H ')]
  verb=command.strip().split(b' ',1)[0]
  if verb==b'load' or b'Recovery ID:' not in output:
   assert not host_ops,(name,host_ops)
  else:
   assert host_ops[0]==1 and host_ops[-1]==8,(name,host_ops)
   if verb==b'backup':assert 6 not in host_ops and 7 not in host_ops,(name,host_ops)
   if fr or fw or name=='save full FS':assert 7 not in host_ops,(name,host_ops)
   if b'Recovery ID: none' in output:assert host_ops==[1,8],(name,host_ops)
   if name in ['save metadata unavailable','uncertain commit plus META failure']:
    assert host_ops==[1,2,6,7,3,8],(name,host_ops)
  if trace is not None:assert calls==trace,(name,calls,trace)
  ledger.append({'case':name,'native':native,'command':cmd,'exit_code':r.returncode,'stdout':r.stdout.decode(),'stderr':r.stderr.decode(),'trace':calls,'min_sp':low,'sp':sp,'stage_write_counts':json.loads(Path(str(tr)+'.policy').read_text()),'scratch_poison':True,'assertions':'per-stage store/syscall write bounds and failed-return R1..R7 poisoning; full live rows/count, backup ID/flag, consumed confirmation, invalidated new ID, all host paths/bytes, reserved memory, no owned host resources'})
  print('disk editor storage: '+name+' OK')

def records(payload,media,after,name=b'memo.txt'):
 return {f'.vm-recovery/{ID}':None,record_path(1):record(1,payload,name=name),record_path(2):record(2,media,name=name),record_path(3):record(3,after,name=name)}

# Normal shapes include length 255,256,511,512 and every row count.
shapes=[(),(b'',),(b'A',),(b'a',b''),tuple(b'x'*63 for _ in range(8)),tuple([b'x'*63]*7+[b'y'*62]),tuple([b'x'*63]*3+[b'y'*62]),tuple(b'x'*63 for _ in range(4))]
shapes += [tuple(bytes([65+i])*i for i in range(n)) for n in range(2,9)]
for index,rows in enumerate(shapes):
 payload=b''.join(x+b'\n' for x in rows)
 for operation in ['save','backup']:
  after=image([(b'memo.txt',payload)]) if operation=='save' else EMPTY
  changes=records(payload,EMPTY,after) if operation=='save' else {f'.vm-recovery/{ID}':None,record_path(1):record(1,payload)}
  check(f'{operation} shape {index}',operation.encode()+b' memo.txt',rows,after=after,new=changes,output=notices(operation),association=operation=='backup',stage=0)
  # OS API only, no substitutions: validate actual returned random ID separately below.
 for name,cmd in [(b'lines.txt',b'save'),(b'a',b'  save   a   ')]:
  after=image([(name,payload)])
  check(f'default or spaced {index} {name!r}',cmd,rows,after=after,new=records(payload,EMPTY,after,name),output=notices('save'),stage=0)
 check(f'load shape {index}',b'load memo.txt',(b'old',),image([(b'memo.txt',payload)]),loaded=rows,output=b'Loaded.\nCPU halted.\n')

# Parsing rejects without any host/FS call or ID/state notification.
for op in [b'save',b'load',b'backup']:
 for suffix in [b' a b',b' /bad',b' '+b'a'*32,b' .bad',b' a\t',b' \xff']+([b'',b'   '] if op==b'backup' else []):
  text={b'save':b'Save failed.\n',b'load':b'Load failed.\n',b'backup':b'Backup failed.\n'}[op]
  check(f'refuse {op!r} {suffix!r}',op+suffix,(b'kept',),output=text+b'CPU halted.\n',trace=[])
# FS format/full/missing and runtime block failures.
for label,media in [('missing',None),('short',bytes(8191)),('long',bytes(8193)),('zero',bytes(8192))]:
 for op in ['save','load']:
  changes={f'.vm-recovery/{ID}':None,record_path(1):record(1,b'kept\n')} if op=='save' else {}
  if op=='save' and media is not None and len(media)==8192:changes[record_path(2)]=record(2,media)
  check(f'{op} {label}',op.encode()+b' memo.txt',(b'kept',),media,new=changes,output=notices('save',7) if op=='save' else b'Load failed.\nCPU halted.\n')
full=image([(f'f{i}'.encode(),b'other\n') for i in range(8)])
check('save full FS',b'save memo.txt',(b'kept',),full,new={f'.vm-recovery/{ID}':None,record_path(1):record(1,b'kept\n'),record_path(2):record(2,full)},output=notices('save',1),stage=0)
for pos in [1,2,3]:
 check(f'load read fault {pos}',b'load memo.txt',(b'kept',),image([(b'memo.txt',b'new\n')]),fr=pos,output=b'Load failed.\nCPU halted.\n')
for kind in ['read','write']:
 for pos in [1,2]:
  check(f'save {kind} fault {pos}',b'save memo.txt',(b'kept',),new={f'.vm-recovery/{ID}':None,record_path(1):record(1,b'kept\n'),record_path(2):record(2,EMPTY)},fr=pos if kind=='read' else 0,fw=pos if kind=='write' else 0,output=notices('save',1),stage=5 if kind=='read' else 6)
for payload in [b'x',b'a\0\n',b'a\r\n',b'a'*64+b'\n',b'\n'*9,b'x'*512]:
 check(f'invalid LF {payload!r}',b'load memo.txt',(b'kept',),image([(b'memo.txt',payload)]),output=b'Load failed.\nCPU halted.\n')
check('load absent',b'load memo.txt',(b'kept',),output=b'Load failed.\nCPU halted.\n')
# Fault specifications are fixed before the first execution of these vectors.
for op in ['save','backup']:
 for fn,at,mode,result,state,temporary,completed,cleanup in [
  ('write',1,'short',7,'temporary',True,False,'Cleanup pending.'),
  ('linkat',1,'pre',7,'temporary',True,False,'Cleanup pending.'),
  ('linkat',1,'post',8,'valid',True,True,'Cleanup pending.'),
  ('fsync',2,'pre',8,'valid',True,True,'Cleanup pending.'),
  ('unlinkat',1,'pre',0,'valid',True,True,'Cleanup pending.')]:
  raw=record(1,b'kept\n');changes={f'.vm-recovery/{ID}':None}
  if temporary:changes[record_path(1,temp=True)]=raw[:-1] if fn=='write' else raw
  if completed:changes[record_path(1)]=raw
  # Successful save continues after body cleanup failure to before/after/commit.
  after=None
  if op=='save' and result==0:
   after=image([(b'memo.txt',b'kept\n')]);changes.update(records(b'kept\n',EMPTY,after))
  check(f'{op} body {fn} {mode}',op.encode()+b' memo.txt',(b'kept',),after=after,new=changes,output=notices(op,result,state=state,cleanup=cleanup),association=op=='backup' and result==0,fault={'RH_FAULT_FN':fn,'RH_FAULT_AT':str(at),'RH_FAULT_OP':'2','RH_FAULT_MODE':mode})
# META failure must preserve success/uncertainty and known successful publication.
for op in ['save','backup']:
 payload=b'kept\n';after=image([(b'memo.txt',payload)]) if op=='save' else EMPTY
 changes=records(payload,EMPTY,after) if op=='save' else {f'.vm-recovery/{ID}':None,record_path(1):record(1,payload)}
 check(f'{op} metadata unavailable',op.encode()+b' memo.txt',(b'kept',),after=after,new=changes,output=notices(op,cleanup='Cleanup status unavailable.'),association=op=='backup',fault={'RH_FAULT_FN':'openat','RH_FAULT_OP':'3'})
# Save preserves unrelated files and overwrites the existing slot.
old=image([(b'other.txt',b'other\n'),(b'memo.txt',b'old\n')])
after=image([(b'other.txt',b'other\n'),(b'memo.txt',b'kept\n')])
check('overwrite keeps other file',b'save memo.txt',(b'kept',),old,after=after,new=records(b'kept\n',old,after),output=notices('save'))
for fn,at,mode in [('write',1,'short'),('linkat',1,'pre'),('linkat',1,'post'),('fsync',2,'pre'),('unlinkat',1,'pre'),('renameat',1,'pre'),('renameat',1,'post'),('fsync',4,'pre')]:
 after=image([(b'memo.txt',b'kept\n')]);raw=record(3,after)
 success=fn=='unlinkat';uncertain=fn=='fsync' or (fn in ['linkat','renameat'] and mode=='post')
 result=0 if success else 8 if uncertain else 7
 changes={f'.vm-recovery/{ID}':None,record_path(1):record(1,b'kept\n'),record_path(2):record(2,EMPTY)}
 if fn in ['write','linkat','fsync','unlinkat']:changes[record_path(3,temp=True)]=raw[:-1] if fn=='write' else raw
 if fn!='write' and not(fn=='linkat' and mode=='pre'):changes[record_path(3)]=raw
 if fn=='fsync' and at==4:changes.pop(record_path(3,temp=True),None)
 replaced=success or (fn=='renameat' and mode=='post') or (fn=='fsync' and at==4)
 check(f'commit {fn}/{at}/{mode}',b'save memo.txt',(b'kept',),after=after if replaced else None,new=changes,output=notices('save',result,cleanup='Cleanup pending.' if record_path(3,temp=True) in changes else None),stage=10 if fn=='fsync' else 9 if fn=='renameat' else 7 if result else 0,fault={'RH_FAULT_FN':fn,'RH_FAULT_AT':str(at),'RH_FAULT_OP':'7','RH_FAULT_MODE':mode})
# Explicit non-acquired/acquired ID outcomes, including numeric-zero valid ID.
for op in ['save','backup']:
 check(f'{op} CREATE random failure',op.encode()+b' memo.txt',(b'kept',),output=notices(op,7,ident=None,state='unknown'),stage=2,fault={'RH_FAULT_FN':'random','RH_FAULT_OP':'1'})
 extra={f'.vm-recovery/{i:016x}':None for i in range(1,64)}
 check(f'{op} records full',op.encode()+b' memo.txt',(b'kept',),extra=extra,output=notices(op,3,ident=None,state='unknown',full=True),stage=2)
 check(f'{op} CREATE sync uncertain',op.encode()+b' memo.txt',(b'kept',),new={f'.vm-recovery/{ID}':None},output=notices(op,8,state='missing'),stage=10,fault={'RH_FAULT_FN':'fsync','RH_FAULT_OP':'1'})
 payload=b'kept\n';after=image([(b'memo.txt',payload)]) if op=='save' else EMPTY
 changes=records(payload,EMPTY,after) if op=='save' else {f'.vm-recovery/{ID}':None,record_path(1):record(1,payload)}
 check(f'{op} zero ID',op.encode()+b' memo.txt',(b'kept',),after=after,new=changes,output=notices(op),association=op=='backup',random_id='0000000000000000')
 # Successful body publication remains valid even with two later failures.
 if op=='save':
  raw=record(3,after);changes[record_path(3,temp=True)]=raw
  check('uncertain commit plus META failure',b'save memo.txt',(b'kept',),new=changes,output=notices('save',8,cleanup='Cleanup status unavailable.'),stage=7,fault={'RH_FAULT_FN':'linkat','RH_FAULT_OP':'7','RH_FAULT_MODE':'post','RH_SECOND_FN':'openat','RH_SECOND_OP':'3'})
for rows in [(),(b'native',b''),tuple(b'x'*63 for _ in range(8))]:
 payload=b''.join(row+b'\n' for row in rows)
 for op in ['save','backup']:
  after=image([(b'memo.txt',payload)]) if op=='save' else EMPTY
  changes=records(payload,EMPTY,after) if op=='save' else {f'.vm-recovery/{ID}':None,record_path(1):record(1,payload)}
  check(f'native {op} {len(payload)}',op.encode()+b' memo.txt',rows,after=after,new=changes,output=notices(op),association=op=='backup',native=True)
 check(f'native load {len(payload)}',b'load memo.txt',(b'kept',),image([(b'memo.txt',payload)]),loaded=rows,output=b'Loaded.\nCPU halted.\n',native=True)
# Both initial backup-flag states; known result remains separate from META.
for op in ['save','backup']:
 payload=b'kept\n';after=image([(b'memo.txt',payload)]) if op=='save' else EMPTY
 changes=records(payload,EMPTY,after) if op=='save' else {f'.vm-recovery/{ID}':None,record_path(1):record(1,payload)}
 check(f'{op} initially no backup',op.encode()+b' memo.txt',(b'kept',),after=after,new=changes,output=notices(op),association=op=='backup',associated=False)
 for mode,result in [('pre',7),('post',8)]:
  changes={f'.vm-recovery/{ID}':None,record_path(1,temp=True):record(1,payload)}
  if mode=='post':changes[record_path(1)]=record(1,payload)
  check(f'{op} body {mode} and META failure no backup',op.encode()+b' memo.txt',(b'kept',),new=changes,output=notices(op,result,state='unknown',cleanup='Cleanup status unavailable.'),associated=False,fault={'RH_FAULT_FN':'linkat','RH_FAULT_OP':'2','RH_FAULT_MODE':mode,'RH_SECOND_FN':'openat','RH_SECOND_OP':'3'})
# D6 required save boundaries: full overwrite of first/last slot, allocation
# into the last free slot, and host files with the same name kept independent.
entries=[(f'f{i}'.encode(),f'old{i}\n'.encode()) for i in range(8)]
for slot in [0,7]:
 name=entries[slot][0];updated=entries.copy();updated[slot]=(name,b'kept\n')
 before=image(entries);after=image(updated)
 check(f'full same-name overwrite slot {slot}',b'save '+name,(b'kept',),before,after=after,new=records(b'kept\n',before,after,name),output=notices('save'))
before=image(entries[:7]);after=image(entries[:7]+[(b'memo.txt',b'kept\n')])
check('new save last free slot 7',b'save memo.txt',(b'kept',),before,after=after,new=records(b'kept\n',before,after),output=notices('save'))
for op in ['save','backup','load']:
 before=image([(b'memo.txt',b'fs-only\n')]);after=image([(b'memo.txt',b'kept\n')]) if op=='save' else None
 changes=records(b'kept\n',before,after) if op=='save' else {f'.vm-recovery/{ID}':None,record_path(1):record(1,b'kept\n')} if op=='backup' else {}
 check(f'{op} same-named host file untouched',op.encode()+b' memo.txt',(b'kept',),before,after=after,new=changes,extra={'memo.txt':b'HOST ONLY: must not read or replace\n'},output=b'Loaded.\nCPU halted.\n' if op=='load' else notices(op),association=op=='backup',loaded=(b'fs-only',) if op=='load' else None)
LEDGER.parent.mkdir(exist_ok=True,parents=True);LEDGER.write_text(json.dumps(ledger,indent=2)+'\n')
print(f'disk editor storage: {len(ledger)} cases OK')
