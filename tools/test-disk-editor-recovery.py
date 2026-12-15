"""Stage 8: actual expanded guest code + production VM/FS/host.
Expected LF, FS images, record headers/CRC and complete notices are independent
fixed fixtures. Each case has a fresh process/directory and full tree comparison.
"""
from pathlib import Path
import ast, json, os, re, subprocess, sys, tempfile, zlib
HARNESS,NATIVE,BIN=(str(Path(p).resolve()) for p in sys.argv[1:4])
LEDGER=Path(sys.argv[4]);ledger=[];states_cache={}
EXPAND=str(Path(sys.argv[5]).resolve())
expanded=subprocess.run([EXPAND,os.environ.get('DISK_EDITOR_PROBE', str(Path(__file__).resolve().with_name('disk-editor-recovery-probe.asm')))],capture_output=True)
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
phase_symbols=['prepare_management_input','encode_lines','decode_lines','commit_lines','fs_mount','arm_confirmation','recovery_matches_command','recovery_equal','recovery_compare_protection','recovery_print_record','recovery_print_confirmation','print_line_count','clear_confirmation']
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

def listing(ident=ID,name='memo.txt',states=('valid','missing','missing'),match='unavailable',cleanup='none',partial='unreported',names='unknown'):
 return (f'{ident} name={name} text={states[0]} before={states[1]} after={states[2]}\n'
         f'disk={match} cleanup={cleanup} partial={partial} names={names}\n')
def confirmation(op,*,ident=ID,record=None):
 return f'Confirm: {op} {ident}\n'+(record if record is not None else listing(ident))
def confirm_tail(op,ident=ID):return f'To confirm: {op} {ident} YES\n'
def body_files(payload=b'new\n',ident=ID,name=b'memo.txt'):
 return {record_path(1,ident):record(1,payload,ident,name)}
def before_files(media=EMPTY,ident=ID,name=b'memo.txt'):
 return {record_path(2,ident):record(2,media,ident,name)}

def check(name,command,*,rows=(),files=None,output='',loaded=None,armed=0,association=True,
          expected_association=None,confirm=None,changes=None,removed=(),media=EMPTY,
          fault=None,native=False,trace=None,stage=None,random_id='1020304050607080',continuation=None,primary=None):
 assert name not in [x['case'] for x in ledger],name
 initial=bytearray([0xA5])*0x1800
 def put(a,v):initial[a-0x5000:a-0x5000+len(v)]=v
 live=b''.join(r.ljust(64,b'\0') for r in rows).ljust(512,b'\0')
 put(0x5000,bytes(192));put(0x5000,command+b'\0');put(0x50c0,bytes([len(rows),0,0]));put(0x5100,live)
 put(0x5900,bytes(0xb5));put(0x5980,OTHER.encode()+b'\0'+bytes([association]))
 verb=command.strip().split(b' ',1)[0]
 kind={b'recover-text':1,b'recover-disk':2,b'forget':3}.get(verb,0)
 selected=next((token.decode() for token in command.split() if re.fullmatch(b'[0-9a-f]{16}',token)),ID)
 confirm=confirm if confirm is not None else (kind,selected)
 put(0x5992,bytes([confirm[0]])+confirm[1].encode()+b'\0')
 if continuation:
  initial=bytearray(states_cache[continuation]);put(0x5000,bytes(192));put(0x5000,command+b'\0')
 fixtures={'sentinel.txt':b'untouched\0\xff'}
 if media is not None:fixtures['disk.img']=media
 fixtures.update(files or {})
 with tempfile.TemporaryDirectory(prefix='disk-editor-recovery-') as tmp:
  base=Path(tmp);root=base/'cwd';root.mkdir();write_files(root,fixtures)
  expected=tree(root);expected.update(changes or {})
  for path in removed:del expected[path]
  seed=base/'seed';seed.write_bytes(initial);state=base/'state';tr=base/'trace';phases=base/'phases'
  phases.write_text(' '.join(str(labels[k]) for k in phase_symbols)+'\n')
  env={k:v for k,v in os.environ.items() if not k.startswith('RH_')};env['RH_RANDOM_ID']=random_id;env['RECOVERY_POISON_FAILED']='1'
  if fault:env.update(fault)
  cmd=[NATIVE if native else HARNESS,BIN,str(seed),str(state),str(tr),'0','0',str(phases)]
  r=subprocess.run(cmd,cwd=root,capture_output=True,env=env,timeout=30)
  if native and changes and any(random_id in p for p in changes):
   newids=[p.name for p in (root/'.vm-recovery').iterdir() if p.name not in [ID,OTHER]]
   assert len(newids)==1 and re.fullmatch('[0-9a-f]{16}',newids[0]),(name,newids)
   realid=newids[0];output=output.replace(random_id,realid)
   replaced={}
   for path,value in expected.items():
    if random_id in path and value is not None and value[:8]==b'HVMREC01':
     raw=bytearray(value);raw[12:20]=int(realid,16).to_bytes(8,'big');raw[56:60]=bytes(4);raw[56:60]=word(zlib.crc32(raw));value=bytes(raw)
    replaced[path.replace(random_id,realid)]=value
   expected=replaced
  expected_output=(output+'CPU halted.\n').encode()
  assert (r.returncode,r.stdout,r.stderr)==(0,expected_output,b''),(name,r.returncode,r.stdout,r.stderr,expected_output,tr.read_text() if tr.exists() else '')
  meta,actual=state.read_bytes().split(b'\n',1);sp,low=map(int,meta.split());assert sp==0x100000 and low>=0xffff4
  states_cache[name]=actual
  def get(a,n):return actual[a-0x5000:a-0x5000+n]
  finalrows=rows if loaded is None else loaded
  want=b''.join(r.ljust(64,b'\0') for r in finalrows).ljust(512,b'\0')
  assert get(0x50c0,1)==bytes([len(finalrows)]) and get(0x5100,512)==want,name
  assert get(0x5980,17)==OTHER.encode()+b'\0',name
  want_association=association if expected_association is None else expected_association
  assert get(0x5991,1)==bytes([want_association]),name
  assert get(0x5992,18)==(bytes([armed])+selected.encode()+b'\0' if armed else bytes(18)),(name,get(0x5992,18))
  assert get(0x5080,64)==bytes(64) or 'refuse' in name,name
  assert get(0x59a4,1)==b'\0',name
  if primary is not None:
   assert get(0x5008,4)==word(primary),(name,get(0x5008,4),primary)
   assert get(0x5004,4)==word(1 if primary==0 else 3 if primary==8 else 2),name
  if stage is not None:assert get(0x500c,4)==word(stage),(name,get(0x500c,4),stage)
  got=tree(root)
  assert got==expected,(name,'tree mismatch', {p:('unexpected' if p not in expected else (len(v or b''),len(expected[p] or b''))) for p,v in got.items() if p not in expected or expected[p]!=v},[p for p in expected if p not in got])
  calls=tr.read_text().splitlines()
  if trace is not None:assert calls==trace,(name,calls,trace)
  ledger.append({'case':name,'native':native,'continuation':continuation,'fault':fault,'rows':[r.hex() for r in rows],'fixtures':{p:None if v is None else v.hex() for p,v in fixtures.items()},'expected_paths':list(expected),'expected_stdout':expected_output.decode(),'command':cmd,'exit_code':r.returncode,'stdout':r.stdout.decode(),'stderr':r.stderr.decode(),'trace':calls,'min_sp':low,'sp':sp,'stage_write_counts':json.loads(Path(str(tr)+'.policy').read_text()),'scratch_poison':True,'assertions':'full stdout, tree/bytes, rows/count, association, confirmation, work/reset/new ID; per-stage write guards, read-only helpers, GET exact payload, all reserved memory; max3 frames, RET PC/SP and released resources'})
  print('disk editor recovery: '+name+' OK',flush=True)

# Fixed base paths. Expected output is built from literals and fixture metadata,
# never from guest or host responses.
text_query=confirmation('recover-text')+'Text name: memo.txt\nCurrent lines: 0\nText protection: empty\n'+confirm_tail('recover-text')
check('text query empty',f'recover-text {ID}'.encode(),files=body_files(),output=text_query,armed=1)
check('text execute empty',f'recover-text {ID} YES'.encode(),files=body_files(),output='Text recovered.\n',loaded=(b'new',),expected_association=False)
check('text unprotected',f'recover-text {ID} YES'.encode(),rows=(b'old',),files=body_files(),association=False,output='Recover text failed.\nBack up current text first.\n')
check('text protected',f'recover-text {ID} YES'.encode(),rows=(b'old',),files=body_files()|body_files(b'old\n',OTHER,b'old.txt'),output='Text recovered.\n',loaded=(b'new',),expected_association=False)
record_disk=listing(states=('missing','valid','missing'),match='before')
disk_query=confirmation('recover-disk',record=record_disk)+'Scope: whole disk, including other files.\nCurrent text will be kept.\nCurrent disk: present\nCurrent disk backup: required.\n'+confirm_tail('recover-disk')
check('disk query',f'recover-disk {ID}'.encode(),files=before_files(),output=disk_query,armed=2)
forget_query=confirmation('forget')+"Delete this ID's known records and temporary disk image.\nCurrent text and disk will be kept.\n"+confirm_tail('forget')
check('forget query',f'forget {ID}'.encode(),files=body_files(),output=forget_query,armed=3)
check('forget execute',f'forget {ID} YES'.encode(),files=body_files(),output='Record forgotten.\n',removed=[record_path(1),f'.vm-recovery/{ID}'])
check('records empty',b'records',output='Recovery records:\nNone.\nRecords listed.\n')
check('records body',b'records',files=body_files(),output='Recovery records:\n'+listing()+'Records listed.\n')
# Matrix: LF shapes/lengths, independent of media availability.
for n,shape in enumerate([(),(b'',),(b'new',b''),tuple(b'x'*63 for _ in range(8)),tuple([b'x'*63]*7+[b'y'*62])]+[tuple(bytes([65+i])*i for i in range(k)) for k in range(2,9)]):
 payload=b''.join(row+b'\n' for row in shape)
 for media in [None,bytes(8191),bytes(8192)]:
  check(f'text shape {n} media {None if media is None else len(media)}',f'recover-text {ID} YES'.encode(),files=body_files(payload),media=media,loaded=shape,output='Text recovered.\n',expected_association=False)
for payload in [b'a',b'a\r\n',b'a\0\n',b'\n'*9,b'x'*64+b'\n']:
 check(f'text invalid payload {payload!r}',f'recover-text {ID} YES'.encode(),files=body_files(payload),output='Recover text failed.\n')
for title,data in [('missing',None),('bad CRC',b'bad')]:
 check('text candidate '+title,f'recover-text {ID} YES'.encode(),files={} if data is None else {record_path(1):data},output='Recover text failed.\n')
for backup in [None,b'bad',record(1,b'changed\n',OTHER,b'old.txt')]:
 files=body_files()|({record_path(1,OTHER):backup} if backup is not None else {})
 suffix='Back up current text first.\n' if backup is not None and backup[:8]==b'HVMREC01' else 'Current text backup unavailable.\n'
 check('protection '+str(backup),f'recover-text {ID} YES'.encode(),rows=(b'old',),files=files,output='Recover text failed.\n'+suffix)
for shape in [(b'',),tuple(b'x'*63 for _ in range(8))]:
 files=body_files()|body_files(b''.join(r+b'\n' for r in shape),OTHER,b'old.txt')
 check('protection exact '+str(len(shape)),f'recover-text {ID} YES'.encode(),rows=shape,files=files,loaded=(b'new',),output='Text recovered.\n',expected_association=False)
 check('protection query '+str(len(shape)),f'recover-text {ID}'.encode(),rows=shape,files=files,armed=1,output=confirmation('recover-text')+'Text name: memo.txt\nCurrent lines: '+str(len(shape))+'\nText protection: backed-up\n'+confirm_tail('recover-text'))
# Every recognized command rejects malformed arguments without host/FS calls.
for op in ['records','recover-text','recover-disk','forget']:
 for suffix in ([' extra',' \t'] if op=='records' else ['', ' abc',' '+ID+' yes',' '+ID+' YES extra',' 00112233445566AB', ' /bad', ' '+ID+'\tYES']):
  check('refuse '+op+repr(suffix),(op+suffix).encode(),files=body_files(),output={'records':'Records failed.\n','recover-text':'Recover text failed.\n','recover-disk':'Recover disk failed.\n','forget':'Forget failed.\n'}[op],trace=[])
for op in ['recover-text','recover-disk','forget']:
 for old in [(0,ID),(1,OTHER),(3 if op!='forget' else 2,ID)]:
  check('refuse stale '+op+str(old),f'{op} {ID} YES'.encode(),confirm=old,files=body_files()|before_files(),output={'recover-text':'Recover text failed.\n','recover-disk':'Recover disk failed.\n','forget':'Forget failed.\n'}[op],trace=[])
# Input token overlaps 0x5040; staging must precede raw input reuse.
check('overlap text YES',b' '*40+f'recover-text {ID} YES'.encode(),files=body_files(),loaded=(b'new',),output='Text recovered.\n',expected_association=False)
# All-zero hex ID is valid and appears in full.
ZERO='0000000000000000'
check('zero ID query',f'recover-text {ZERO}'.encode(),files=body_files(ident=ZERO),output=confirmation('recover-text',ident=ZERO)+'Text name: memo.txt\nCurrent lines: 0\nText protection: empty\n'+confirm_tail('recover-text',ZERO),armed=1)
check('zero ID execution',f'recover-text {ZERO} YES'.encode(),files=body_files(ident=ZERO),output='Text recovered.\n',loaded=(b'new',),expected_association=False)
# Media restore keeps live text, original ID, and separate new rollback records.
NEWID='1020304050607080'
OLD=image([(b'older.txt',b'old\n')]);CURRENT=image([(b'current.txt',b'current\n')])
def restored_records(current=CURRENT,source=OLD):
 return {f'.vm-recovery/{NEWID}':None,record_path(3,NEWID):record(3,source,NEWID),**({record_path(2,NEWID):record(2,current,NEWID)} if current is not None else {}),'disk.img':source}
def disk_notice(result=0,before='current disk before restore.',cleanup='',ident=NEWID):
 return ('Disk recovered.\n' if result==0 else 'Recover disk uncertain.\n' if result==8 else 'Recover disk failed.\n')+f'Recovery ID: {ident}\nBefore record: {before}\n'+cleanup+('Use records to inspect.\n' if result==8 else '')+('Current text was kept. A later save updates the restored disk.\n' if result==0 else '')
for native in [False,True]:
 for current in [CURRENT,None,bytes(8192)]:
  check(f'disk execute {None if current is None else current[:8]!r} native={native}',f'recover-disk {ID} YES'.encode(),rows=(b'kept',),files=before_files(OLD),media=current,changes=restored_records(current),output=disk_notice(before='missing (disk was absent).' if current is None else 'current disk before restore.'),native=native)
for source in [bytes(8192),OLD[:8191],OLD+bytes(1)]:
 check('disk source invalid '+str(len(source)),f'recover-disk {ID} YES'.encode(),files=before_files(source),output='Recover disk failed.\nRecovery ID: none\nBefore record: unknown.\n')
for current in [bytes(8191),bytes(8193)]:
 check('disk current wrong size '+str(len(current)),f'recover-disk {ID} YES'.encode(),files=before_files(OLD),media=current,output='Recover disk failed.\nRecovery ID: none\nBefore record: unknown.\n')
check('disk query missing',f'recover-disk {ID}'.encode(),files=before_files(OLD),media=None,armed=2,output=confirmation('recover-disk',record=listing(states=('missing','valid','missing'),match='missing'))+'Scope: whole disk, including other files.\nCurrent text will be kept.\nCurrent disk: missing\nCurrent disk backup: skipped (disk missing).\n'+confirm_tail('recover-disk'))
# Other name/kind invalidity cannot block a valid independent body.
check('text invalid other kinds',f'recover-text {ID} YES'.encode(),files=body_files()|{record_path(2):b'bad',record_path(3):b'bad'},output='Text recovered.\n',loaded=(b'new',),expected_association=False)
# List order and per-row status/inspection are fixed for all packed record states.
statewords=['missing','valid','invalid','temporary']
for state in range(64):
 files={f'.vm-recovery/{ID}':None};states=[]
 for k in range(1,4):
  digit=(state>>(2*(k-1)))&3;states.append(statewords[digit])
  if digit:files[record_path(k,temp=digit==3)]=b'bad' if digit==2 else record(k,b'new\n' if k==1 else EMPTY)
 validcount=sum(x=='valid' for x in states)
 match='both' if states[1:]==['valid','valid'] else 'before' if states[1]=='valid' else 'after' if states[2]=='valid' else 'unavailable'
 cleanup='pending' if 'temporary' in states else 'none'
 check('records packed '+str(state),b'records',files=files,output='Recovery records:\n'+listing(name='memo.txt' if validcount else 'unknown',states=states,match=match,cleanup=cleanup,names='consistent' if validcount>=2 else 'unknown')+'Records listed.\n')
check('records different names',b'records',files=body_files()|before_files(name=b'other.txt'),output='Recovery records:\n'+listing(states=('valid','valid','missing'),match='before',names='different')+'Records listed.\n')
check('records raw temporary',b'records',files=body_files()|{f'.vm-disk-{ID}.tmp':bytes(8192)},output='Recovery records:\n'+listing(cleanup='pending')+'Records listed.\n')
check('forget same association',f'forget {OTHER} YES'.encode(),files=body_files(ident=OTHER),output='Record forgotten.\n',removed=[record_path(1,OTHER),f'.vm-recovery/{OTHER}'],expected_association=False)
for native in [False,True]:
 check('native/reference text '+str(native),f'recover-text {ID} YES'.encode(),files=body_files(),output='Text recovered.\n',loaded=(b'new',),expected_association=False,native=native)
 check('native/reference records '+str(native),b'records',files=body_files()|before_files(),output='Recovery records:\n'+listing(states=('valid','valid','missing'),match='before',names='consistent')+'Records listed.\n',native=native)
 check('native/reference forget '+str(native),f'forget {ID} YES'.encode(),files=body_files(),output='Record forgotten.\n',removed=[record_path(1),f'.vm-recovery/{ID}'],native=native)
# Fixed fault boundaries use the same real-API substitution header as host tests.
def fault(fn,op,at=1,mode='pre'):return {'RH_FAULT_FN':fn,'RH_FAULT_OP':str(op),'RH_FAULT_AT':str(at),'RH_FAULT_MODE':mode}
for op,command,files in [(3,f'recover-text {ID} YES',body_files()),(4,f'recover-text {ID} YES',body_files()),(9,f'recover-disk {ID} YES',before_files()),(13,f'forget {ID} YES',before_files())]:
 for fn in ['openat','read','close','malloc','fstat','fstatat']:
  check(f'reference fault {op} {fn}',command.encode(),files=files,fault=fault(fn,op),output='Recover text failed.\n' if op in [3,4] else 'Recover disk failed.\nRecovery ID: none\nBefore record: unknown.\n' if op==9 else 'Forget failed.\n')
for fn in ['openat','readdir','closedir']:
 check('list failure '+fn,b'records',files=body_files(),fault=fault(fn,5),output='Recovery records:\nRecords failed.\n')
# INSPECT failure degrades comparison and does not suppress rows.
check('inspect failure list',b'records',files=before_files(),fault=fault('read',12),output='Recovery records:\n'+listing(states=('missing','valid','missing'),match='unavailable')+'Records listed.\n')
# Disk primary result must survive failed/successful supplemental META.
for fn,at,mode in [('write',1,'short'),('linkat',1,'pre'),('linkat',1,'post'),('fsync',2,'pre'),('unlinkat',1,'pre'),('renameat',1,'pre'),('renameat',1,'post'),('fsync',4,'pre')]:
 raw=record(3,OLD,NEWID);changes={f'.vm-recovery/{NEWID}':None,record_path(2,NEWID):record(2,CURRENT,NEWID)}
 if fn in ['write','linkat','fsync','unlinkat']:changes[record_path(3,NEWID,True)]=raw[:-1] if fn=='write' else raw
 if fn!='write' and not(fn=='linkat' and mode=='pre'):changes[record_path(3,NEWID)]=raw
 if fn=='fsync' and at==4:changes.pop(record_path(3,NEWID,True),None)
 success=fn=='unlinkat';uncertain=(fn=='linkat' and mode=='post') or fn=='fsync' or (fn=='renameat' and mode=='post')
 result=0 if success else 8 if uncertain else 7
 if success or (fn=='renameat' and mode=='post') or (fn=='fsync' and at==4):changes['disk.img']=OLD
 cleanup='Cleanup pending.\n' if record_path(3,NEWID,True) in changes else ''
 check(f'disk commit fault {fn} {at} {mode}',f'recover-disk {ID} YES'.encode(),rows=(b'kept',),files=before_files(OLD),media=CURRENT,changes=changes,output=disk_notice(result,cleanup=cleanup),fault=fault(fn,11,at,mode),primary=result,stage=0 if result==0 else 10 if fn=='fsync' else 9 if fn=='renameat' else 7)
# Delete partial progress, all known files ordered exactly as the contract.
allrecords={record_path(k,temp=t):record(k,b'new\n' if k==1 else EMPTY) for k in [1,2,3] for t in [False,True]}
for at in range(1,8):
 removed=list(allrecords)[:at-1]
 out='Forget failed.\n'+(f'Deletion incomplete. Review records before retrying.\nRecovery ID: {ID}\n' if at>1 else '')
 check('delete partial '+str(at),f'forget {ID} YES'.encode(),files=allrecords,removed=removed,output=out,fault=fault('unlinkat',14,at),primary=7,stage=11)
# Actual confirmation snapshots are replayed into a new execution process.
# Only the external fixture changes; parser must consume the real prior flag/ID.
check('confirmed text then changed body',f'recover-text {ID} YES'.encode(),continuation='text query empty',files={record_path(1):b'bad'},output='Recover text failed.\n')
check('confirmed disk then changed before',f'recover-disk {ID} YES'.encode(),continuation='disk query',files=before_files(bytes(8192)),output='Recover disk failed.\nRecovery ID: none\nBefore record: unknown.\n')
check('confirmed forget then unknown item',f'forget {ID} YES'.encode(),continuation='forget query',files=body_files()|{f'.vm-recovery/{ID}/unknown':b'keep'},output='Forget failed.\n')
check('confirmed protection then changed backup',f'recover-text {ID} YES'.encode(),rows=(b'',),continuation='protection query 1',files=body_files()|body_files(b'changed\n',OTHER),output='Recover text failed.\nBack up current text first.\n')
# Reconfirming a different operation replaces the prior confirmation.
check('confirm replacement',f'forget {ID}'.encode(),continuation='text query empty',files=body_files(),output=forget_query,armed=3)
# List streaming reaches all 64 IDs and the terminating index without accumulation.
files={};lines='Recovery records:\n'
for i in range(64):
 ident=f'{i:016x}';files.update(body_files(ident=ident));lines+=listing(ident)
check('records 64 bound',b'records',files=files,output=lines+'Records listed.\n')
# Supplemental failures cannot rewrite the disk restore result.
changes=restored_records()
check('disk success META failure',f'recover-disk {ID} YES'.encode(),files=before_files(OLD),media=CURRENT,changes=changes,
 output=disk_notice(before='unknown.',cleanup='Cleanup status unavailable.\n'),fault=fault('read',3,2))
# C4/T6: result 8 retains the raw replacement temporary image.
changes=restored_records();changes.pop('disk.img');changes[f'.vm-disk-{NEWID}.tmp']=OLD
check('disk uncertain META failure',f'recover-disk {ID} YES'.encode(),files=before_files(OLD),media=CURRENT,changes=changes,
 output=disk_notice(8,before='unknown.',cleanup='Cleanup status unavailable.\n'),
 fault=fault('renameat',11,1,'uncertain')|{'RH_SECOND_FN':'read','RH_SECOND_OP':'3','RH_SECOND_AT':'2'})
# Stages before a new ID has been created still emit explicit none on execution.
check('disk create full',f'recover-disk {ID} YES'.encode(),files=before_files(OLD)|{f'.vm-recovery/{i:016x}':None for i in range(63)},media=CURRENT,
 output=disk_notice(7,before='unknown.',ident='none')+'Recovery records full. Review records before forgetting an ID.\n')
# Begin-restore failure retains the selected record and any independently published backup.
for fn,mode in [('read','short'),('malloc','pre'),('write','short'),('linkat','pre'),('linkat','post'),('fsync','pre'),('unlinkat','pre')]:
 at=2 if fn=='fsync' else 1
 changes={f'.vm-recovery/{NEWID}':None};raw=record(2,CURRENT,NEWID)
 if fn in ['write','linkat','fsync','unlinkat']:changes[record_path(2,NEWID,True)]=raw[:-1] if fn=='write' else raw
 uncertain=fn in ['fsync'] or (fn=='linkat' and mode=='post');success=fn=='unlinkat'
 if uncertain or success:changes[record_path(2,NEWID)]=raw
 if success:changes.update({record_path(3,NEWID):record(3,OLD,NEWID),'disk.img':OLD})
 cleanup='Cleanup pending.\n' if record_path(2,NEWID,True) in changes else ''
 check('disk begin '+fn+mode,f'recover-disk {ID} YES'.encode(),files=before_files(OLD),media=CURRENT,changes=changes,fault=fault(fn,10,at,mode),
 output=disk_notice(0 if success else 8 if uncertain else 7,before='current disk before restore.' if uncertain or success else 'unknown.',cleanup=cleanup),primary=0 if success else 8 if uncertain else 7,stage=0 if success else 10 if fn=='fsync' else 4)
# A temporary disk file is deleted only for its selected ID.
check('forget raw temporary',f'forget {ID} YES'.encode(),files=body_files()|{f'.vm-disk-{ID}.tmp':EMPTY,f'.vm-disk-{OTHER}.tmp':EMPTY},removed=[record_path(1),f'.vm-recovery/{ID}',f'.vm-disk-{ID}.tmp'],output='Record forgotten.\n')
# Full deletion can be uncertain after ID removal; partial reporting keeps its ID.
for fn,at in [('fsync',2),('close',4)]:
 check('delete removed ID uncertain '+fn,f'forget {ID} YES'.encode(),files=allrecords,
  removed=list(allrecords)+[f'.vm-recovery/{ID}'],fault=fault(fn,14,at),primary=8,stage=10,output=f'Forget uncertain.\nUse records to inspect.\nDeletion incomplete. Review records before retrying.\nRecovery ID: {ID}\n')
# A failed restore plus failed supplemental META retains failure and cleanup unknown.
changes={f'.vm-recovery/{NEWID}':None,record_path(2,NEWID):record(2,CURRENT,NEWID),record_path(3,NEWID,True):record(3,OLD,NEWID)[:-1]}
check('disk failed META failure',f'recover-disk {ID} YES'.encode(),files=before_files(OLD),media=CURRENT,changes=changes,
 output=disk_notice(7,before='unknown.',cleanup='Cleanup status unavailable.\n'),
 fault=fault('write',11,1,'short')|{'RH_SECOND_FN':'read','RH_SECOND_OP':'3','RH_SECOND_AT':'2'})
# Ordered streaming failure after a completed row never prints Records listed.
check('list fails after one row',b'records',files=body_files(ident=ZERO)|body_files(ident=ID),fault=fault('read',5,2),
 output='Recovery records:\n'+listing(ZERO)+'Records failed.\n')
# Normal OS boundaries verify the confirmation paths and explicit view release too.
for op,files,out,kind in [('recover-text',body_files(),text_query,1),('recover-disk',before_files(),disk_query,2),('forget',body_files(),forget_query,3)]:
 check('native query '+op,f'{op} {ID}'.encode(),files=files,output=out,armed=kind,native=True)
# The same valid representation is used when a newly created ID has numeric value zero.
changes=restored_records()
fixed={p.replace(NEWID,ZERO):(record(2,CURRENT,ZERO) if p==record_path(2,NEWID) else record(3,OLD,ZERO) if p==record_path(3,NEWID) else v) for p,v in changes.items()}
check('disk new zero ID',f'recover-disk {ID} YES'.encode(),files=before_files(OLD),media=CURRENT,changes=fixed,
 output=disk_notice(ident=ZERO),random_id=ZERO)
# Additions after the base nine cases are explicitly recorded in the ledger/log.
LEDGER.parent.mkdir(parents=True,exist_ok=True)
LEDGER.write_text(json.dumps(ledger,indent=2)+'\n')
print(f'disk editor recovery: {len(ledger)} cases passed ({sum(not x["native"] for x in ledger)} instrumented, {sum(x["native"] for x in ledger)} native)')
