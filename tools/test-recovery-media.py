"""Stage 4 host-only media tests; independent records/CRC and expected bytes.

Every case has its own process and temporary directory. No VM/block routing.
The native build accepts the same wire protocol without fault substitutions.
"""
from pathlib import Path
import hashlib,json,os,re,struct,subprocess,sys,tempfile,zlib
DRIVER=str(Path(sys.argv[1]).resolve()); NATIVE='--native' in sys.argv
SIZE=0x100000;REQ=0x5900;BODY=0x5400
ID='0011223344556677';OTHER='8899aabbccddeeff';NAME=b'memo.txt';TEXT=b'A\n\nB\n'
OLD=bytes(range(256))*32;NEW=bytes(v^255 for v in OLD)
ledger=[];names=set();calls=0

def word(n):return struct.pack('>I',n)
def request(op,id=ID):
 q=bytearray(128);q[:4]=word(1);q[96:]=b'\xCC'*32
 if op not in (1,5,8,15):q[16:33]=id.encode()+b'\0'
 if op in (2,4):q[8:16]=word(BODY)+word(5 if op==2 else 512)
 if op==2:q[33:65]=NAME.ljust(32,b'\0')
 return q

def record(kind,payload,id=ID,name=NAME):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=kind;h[12:20]=int(id,16).to_bytes(8,'big')
 h[20:24]=word(len(payload));h[24]=len(name);h[25:25+len(name)]=name;h[56:60]=word(zlib.crc32(h+payload))
 return bytes(h)+payload

def raw_path(id=ID):return f'.vm-disk-{id}.tmp'

def path(kind,id=ID,temp=False):return f'.vm-recovery/{id}/'+('.' if temp else '')+['','body.rec','before.rec','after.rec'][kind]+('.tmp' if temp else '')
def snapshot(root):
 return {str(p.relative_to(root)):('link',os.readlink(p)) if p.is_symlink() else ('dir',) if p.is_dir() else ('file',p.read_bytes()) for p in root.rglob('*')}
def fault(fn,at=1,op=0,mode='pre'):return {'RH_FAULT_FN':fn,'RH_FAULT_AT':str(at),'RH_FAULT_OP':str(op),'RH_FAULT_MODE':mode}

class Case:
 def __init__(self,name,files=None,dirs=(),links=None,env=None):
  assert name not in names;names.add(name);self.name=name;self.temp=tempfile.TemporaryDirectory(prefix='recovery-media-');self.root=Path(self.temp.name)
  # A separate ID and host file are present in every case and must be preserved.
  files={'unrelated.txt':b'host sentinel',path(1,OTHER):record(1,b'other',OTHER),**(files or {})}
  for d in dirs:(self.root/d).mkdir(parents=True,exist_ok=True)
  for p,b in files.items():
   dst=self.root/p;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(b)
  for p,target in (links or {}).items():
   dst=self.root/p;dst.parent.mkdir(parents=True,exist_ok=True);dst.symlink_to(target)
  self.expected=snapshot(self.root);self.env={'RH_RANDOM_ID':ID,**(env or {})}
  self.proc=subprocess.Popen([DRIVER],cwd=self.root,env={**os.environ,**self.env},stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  self.state=self.failure=self.stage=self.owned=self.source=self.view=self.partial=0;self.original=self.edited=None
  self.row={'case':name,'start_state':0,'host':list(os.uname()),'fixture_generator':'record(): independent struct/zlib; OLD=i mod 256; NEW=OLD xor 255','mode':'native' if NATIVE else 'fault-enabled','environment':self.env,'fixture':{k:repr(v) if v[0]!='file' else hashlib.sha256(v[1]).hexdigest() for k,v in self.expected.items()},'calls':[]}
 def change(self,edits=None,remove=(),dirs=()):
  for p in remove:self.expected.pop(p)
  for p,b in (edits or {}).items():self.expected[p]=('file',b)
  for p in dirs:self.expected[p]=('dir',)
 def call(self,op,q=None,mode=0,result=0,state=None,stage=None,owned=None,source=None,view=None,original='keep',edited='keep',partial=None,
          edits=None,remove=(),dirs=(),aux=0,status=0,n=0,next_index=0,out_id=None,out_name=None,out_body=None,response=True,
          io_stage=0,missing=False,removed=False,id_removed=False,image=None,request_at=REQ):
  global calls
  starting_state=self.state
  q=request(7 if mode==3 else op) if q is None else q;m=bytearray(b'\xA5'*SIZE)
  if request_at<=SIZE-128:m[request_at:request_at+128]=q
  m[BODY:BODY+5]=TEXT
  if image is not None:m[0x6000:0x8000]=image
  e=bytearray(m)
  if state is not None:self.state=state
  for key,val in [('owned',owned),('source',source),('view',view),('partial',partial)]:
   if val is not None:setattr(self,key,val)
  if original!='keep':self.original=original
  if edited!='keep':self.edited=edited
  if mode==0:
   if result and not(op==5 and result==2):self.failure=result;assert stage is not None;self.stage=stage
   elif not result and op not in (3,4,5,8,12,13,15):self.failure=self.stage=0
   if response:
    e[request_at+96:request_at+128]=b''.join(word(v) for v in [n,status,aux,next_index,self.failure,self.stage,0,0])
    if out_id is not None:e[request_at+16:request_at+33]=out_id.encode()+b'\0'
    if out_name is not None:e[request_at+33:request_at+65]=out_name.ljust(32,b'\0')
    if out_body is not None:e[BODY:BODY+len(out_body)]=out_body
  elif mode==6:self.state=self.failure=self.stage=self.owned=self.source=self.view=self.partial=0;self.original=self.edited=None
  expected=[result,self.state,self.failure,self.stage,self.owned,self.source,self.view,int(self.original is not None),int(self.edited is not None),self.partial,io_stage,int(missing),int(removed),int(id_removed),int(self.original is not None)+int(self.edited is not None),0]
  self.change(edits,remove,dirs)
  allowed=[]
  if mode==0 and response:
   allowed.append([request_at+96,32])
   if out_id is not None:allowed.append([request_at+16,17])
   if out_name is not None:allowed.append([request_at+33,32])
   if out_body is not None:allowed.append([BODY,len(out_body)])
  helper={1:'read_disk',2:'read_disk',3:'replace_disk',4:'delete_known'}.get(mode)
  group='E/F' if 'RH_FAULT_FN' in self.env else 'A' if 'DISPATCH request' in self.name or 'invalid op' in self.name else 'C' if 'state and ownership' in self.name else 'D/F'
  stage_rows={1:'引数',2:'ID確保',3:'本文公開',4:'保存前媒体確保',5:'読取り/照合',6:'view write',7:'更新後媒体公開',8:'生の一時媒体',9:'実媒体置換/照合',10:'公開先同期/必要なclose',11:'削除'}
  injection={key:self.env[key] for key in self.env if key.startswith('RH_FAULT') or key.startswith('RH_SECOND')}
  if injection:
   injection['primary_real_api_called']=self.env.get('RH_FAULT_MODE') in ('post','short','corrupt','payload-mismatch','unsupported','unchanged','uncertain') or self.env.get('RH_FAULT_FN') in ('close','closedir')
  row={'operation':op,'start_state':starting_state,'driver_mode':mode,'helper':helper,'H5_group':group,'C4_row':stage_rows.get(stage or io_stage,'正常/状態拒否'),'injection':injection,'allowed_guest_ranges':allowed,'request_hex':bytes(q).hex(),'expected_header':expected,'expected_guest_sha256':hashlib.sha256(e).hexdigest(),'expected_files':{p:hashlib.sha256(v[1]).hexdigest() if v[0]=='file' else repr(v) for p,v in self.expected.items()}}
  self.row['calls'].append(row) # expectation exists before the invocation
  self.proc.stdin.write(word(op)+word(request_at)+word(mode)+m);self.proc.stdin.flush()
  raw=self.proc.stdout.read(68);assert len(raw)==68,(self.name,'driver stopped',self.proc.stderr.read())
  vals=struct.unpack('>17I',raw);actual=self.proc.stdout.read(SIZE);scratch=self.proc.stdout.read(8192)
  orig=self.proc.stdout.read(8192) if vals[7] else None;edit=self.proc.stdout.read(8192) if vals[8] else None
  assert list(vals[:16])==expected,(self.name,op,mode,vals,expected)
  assert actual==e,(self.name,'guest bytes',next(i for i,(a,b) in enumerate(zip(actual,e)) if a!=b))
  assert orig==self.original and edit==self.edited,(self.name,'view changed')
  assert snapshot(self.root)==self.expected,(self.name,'file/dir/link set or bytes',[(p, v[0]) for p,v in snapshot(self.root).items()],[(p,v[0]) for p,v in self.expected.items()])
  if mode in (1,2):
   wanted=OLD if result==0 and not missing else b'\xA5'*8192
   assert scratch==wanted,(self.name,'read_disk output was not atomic')
  row['actual_header']=list(vals);row['actual_guest_sha256']=hashlib.sha256(actual).hexdigest();calls+=1
 def close(self):
  self.proc.stdin.close();err=self.proc.stderr.read();code=self.proc.wait(timeout=10);assert code==0,(self.name,code,err)
  assert not self.proc.stdout.read()
  if not NATIVE:
   match=re.fullmatch(rb'resources allocations=0 fds=0 opens=(\d+) closes=(\d+) fired=(\d+) second=(\d+)\n',err)
   assert match and match[1]==match[2] and int(match[3])==int('RH_FAULT_FN' in self.env) and int(match[4])==int('RH_SECOND_FN' in self.env),(self.name,err)
  self.row['resource_log']=err.decode();ledger.append(self.row)
  print(f'PASS {len(ledger)}: {self.name}; {len(self.row["calls"])} calls; {err.decode().strip()}')
  self.temp.cleanup()

def simple(name,mode,files=None,env=None,links=None,dirs=(),**kw):
 c=Case(name,files,dirs,links,env);c.call(0 if mode else 15,mode=mode,**kw);c.close()
def save_start(c):
 c.call(1,state=1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}'])
 c.call(2,edits={path(1):record(1,TEXT)})
 c.call(6,state=2,view=1,original=OLD,edited=OLD,edits={path(2):record(2,OLD)})
def release(c):c.call(8,state=0,owned=0,source=0,view=0,original=None,edited=None)
def restore_start(c,missing=False):
 c.call(9,request(9,OTHER),state=3,source=1,view=2,original=OLD)
 c.call(1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}'])
 c.call(10,state=4,edits={} if missing else {path(2):record(2,NEW)})

# Helpers: real host files and failure-atomic out buffer.
for mode in (1,2):
 simple(f'READ valid {mode}',mode,{'disk.img':OLD},io_stage=5)
 simple(f'READ missing {mode}',mode,result=2 if mode==1 else 0,missing=mode==2,io_stage=5)
 for length in (0,8191,8193):simple(f'READ length {mode}/{length}',mode,{'disk.img':OLD[:length] if length<=8192 else OLD+b'x'},result=5,io_stage=5)
 simple(f'READ symlink {mode}',mode,links={'disk.img':'unrelated.txt'},result=6,io_stage=5)
 simple(f'READ directory {mode}',mode,dirs=['disk.img'],result=6,io_stage=5)
if not NATIVE:
 for fn,positions in [('fstatat',[1]),('openat',[1]),('fstat',[1,2]),('malloc',[1]),('read',[1]),('close',[1])]:
  for at in positions:
   for variant in (['pre','short'] if fn=='read' else ['pre']):simple(f'READ fault {fn}/{at}/{variant}',1,{'disk.img':OLD},env=fault(fn,at,mode=variant),result=7,io_stage=5)
 simple('READ invalid length close failure',1,{'disk.img':b'bad'},env=fault('close'),result=7,io_stage=5)
# Full media replacement is tested separately from record publication.
for present in (False,True):simple(f'REPLACE normal {present}',3,{'disk.img':OLD} if present else {},image=NEW,edits={'disk.img':NEW},io_stage=9)
simple('REPLACE target symlink',3,links={'disk.img':'unrelated.txt'},image=NEW,result=6,io_stage=8)
simple('REPLACE target directory',3,dirs=['disk.img'],image=NEW,result=6,io_stage=8)
simple('REPLACE preexisting temp',3,{raw_path():b'stale','disk.img':OLD},image=NEW,result=7,io_stage=8)
if not NATIVE:
 for fn,at in [('openat',1),('openat',2),('fstatat',1),('write',1),('fsync',1),('close',1),('fstatat',2),('openat',3),('fstat',1),('fstat',2),('read',1),('close',2),('renameat',1),('fsync',2),('fstatat',4),('openat',4),('fstat',3),('fstat',4),('malloc',1),('read',2),('close',3),('close',4)]:
  post= (fn=='fsync' and at==2) or (fn in ('fstatat','fstat','openat','read','close') and at>=dict(fstatat=4,fstat=3,openat=4,read=2,close=3)[fn]) or fn=='malloc'
  stage=10 if fn=='fsync' and at==2 else 9 if post or fn=='renameat' else 8
  no_temp=(fn=='openat' and at in (1,2)) or (fn=='fstatat' and at==1)
  variants=['pre','short','corrupt'] if fn=='read' else ['pre','short'] if fn=='write' else ['pre','post'] if fn=='renameat' else ['pre']
  for variant in variants:
   did_replace=post or (fn=='renameat' and variant=='post')
   changes={'disk.img':NEW} if did_replace else {}
   # Result 7 removes only the temporary created by this invocation.
   simple(f'REPLACE fault {fn}/{at}/{variant}',3,{'disk.img':OLD},env=fault(fn,at,mode=variant),image=NEW,result=8 if did_replace else 7,io_stage=stage,edits=changes)
if not NATIVE:
 # Complete dispatch normal save; the driver updates only the owned work copy.
 c=Case('SAVE full sequence',{'disk.img':OLD});save_start(c)
 c.call(7,mode=5,image=NEW,edited=NEW)
 c.call(7,state=0,owned=0,view=0,original=None,edited=None,edits={path(3):record(3,NEW),'disk.img':NEW})
 c.call(12,status=21,aux=1);c.call(13,status=21)
 c.call(14,remove=[path(k) for k in (1,2,3)]+[f'.vm-recovery/{ID}']);c.call(3,result=2,stage=5);c.close()
 for missing in (False,True):
  c=Case(f'RESTORE full sequence missing={missing}',{path(2,OTHER):record(2,OLD,OTHER),**({} if missing else {'disk.img':NEW})})
  restore_start(c,missing);c.call(11,state=0,owned=0,source=0,view=0,original=None,edits={path(3):record(3,OLD),'disk.img':OLD})
  c.call(12,status=16 if missing else 20,aux=1)
  c.call(13,request(13,OTHER),status=5);c.call(4,request(4,OTHER),n=5,out_name=NAME,out_body=b'other');c.close()
 # INSPECT mapping: good/bad/missing records, and disk missing/bad size.
 for which in ('before','after','both','neither','missing','size'):
  files={path(2):record(2,OLD),path(3):record(3,OLD if which=='both' else NEW)}
  if which!='missing':files['disk.img']=OLD if which in ('before','both') else NEW if which=='after' else b'x' if which=='size' else b'Z'*8192
  c=Case('INSPECT '+which,files);c.call(12,status=20,aux={'before':0,'after':1,'both':2,'neither':3,'missing':4,'size':5}[which]);c.close()
 for a,b,expected in [(None,None,5),(b'bad',b'bad',5),(None,record(3,OLD),0),(record(2,OLD),b'bad',0)]:
  files={'disk.img':OLD};status=0
  if a is not None:files[path(2)]=a;status|=(1 if a!=b'bad' else 2)<<2
  if b is not None:files[path(3)]=b;status|=(1 if b!=b'bad' else 2)<<4
  c=Case(f'INSPECT valid fallback {len(ledger)}',files,dirs=[f'.vm-recovery/{ID}']);c.call(12,result=expected,stage=5,status=status if not expected else 0,aux=(0 if a!=None and a!=b'bad' else 1) if not expected else 0);c.close()
 # Preflight rejection preserves ownership/view and all files.
 c=Case('DISPATCH state and ownership',{'disk.img':OLD});save_start(c)
 for op in (1,2,6,9,10,11,14):c.call(op,result=4,stage=1)
 c.call(7,request(7,OTHER),result=4,stage=1);c.call(13,result=4,stage=1)
 c.call(15,aux=2);release(c);c.call(15,aux=0);c.call(7,result=4,stage=1);c.call(6,mode=6);c.close()
 for at in (0xFFF80,0xFFF81,0xFFFFFFFF):
  c=Case('DISPATCH request boundary '+hex(at));c.call(15,request_at=at,result=0 if at==0xFFF80 else 1,stage=1,response=at==0xFFF80);c.close()
 for op in (0,16,0xFFFFFFFF):
  c=Case('DISPATCH invalid op '+str(op));c.call(op,q=request(15),result=1,stage=1,response=False);c.close()
 # SAVE/OPEN/RESTORE failure before changing the view.
 c=Case('BEGIN SAVE missing body',{'disk.img':OLD})
 c.call(1,state=1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}'])
 c.call(6,result=2,stage=5);release(c);c.close()
 # CREATE in occupied ID uses 32 collisions in the existing record suite.
 for disk,result in [(None,2),(b'bad',5)]:
  c=Case('BEGIN SAVE disk '+str(result),{} if disk is None else {'disk.img':disk})
  c.call(1,state=1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}']);c.call(2,edits={path(1):record(1,TEXT)})
  c.call(6,result=result,stage=4);release(c);c.close()
 for data,result in [(None,2),(b'bad',5)]:
  c=Case('OPEN BEFORE '+str(result),{} if data is None else {path(2):data})
  c.call(9,result=result,stage=5);c.close()
 # Publication/commit: each failure has independent file effects and response.
 if not NATIVE:
  for op in (6,10):
   for fn,at,mode in [('read',1,'short'),('malloc',1,'pre'),('write',1,'short'),('linkat',1,'pre'),('linkat',1,'post'),('fsync',2,'pre'),('unlinkat',1,'pre')]:
    if op==6 and fn in ('read','malloc'):at=2 # body record validation precedes media preparation
    c=Case(f'BEGIN fault {op}/{fn}/{at}/{mode}',{'disk.img':OLD if op==6 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==10 else {})},env=fault(fn,at,op,mode))
    if op==6:
     c.call(1,state=1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}']);c.call(2,edits={path(1):record(1,TEXT)})
    else:
     c.call(9,request(9,OTHER),state=3,source=1,view=2,original=OLD);c.call(1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}'])
    success=fn=='unlinkat';uncertain=fn=='fsync' or (fn=='linkat' and mode=='post');r=0 if success else 8 if uncertain else 7
    changes={};raw=record(2,OLD if op==6 else NEW)
    if fn in ('write','linkat','fsync','unlinkat'):changes[path(2,temp=True)]=raw[:-1] if fn=='write' else raw
    if uncertain or success:changes[path(2)]=raw
    c.call(op,result=r,stage=10 if fn=='fsync' else 4, state=(2 if op==6 else 4) if success else 6 if uncertain else 5,
           view=1 if success and op==6 else None,original=OLD if success and op==6 else 'keep',edited=OLD if success and op==6 else 'keep',edits=changes)
    c.call(15,aux=c.state);release(c);c.close()
  for op in (7,11):
   for fn,at,mode in [('write',1,'short'),('linkat',1,'pre'),('linkat',1,'post'),('fsync',2,'pre'),('unlinkat',1,'pre'),('renameat',1,'pre'),('renameat',1,'post'),('fsync',4,'pre')]:
    c=Case(f'COMMIT fault {op}/{fn}/{at}/{mode}',{'disk.img':OLD if op==7 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==11 else {})},env=fault(fn,at,op,mode))
    if op==7:save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
    else:restore_start(c)
    image=NEW if op==7 else OLD;raw=record(3,image);success=fn=='unlinkat'
    uncertain=(fn=='linkat' and mode=='post') or fn=='fsync' or (fn=='renameat' and mode=='post')
    changes={path(3,temp=True):raw[:-1] if fn=='write' else raw} if fn in ('write','linkat','fsync','unlinkat') else {}
    if fn!='write' and not(fn=='linkat' and mode=='pre'):changes[path(3)]=raw
    if fn=='fsync' and at==4:changes.pop(path(3,temp=True),None)
    replaced=success or (fn=='renameat' and mode=='post') or (fn=='fsync' and at==4)
    if replaced:changes['disk.img']=image
    st=10 if fn=='fsync' else 9 if fn=='renameat' else 7
    c.call(op,result=0 if success else 8 if uncertain else 7,stage=st,state=0 if success else 6 if uncertain else 5,
           owned=0 if success else None,source=0 if success else None,view=0 if success else None,original=None if success else 'keep',edited=None if success else 'keep',edits=changes)
    c.call(15,aux=c.state);release(c);c.close()
# Deletion preflight, known six items, partial retry, and ID removal sync.
allrecords={path(k,temp=t):record(k,TEXT if k==1 else OLD) for k in (1,2,3) for t in (False,True)}
for unknown in ('extra','subdir','symlink'):
 files={**allrecords,'disk.img':OLD};dirs=[];links={}
 extra=f'.vm-recovery/{ID}/extra'
 if unknown=='extra':files[extra]=b'x'
 elif unknown=='subdir':dirs=[extra]
 else:links[extra]='../../../unrelated.txt'
 c=Case('DELETE unknown '+unknown,files,dirs,links);c.call(13,result=6,stage=11);c.call(14,result=6,stage=11);c.close()
c=Case('DELETE all known',allrecords);c.call(13,status=21);c.call(14,remove=list(allrecords)+[f'.vm-recovery/{ID}']);c.close()
if not NATIVE:
 for at in range(1,8):
  c=Case('DELETE partial retry '+str(at),{**allrecords,'disk.img':OLD},env=fault('unlinkat',at,14));deleted=list(allrecords)[:at-1]
  c.call(14,result=7,stage=11,partial=int(at>1),aux=int(at>1),remove=deleted)
  # State status for remaining complete/temp records is independently assembled.
  status=sum((1 if path(k) not in deleted else 3 if path(k,temp=True) not in deleted else 0)<<(2*(k-1)) for k in (1,2,3))
  c.call(3,status=status,aux=int(at>1)|(2 if at<7 else 0),out_name=NAME if at<6 else b'')
  c.call(14,partial=0,remove=[p for p in allrecords if p not in deleted]+[f'.vm-recovery/{ID}']);c.close()
 for fn in ('fsync','close'):
  at=2 if fn=='fsync' else 4
  c=Case('DELETE id removed '+fn,allrecords,env=fault(fn,at,14))
  c.call(14,result=8,state=6,stage=10,partial=1,aux=1,remove=list(allrecords)+[f'.vm-recovery/{ID}'])
  c.call(3,result=2,stage=5);release(c);c.call(1,state=1,owned=1,partial=0,out_id=ID,dirs=[f'.vm-recovery/{ID}']);release(c);c.close()
# Dedicated record-reader failures inside INSPECT/DELETE_CHECK/OPEN before output.
if not NATIVE:
 for op in (9,12,13):
  for fn in ('openat','read','close','malloc','fstat','fstatat','closedir'):
   if op==9 and fn=='closedir':continue
   c=Case(f'REFERENCE failure {op}/{fn}',{path(2):record(2,OLD),'disk.img':OLD},env=fault(fn,op=op))
   c.call(op,result=7,stage=11 if op==13 else 5);c.close()

# Every header byte and payload CRC on media records, independently signed.
if not NATIVE:
 for offset in range(64):
  for resign in (False,True):
   if resign and offset in (25,26,27,28,29,30,31,32,56,57,58,59):continue
   for kind,op in ((2,9),(3,12)):
    raw=bytearray(record(kind,OLD));raw[offset]^=1
    if resign:raw[56:60]=bytes(4);raw[56:60]=word(zlib.crc32(raw))
    c=Case(f'MEDIA HEADER {kind}/{offset}/resign={resign}',{path(kind):raw,'disk.img':OLD})
    c.call(op,result=5,stage=5);c.close()
 for kind,op in ((2,9),(3,12)):
  for length in (0,63,64,8255,8257):
   raw=record(kind,OLD);raw=raw[:length] if length<len(raw) else raw+b'x'
   c=Case(f'MEDIA LENGTH {kind}/{length}',{path(kind):raw,'disk.img':OLD});c.call(op,result=5,stage=5);c.close()
  raw=bytearray(record(kind,OLD));raw[-1]^=1
  c=Case(f'MEDIA PAYLOAD CRC {kind}',{path(kind):raw,'disk.img':OLD});c.call(op,result=5,stage=5);c.close()
 # Fault positions of known-file deletion, including close after partial removal.
 for fn,at in [('openat',1),('openat',2),('openat',3),('openat',4),('openat',5),('fstatat',1),('fstatat',2),('fstat',1),('fstat',2),('fdopendir',1),('readdir',1),('closedir',1),('close',1),('close',2)]:
  c=Case(f'DELETE IO {fn}/{at}',allrecords,env=fault(fn,at,14))
  changed=(fn=='openat' and at in (4,5)) or (fn=='close' and at==2)
  c.call(14,result=7,stage=11,partial=int(changed),aux=int(changed),remove=list(allrecords) if changed else ())
  release(c);c.close()
if not NATIVE:
 c=Case('UNCERTAIN reference failure then release',{'disk.img':OLD},env={**fault('renameat',op=7,mode='post'),'RH_SECOND_FN':'read','RH_SECOND_OP':'12'})
 save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
 c.call(7,result=8,stage=9,state=6,edits={path(3):record(3,NEW),'disk.img':NEW})
 c.call(12,result=7,stage=5);c.call(15,aux=6);release(c);c.call(15,aux=0);c.close()
 c=Case('REPLACE short write plus close',{'disk.img':OLD},env={**fault('write',mode='short'),'RH_SECOND_FN':'close'})
 c.call(0,mode=3,image=NEW,result=7,io_stage=8,edits={});c.close()
 c=Case('REPLACE uncertain plus close',{'disk.img':OLD},env={**fault('renameat',mode='post'),'RH_SECOND_FN':'close','RH_SECOND_AT':'3'})
 c.call(0,mode=3,image=NEW,result=8,io_stage=9,edits={'disk.img':NEW});c.close()
 c=Case('DELETE partial plus close',allrecords,env={**fault('unlinkat',2,14),'RH_SECOND_FN':'close','RH_SECOND_OP':'14','RH_SECOND_AT':'2'})
 c.call(14,result=7,stage=11,partial=1,aux=1,remove=[path(1)]);release(c);c.close()
 # Missing current media and wrong size do not destroy an open restore source.
 c=Case('RESTORE rejects wrong current size',{path(2,OTHER):record(2,OLD,OTHER),'disk.img':b'bad'})
 c.call(9,request(9,OTHER),state=3,source=1,view=2,original=OLD)
 c.call(1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}']);c.call(10,result=5,stage=4);release(c);c.close()
 # Losing a view at VM shutdown is a dispose operation, not a commit.
 for restore in (False,True):
  c=Case(f'DISPOSE live view restore={restore}',{'disk.img':OLD if not restore else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if restore else {})})
  if restore:restore_start(c)
  else:save_start(c)
  c.call(0,mode=6);c.call(15,aux=0);c.close()
# Fixed per-operation positions: publication -> after verification -> raw file
# -> rename -> directory sync -> readback. Expected stages precede execution.
if not NATIVE:
 commit_faults=[]
 for at in range(1,11):
  stage=10 if at==3 else 7 if at<=6 else 8 if at<=8 else 9
  result=8 if at in (3,9,10) else 7
  effect='none' if at==1 else 'after-temp' if at==2 else 'raw' if at in (7,8) else 'replaced' if at>=9 else 'after'
  commit_faults.append(('close',at,'pre',result,stage,effect))
 for at in range(1,11):
  commit_faults.append(('openat',at,'pre',8 if at==10 else 7,7 if at<=6 else 8 if at<=9 else 9,
                        'none' if at<=3 else 'after' if at<=8 else 'raw' if at==9 else 'replaced'))
 for at in (1,2,3):commit_faults.append(('malloc',at,'pre',8 if at==3 else 7,9 if at==3 else 7,'none' if at==1 else 'after' if at==2 else 'replaced'))
 for at in (1,2,3):commit_faults.append(('read',at,'short',8 if at==3 else 7,7 if at==1 else 8 if at==2 else 9,'after' if at==1 else 'raw' if at==2 else 'replaced'))
 commit_faults.append(('write',2,'short',7,8,'raw-short'))
 for op in (7,11):
  for fn,at,variant,result,stage,effect in commit_faults:
   c=Case(f'COMMIT position {op}/{fn}/{at}',{'disk.img':OLD if op==7 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==11 else {})},env=fault(fn,at,op,variant))
   if op==7:save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
   else:restore_start(c)
   image=NEW if op==7 else OLD;edits={}
   if effect=='after-temp':edits[path(3,temp=True)]=record(3,image)
   if effect in ('after','raw','raw-short','replaced'):edits[path(3)]=record(3,image)
   if effect=='replaced':edits['disk.img']=image
   c.call(op,result=result,stage=stage,state=6 if result==8 else 5,edits=edits)
   c.call(15,aux=c.state);release(c);c.close()
 for op in (6,10):
  count=7 if op==6 else 4
  for at in range(1,count+1):
   c=Case(f'BEGIN close position {op}/{at}',{'disk.img':OLD if op==6 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==10 else {})},env=fault('close',at,op))
   if op==6:
    c.call(1,state=1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}']);c.call(2,edits={path(1):record(1,TEXT)})
   else:
    c.call(9,request(9,OTHER),state=3,source=1,view=2,original=OLD);c.call(1,owned=1,out_id=ID,dirs=[f'.vm-recovery/{ID}'])
   effect='before' if at==count else 'temp' if at==count-1 else 'none'
   changes={path(2):record(2,OLD if op==6 else NEW)} if effect=='before' else {path(2,temp=True):record(2,OLD if op==6 else NEW)} if effect=='temp' else {}
   c.call(op,result=8 if at==count else 7,stage=10 if at==count else 5 if op==6 and at<=3 else 4,state=6 if at==count else 5,edits=changes)
   release(c);c.close()
# Revised contracts: ID isolation, restart visibility, deletion and COMMIT boundary.
for stale in (raw_path(OTHER),'.vm-disk.tmp'):
 simple('REPLACE other temporary '+stale,3,{stale:b'untouched','disk.img':OLD},image=NEW,edits={'disk.img':NEW},io_stage=9)
for kind in ('symlink','directory'):
 c=Case('RAW rejects unsupported '+kind,{path(1):record(1,TEXT),'disk.img':OLD},
        dirs=[raw_path()] if kind=='directory' else (),links={raw_path():'unrelated.txt'} if kind=='symlink' else {})
 c.call(3,result=6,stage=5);c.call(13,result=6,stage=11);c.call(14,result=6,stage=11);c.close()
for contents in ({},allrecords):
 c=Case('RAW restart metadata '+str(len(contents)),{**contents,raw_path():NEW,raw_path(OTHER):b'other-raw','disk.img':OLD},dirs=[f'.vm-recovery/{ID}'])
 status=21 if contents else 0
 c.call(3,status=status,aux=2,out_name=NAME if contents else b'')
 c.call(5,request(5),status=status,aux=2,out_name=NAME if contents else b'',out_id=ID,next_index=1,n=2)
 c.call(13,status=status);c.call(14,remove=list(contents)+[raw_path(),f'.vm-recovery/{ID}']);c.close()
# Partial and mismatched-name bits must never escape through DELETE_CHECK 104.
c=Case('DELETE CHECK suppresses name mismatch',{path(1):record(1,TEXT),path(2):record(2,OLD,name=b'else.txt'),raw_path():NEW})
c.call(3,status=5,aux=6,out_name=NAME);c.call(13,status=5);c.close()
if not NATIVE:
 # First phase unsupported keeps view for an explicit second COMMIT.
 for op in (7,11):
  c=Case(f'COMMIT preflight unsupported {op}',{'disk.img':OLD if op==7 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==11 else {})},env=fault('fstatat',1,op,'unsupported'))
  if op==7:save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
  else:restore_start(c)
  image=NEW if op==7 else OLD
  c.call(op,result=6,stage=8);c.call(15,aux=2 if op==7 else 4)
  c.call(op,state=0,owned=0,source=0,view=0,original=None,edited=None,edits={path(3):record(3,image),'disk.img':image});c.close()
 for op in (7,11):
  # fstatat positions: preflight, publication (4), after read (3),
  # helper first target, raw read, final target. Target final = 11.
  for fn,at,variant,result,stage in [('read',1,'corrupt',5,7),('read',1,'payload-mismatch',5,7),('fstatat',11,'unsupported',6,8),('fstatat',9,'unsupported',6,8)]:
   c=Case(f'COMMIT boundary {op}/{fn}/{at}/{variant}',{'disk.img':OLD if op==7 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==11 else {})},env=fault(fn,at,op,variant))
   if op==7:save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
   else:restore_start(c)
   image=NEW if op==7 else OLD
   c.call(op,result=result,stage=stage,state=5,edits={path(3):record(3,image)})
   c.call(15,aux=5);c.call(op,result=4,stage=1);release(c);c.close()
 # Rename was attempted but proved unchanged; uncertain result preserves raw.
 for variant in ('unchanged','uncertain'):
  result=7 if variant=='unchanged' and sys.platform=='darwin' else 8
  c=Case('REPLACE attempted '+variant,{'disk.img':OLD},env=fault('renameat',mode=variant))
  c.call(0,mode=3,image=NEW,result=result,io_stage=9,edits={raw_path():NEW} if result==8 else {});c.close()
 for primary in ('write','renameat'):
  for second,second_at in [('unlinkat',1),('fsync',1 if primary=='write' else 2),('close',2 if primary=='write' else 3)]:
   variant='short' if primary=='write' else 'unchanged'
   c=Case(f'REPLACE cleanup secondary {primary}/{second}',{'disk.img':OLD},env={**fault(primary,mode=variant),'RH_SECOND_FN':second,'RH_SECOND_AT':str(second_at)})
   image=NEW[:-1] if primary=='write' else NEW
   c.call(0,mode=3,image=NEW,result=7,io_stage=8 if primary=='write' else 9,edits={raw_path():image} if second=='unlinkat' else {})
   c.close()
 # A failed cleanup is visible after release/dispose and removable explicitly.
 c=Case('RAW residual cleanup restart',{ 'disk.img':OLD},env={**fault('write',2,7,'short'),'RH_SECOND_FN':'unlinkat','RH_SECOND_AT':'2','RH_SECOND_OP':'7'})
 save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
 c.call(7,result=7,stage=8,state=5,edits={path(3):record(3,NEW),raw_path():NEW[:-1]})
 release(c);c.call(0,mode=6);c.call(3,status=21,aux=2,out_name=NAME);c.call(13,status=21)
 c.call(14,remove=[path(k) for k in (1,2,3)]+[raw_path(),f'.vm-recovery/{ID}']);c.close()
 # Retain ID until raw removal and working-directory sync/close are confirmed.
 for fn,at in [('unlinkat',7),('fsync',1),('close',3),('fsync',2),('close',4)]:
  c=Case(f'RAW DELETE fault {fn}/{at}',{**allrecords,raw_path():NEW,'disk.img':OLD},env=fault(fn,at,14))
  id_removed=(fn=='fsync' and at==2) or (fn=='close' and at==4)
  removed=list(allrecords)+([] if fn=='unlinkat' else [raw_path()])+([f'.vm-recovery/{ID}'] if id_removed else [])
  c.call(14,result=8 if id_removed else 7,state=6 if id_removed else 0,stage=10 if id_removed else 11,partial=1,aux=1,remove=removed)
  if id_removed:c.call(3,result=2,stage=5)
  else:
   c.call(3,status=0,aux=3 if fn=='unlinkat' else 1,out_name=b'');c.call(13)
   c.call(14,partial=0,remove=([raw_path()] if fn=='unlinkat' else [])+[f'.vm-recovery/{ID}'])
  c.close()
if not NATIVE:
 for op in (7,11):
  for variant in ('unchanged','uncertain'):
   result=7 if variant=='unchanged' and sys.platform=='darwin' else 8
   c=Case(f'COMMIT attempted {op}/{variant}',{'disk.img':OLD if op==7 else NEW,**({path(2,OTHER):record(2,OLD,OTHER)} if op==11 else {})},env=fault('renameat',1,op,variant))
   if op==7:save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
   else:restore_start(c)
   image=NEW if op==7 else OLD;edits={path(3):record(3,image)}
   if result==8:edits[raw_path()]=image
   c.call(op,result=result,stage=9,state=5 if result==7 else 6,edits=edits)
   c.call(15,aux=c.state);c.call(op,result=4,stage=1);release(c)
   c.call(0,mode=6);status=21 if op==7 else 20
   c.call(3,status=status,aux=2 if result==8 else 0,out_name=NAME);c.call(13,status=status)
   c.call(14,remove=[path(k) for k in ((1,2,3) if op==7 else (2,3))]+([raw_path()] if result==8 else [])+[f'.vm-recovery/{ID}']);c.close()
 for op in (7,11):
  for same_id in (False,True):
   c=Case(f'COMMIT existing raw {op}/same={same_id}',{'disk.img':OLD if op==7 else NEW,raw_path(ID if same_id else OTHER):b'stale',**({path(2,OTHER):record(2,OLD,OTHER)} if op==11 else {})})
   if op==7:save_start(c);c.call(7,mode=5,image=NEW,edited=NEW)
   else:restore_start(c)
   image=NEW if op==7 else OLD
   c.call(op,result=7 if same_id else 0,stage=8 if same_id else None,state=5 if same_id else 0,
          owned=None if same_id else 0,source=None if same_id else 0,view=None if same_id else 0,
          original='keep' if same_id else None,edited='keep' if same_id else None,
          edits={path(3):record(3,image),**({} if same_id else {'disk.img':image})})
   if same_id:
    c.call(op,result=4,stage=1);release(c);c.call(3,status=21 if op==7 else 20,aux=2,out_name=NAME)
   c.close()
 # A failure in the new final type inspection is before rename and cleans raw.
 for variant,result in [('pre',7),('unsupported',6)]:
  c=Case('REPLACE final target '+variant,{'disk.img':OLD},env=fault('fstatat',3,mode=variant))
  c.call(0,mode=3,image=NEW,result=result,io_stage=8);c.close()
 # Failure closing/syncing cleanup cannot replace the primary result/stage.
 c=Case('RAW DELETE preflight I/O retains all',{**allrecords,raw_path():NEW},env=fault('fstatat',9,14))
 c.call(14,result=7,stage=11);c.close()
out=Path(sys.argv[2]);out.parent.mkdir(parents=True,exist_ok=True)
out.write_text(json.dumps({'host':os.uname().sysname,'driver':DRIVER,'native':NATIVE,'case_count':len(ledger),'calls':calls,'cases':ledger},indent=2)+'\n')
print(f'recovery media: {len(ledger)} isolated cases / {calls} driver calls passed; ledger {out}')
