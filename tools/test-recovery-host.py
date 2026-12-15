"""Stage 3: independent ABI/record fixtures, one process per named case."""
from pathlib import Path
import os, struct, subprocess, sys, tempfile, zlib, json, re, hashlib
DRIVER=str(Path(sys.argv[1]).resolve());SIZE=0x100000;REQ=0x5900;BODY=0x5400
ID='0011223344556677';OTHER='8899aabbccddeeff';NAME=b'memo.txt';TEXT=b'A\n\nB\n'
seen=set();ledger=[];calls=0

def word(n):return struct.pack('>I',n)
def request(op,identifier=ID,name=NAME,length=5,address=BODY,index=0):
 q=bytearray(128);q[:4]=word(1);q[96:]=b'\xCC'*32
 if op not in (1,5,8,15):q[16:33]=identifier.encode()+b'\0'
 if op==2:q[33:65]=name.ljust(32,b'\0')
 if op in (2,4):q[8:16]=word(address)+word(length)
 if op==5:q[68:72]=word(index)
 return q

def record(kind,payload,name=NAME,identifier=ID):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=kind;h[12:20]=int(identifier,16).to_bytes(8,'big')
 h[20:24]=word(len(payload));h[24]=len(name);h[25:25+len(name)]=name
 h[56:60]=word(zlib.crc32(h+payload));return bytes(h)+payload

def tree(root):
 return {str(p.relative_to(root)):(b'LINK:'+os.readlink(p).encode() if p.is_symlink() else p.read_bytes())
         for p in root.rglob('*') if p.is_symlink() or p.is_file()}

class Case:
 def __init__(self,name,files=None,dirs=(),env=None,fire=None):
  assert name not in seen;self.name=name;self.temp=tempfile.TemporaryDirectory(prefix='recovery-records-');self.root=Path(self.temp.name)
  for d in dirs:(self.root/d).mkdir(parents=True,exist_ok=True)
  for p,data in (files or {}).items():
   dst=self.root/p;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(data)
  self.env={'RH_RANDOM_ID':ID,**(env or {})};self.state=int(self.env.get('RH_INITIAL_STATE',0));self.failure=self.stage=0
  self.fire=('RH_FAULT_FN' in self.env) if fire is None else fire
  self.proc=subprocess.Popen([DRIVER],cwd=self.root,env={**os.environ,**self.env},stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  self.row={'case':name,'start_state':self.state,'initial_files':{p:v.hex() for p,v in (files or {}).items()},'environment':self.env,'calls':[]}
  self.io=0
  self.owned=int(self.env.get('RH_OWNED',self.state in (1,2,4,5,6)))
  self.allocations=2 if self.state in (2,5,6) else 1 if self.state in (3,4) else 0
  self.child=int(bool(self.owned or self.allocations or self.state in (3,4)))
 def call(self,op,q=None,at=REQ,payload=None,result=0,state=None,response=True,mode=0,
          n=0,status=0,aux=0,next_index=0,out_id=None,out_name=None,out_body=None,stage=None,unchanged=False):
  global calls
  q=request(op) if q is None else q;assert len(q)==128
  m=bytearray(b'\xA5'*SIZE)
  if at<=SIZE-128:m[at:at+128]=q
  if payload is not None:
   addr=int.from_bytes(q[8:12],'big');m[addr:addr+len(payload)]=payload
  before=bytes(m);files_before=tree(self.root)
  old_failure,old_stage=self.failure,self.stage
  if mode in (1,2,3):response=False
  handled=not(mode==0 and 1<=op<=15 and op not in (1,2,3,4,5,8,15))
  if not handled:response=False
  if mode==3:self.failure=self.stage=0
  elif handled and mode==0:
   if result and not(op==5 and result==2):self.failure=result;self.stage=stage if stage is not None else (1 if result in (1,4) else (2 if op==1 else 3 if op==2 else 5))
   elif result==0 and op not in (3,4,5,8,12,13,15):self.failure=self.stage=0
  expected={'result':result,'state':self.state if state is None else state,'failure':self.failure,'stage':self.stage,'response':response}
  e=bytearray(before)
  if response:e[at+96:at+128]=b''.join(word(v) for v in [n,status,aux,next_index,self.failure,self.stage,0,0])
  if out_id is not None:e[at+16:at+33]=out_id.encode()+b'\0'
  if out_name is not None:e[at+33:at+65]=out_name.ljust(32,b'\0')
  if out_body is not None:
   address=int.from_bytes(q[8:12],'big');e[address:address+len(out_body)]=out_body
  self.row['calls'].append({'operation':op,'mode':mode,'request_address':at,'request_hex':bytes(q).hex(),
                           'expected':expected,'outputs':{'n':n,'status':status,'aux':aux,'next':next_index,'id':out_id,'name_hex':None if out_name is None else out_name.hex(),'body_hex':None if out_body is None else out_body.hex()},
                           'expected_guest_sha256':hashlib.sha256(e).hexdigest()})
  self.proc.stdin.write(word(op)+word(at)+word(mode)+m);self.proc.stdin.flush()
  header=self.proc.stdout.read(48);assert len(header)==48,(self.name,'driver stopped',self.proc.stderr.read())
  values=struct.unpack('>12I',header);actual=self.proc.stdout.read(SIZE);assert len(actual)==SIZE,self.name
  assert values[:5]==(int(handled),result,expected['state'],self.failure,self.stage),(self.name,op,values,expected)
  if mode==3 or (mode==0 and op==8 and result==0):self.owned=self.child=self.allocations=0
  elif mode==0 and op==1 and out_id is not None and result in (0,8):self.owned=self.child=1
  assert values[5:9]==(self.owned,self.child,self.allocations,0),(self.name,'ownership/resources changed',values)
  assert actual==e,(self.name,op,'guest bytes differ',next(i for i,(a,b) in enumerate(zip(actual,e)) if a!=b))
  if not response and mode!=3:assert values[9]==self.io,(self.name,'preflight performed I/O',values)
  if unchanged or op not in (1,2):assert tree(self.root)==files_before,(self.name,'files changed')
  if 'disk.img' in files_before:assert (self.root/'disk.img').read_bytes()==files_before['disk.img']
  self.state=values[2];self.io=values[9];calls+=1
  self.row['calls'][-1]['actual_header_hex']=header.hex();self.row['calls'][-1]['actual_guest_sha256']=hashlib.sha256(actual).hexdigest()
  return values,out_id
 def files(self,expected):
  self.row.setdefault('expected_file_assertions',[]).append({p:v.hex() for p,v in expected.items()})
  assert tree(self.root)==expected,(self.name,'file set/bytes',tree(self.root).keys(),expected.keys())
 def close(self):
  self.proc.stdin.close();stderr=self.proc.stderr.read();code=self.proc.wait(timeout=10)
  assert self.proc.stdout.read()==b''
  assert code==0,(self.name,code,stderr)
  match=re.fullmatch(rb'resources allocations=0 fds=0 opens=(\d+) closes=(\d+) fired=(\d+) random=(\d+)\n',stderr)
  assert match and match[1]==match[2] and int(match[3])==int(self.fire),(self.name,stderr)
  self.row['resource_output']=stderr.decode();ledger.append(self.row);seen.add(self.name)
  print(f'PASS {len(seen)}: {self.name}; {len(self.row["calls"])} calls; '+stderr.decode().strip())
  self.temp.cleanup()

def simple(name,op,q=None,files=None,dirs=(),env=None,**kw):
 c=Case(name,files,dirs,env);c.call(op,q,**kw);c.close()

# Pure range/ABI preparation, including the not-yet-implemented operations.
for address,result in [(0xFFF80,0),(0xFFF81,1),(0xFFFFFFFF,1)]:
 simple('REQ '+hex(address),15,at=address,result=result,response=result==0)
for op in range(1,16):simple(f'ABI valid operation {op}',op,mode=1,response=False)
for op in (0,16,0xFFFFFFFF):simple(f'ABI invalid operation {op}',op,result=1,response=False)
for offset in [0,1,2,3,4,7,65,67,72,95]:
 q=request(15);q[offset]^=1;simple(f'ABI invalid field {offset}',15,q,result=1,response=False)
for op,offset in [(1,16),(3,33),(4,33),(5,16),(8,8),(15,68)]:
 q=request(op);q[offset]=1;simple(f'ABI unused field {op}/{offset}',op,q,result=1,response=False)
for address,length,result in [(0xFFE00,512,0),(0xFFE01,512,1),(REQ,1,1),(REQ-1,2,1),(REQ+127,1,1),(SIZE,0,0),(SIZE+1,0,1),(BODY,513,1)]:
 for op in (2,4):simple(f'BODY range {op}/{address}/{length}',op,request(op,address=address,length=length),mode=1,result=result,response=False)
for ident in ['0000000000000000','FFFFFFFFFFFFFFFF','a'*15,'g'*16]:
 q=request(3);q[16:33]=bytes(17);q[16:16+len(ident)]=ident.encode()
 simple('ID form '+ident,3,q,mode=1,result=0 if ident=='0000000000000000' else 1,response=False)
for name,valid in [(b'a'*31,True),(b'a'*32,False),(b'',False),(b'.a',False),(b'A._-9',True),(b'a/../b',False),(b'a\0b',False)]:
 simple('NAME '+repr(name),2,request(2,name=name),mode=1,result=int(not valid),response=False)
for index,result in [(0,0),(64,0),(65,1),(0xFFFFFFFF,1)]:simple(f'INDEX {index}',5,request(5,index=index),mode=1,result=result,response=False)
# H3's independent allowed-state table; state/ownership preflight only.
allowed={1:{0,3},2:{1},3:set(range(7)),4:set(range(7)),5:set(range(7)),6:{1},7:{2},8:set(range(7)),9:{0},10:{3},11:{4},12:set(range(7)),13:set(range(7)),14:{0},15:set(range(7))}
for state in range(7):
 for op in range(1,16):
  env={'RH_INITIAL_STATE':str(state)}
  if state==3 and op==10:env['RH_OWNED']='1'
  q=request(op,identifier='1122334455667788' if op in (13,14) else ID)
  simple(f'STATE {op}/{state}',op,q,env=env,mode=2,result=0 if state in allowed[op] else 4,response=False)
for op in (2,6,7,10,11):
 state={2:1,6:1,7:2,10:3,11:4}[op]
 simple(f'OWNER wrong ID {op}',op,request(op,identifier=OTHER),env={'RH_INITIAL_STATE':str(state),'RH_OWNED':'1'},mode=2,result=4,response=False)
for op in (6,7,9,10,11,12,13,14):simple(f'DEFERRED routing {op}',op,result=0xDEADBEEF,response=False)
# Stateful real record work, independent CRC and whole-file byte checks.
c=Case('normal records and lifetime',{'disk.img':bytes(range(256))*32})
c.call(1,state=1,out_id=ID);assert (c.root/'.vm-recovery'/ID).is_dir()
c.call(2,payload=TEXT);c.files({'disk.img':bytes(range(256))*32,f'.vm-recovery/{ID}/body.rec':record(1,TEXT)})
c.call(3,status=1,out_name=NAME);c.call(4,n=5,out_name=NAME,out_body=TEXT)
c.call(4,request(4,length=0),result=1,stage=1)
c.call(15,aux=1);c.call(8,state=0);c.call(15,aux=0)
c.call(1, result=7,stage=2);c.call(15,aux=0);c.call(0,mode=3,state=0);c.close()
for length in [0,1,511,512]:
 payload=bytes(i%256 for i in range(length));c=Case(f'PUT BODY length {length}',dirs=[f'.vm-recovery/{ID}'],env={'RH_INITIAL_STATE':'1'})
 c.call(2,request(2,length=length),payload=payload);c.files({f'.vm-recovery/{ID}/body.rec':record(1,payload)})
 c.call(4,request(4,length=length),n=length,out_name=NAME,out_body=payload)
 c.call(2,request(2,length=length),payload=payload,result=4,stage=5,unchanged=True);c.close()
for payload in [b'',TEXT]:
 simple('GET capacity0 '+repr(payload),4,request(4,length=0),files={f'.vm-recovery/{ID}/body.rec':record(1,payload)},result=0 if not payload else 1,n=0,out_name=NAME if not payload else None,out_body=b'' if not payload else None,stage=1)
raw=record(1,TEXT)
for offset in range(64):
 bad=bytearray(raw);bad[offset]^=1
 simple(f'RECORD corrupt header {offset}',4,files={f'.vm-recovery/{ID}/body.rec':bad},result=5)
# Re-sign malformed fields so a CRC mismatch cannot hide a missing field check.
for offset in list(range(25))+list(range(33,56))+list(range(60,64)):
 bad=bytearray(raw);bad[offset]^=1;bad[56:60]=bytes(4);bad[56:60]=word(zlib.crc32(bad))
 simple(f'RECORD field invalid with valid CRC {offset}',4,files={f'.vm-recovery/{ID}/body.rec':bad},result=5)
renamed=record(1,TEXT,name=b'other')
simple('RECORD valid different name',4,files={f'.vm-recovery/{ID}/body.rec':renamed},n=5,out_name=b'other',out_body=TEXT)
for kind in [2,3]:
 for length in [0,8191,8193]:
  simple(f'META media record length {kind}/{length}',3,files={f'.vm-recovery/{ID}/{"before" if kind==2 else "after"}.rec':record(kind,bytes(length))},status=2<<(2*(kind-1)),out_name=b'')
for label,bad in [('short',raw[:63]),('extra',raw+b'X'),('payload',raw[:-1]+b'Z'),('wrong ID',record(1,TEXT,identifier=OTHER)),('bad name CRC valid',record(1,TEXT,name=b'.bad'))]:
 simple('RECORD '+label,4,files={f'.vm-recovery/{ID}/body.rec':bad},result=5)
simple('GET independent other record',4,files={f'.vm-recovery/{ID}/body.rec':raw,f'.vm-recovery/{ID}/before.rec':b'bad'},n=5,out_name=NAME,out_body=TEXT)
for kind in [2,3]:
 simple(f'META kind {kind}',3,files={f'.vm-recovery/{ID}/{"before" if kind==2 else "after"}.rec':record(kind,bytes(range(256))*32)},status=1<<(2*(kind-1)),out_name=NAME)
simple('META name mismatch and temporary',3,files={f'.vm-recovery/{ID}/body.rec':raw,f'.vm-recovery/{ID}/after.rec':record(3,bytes(8192),name=b'other'),f'.vm-recovery/{ID}/.body.rec.tmp':raw},status=17,aux=6,out_name=NAME)
simple('META temporary only',3,files={f'.vm-recovery/{ID}/.body.rec.tmp':b'partial'},status=3,aux=2,out_name=b'')
simple('META unknown entry',3,files={f'.vm-recovery/{ID}/unknown':b'keep'},result=6)
simple('LIST empty absent root',5,result=2,n=0,next_index=0)
c=Case('LIST lexicographic and EOF',files={f'.vm-recovery/{OTHER}/body.rec':record(1,TEXT,identifier=OTHER),f'.vm-recovery/{ID}/body.rec':raw})
c.call(5,n=2,next_index=1,status=1,out_id=ID,out_name=NAME)
c.call(5,request(5,index=1),n=2,next_index=2,status=1,out_id=OTHER,out_name=NAME)
c.call(5,request(5,index=64),result=2,n=2,next_index=2);c.close()
for count in [63,64,65]:
 dirs=[f'.vm-recovery/{i:016x}' for i in range(count)];c=Case(f'ID limit {count}',dirs=dirs)
 c.call(1,result=0 if count==63 else 3,state=1 if count==63 else 0,out_id=ID if count==63 else None,stage=2)
 assert len(list((c.root/'.vm-recovery').iterdir()))==(64 if count==63 else count);c.close()
c=Case('ID collisions bounded32',dirs=[f'.vm-recovery/{ID}']);v,_=c.call(1,result=7,stage=2);assert v[10]==32;c.close()
for target in ['root','ID','body']:
 c=Case('SYMLINK '+target,dirs=['real'])
 if target=='root':(c.root/'.vm-recovery').symlink_to('real',target_is_directory=True);op=1
 else:
  (c.root/'.vm-recovery').mkdir();op=4
  if target=='ID':(c.root/'.vm-recovery'/ID).symlink_to('../real',target_is_directory=True)
  else:
   (c.root/'.vm-recovery'/ID).mkdir();(c.root/'.vm-recovery'/ID/'body.rec').symlink_to('../../real')
 c.call(op,result=6,stage=2 if op==1 else 5,unchanged=True);c.close()
# Single-boundary faults. A valid body/publication is checked independently.
for fn in ['fstatat','openat','fstat','fdopendir','readdir','closedir','random','mkdirat']:
 simple('CREATE fault '+fn,1,dirs=['.vm-recovery'],env={'RH_FAULT_FN':fn,'RH_FAULT_OP':'1'},result=7,stage=2)
c=Case('CREATE sync uncertainty',dirs=['.vm-recovery'],env={'RH_FAULT_FN':'fsync','RH_FAULT_OP':'1'})
c.call(1,result=8,state=6,stage=10,out_id=ID);c.call(15,aux=6);c.call(8,state=0);c.close()
for fn,mode in [('openat','pre'),('fstat','pre'),('malloc','pre'),('read','pre'),('read','short'),('close','post')]:
 c=Case('GET fault '+fn+'/'+mode,files={f'.vm-recovery/{ID}/body.rec':raw},env={'RH_INITIAL_STATE':'1','RH_FAULT_FN':fn,'RH_FAULT_OP':'4','RH_FAULT_MODE':mode})
 c.call(4,result=7,state=5,stage=5);c.call(15,aux=5);c.call(8,state=0);c.close()
for fn,mode,result,state,stage,complete,temp in [
 ('malloc','pre',7,5,3,False,False),('write','pre',7,5,3,False,True),('write','short',7,5,3,False,True),
 ('fsync','pre',7,5,3,False,True),('linkat','pre',7,5,3,False,True),('linkat','post',8,6,3,True,True),
 ('unlinkat','pre',0,1,0,True,True)]:
 c=Case('PUBLISH fault '+fn+'/'+mode,dirs=[f'.vm-recovery/{ID}'],env={'RH_INITIAL_STATE':'1','RH_FAULT_FN':fn,'RH_FAULT_OP':'2','RH_FAULT_MODE':mode})
 c.call(2,payload=TEXT,result=result,state=state,stage=stage)
 files={}
 if complete:files[f'.vm-recovery/{ID}/body.rec']=raw
 if temp:files[f'.vm-recovery/{ID}/.body.rec.tmp']=raw[:-1] if mode=='short' else b'' if fn=='write' and mode=='pre' else raw
 c.files(files)
 c.call(3,status=1 if complete else 3 if temp else 0,aux=2 if temp else 0,out_name=NAME if complete else b'')
 c.call(8,state=0);c.close()
c=Case('PUBLISH directory sync uncertainty',dirs=[f'.vm-recovery/{ID}'],env={'RH_INITIAL_STATE':'1','RH_FAULT_FN':'fsync','RH_FAULT_OP':'2','RH_FAULT_AT':'2'})
c.call(2,payload=TEXT,result=8,state=6,stage=10);c.files({f'.vm-recovery/{ID}/body.rec':raw,f'.vm-recovery/{ID}/.body.rec.tmp':raw});c.call(8,state=0);c.close()
c=Case('UNCERTAIN reference preserves uncertainty',files={f'.vm-recovery/{ID}/body.rec':raw},env={'RH_INITIAL_STATE':'6','RH_FAULT_FN':'read','RH_FAULT_OP':'4'})
c.call(4,result=7,state=6,stage=5);c.call(15,aux=6);c.call(8,state=0);c.call(15,aux=0);c.close()
# Missing/invalid records are META statuses only after every required close.
for position in range(1,16):
 simple(f'META close position {position}',3,files={f'.vm-recovery/{ID}/body.rec':raw},
        env={'RH_FAULT_FN':'close','RH_FAULT_OP':'3','RH_FAULT_AT':str(position)},result=7,stage=5)
for position in [4,5]:
 simple(f'META invalid record close position {position}',3,files={f'.vm-recovery/{ID}/body.rec':b'bad'},
        env={'RH_FAULT_FN':'close','RH_FAULT_OP':'3','RH_FAULT_AT':str(position)},result=7,stage=5)
for fn in ['fstatat','fdopendir','closedir','read','malloc']:
 simple('META fault '+fn,3,files={f'.vm-recovery/{ID}/body.rec':raw},
        env={'RH_FAULT_FN':fn,'RH_FAULT_OP':'3'},result=7,stage=5)
for position in [2,3]:
 simple(f'GET close position {position}',4,files={f'.vm-recovery/{ID}/body.rec':raw},
        env={'RH_FAULT_FN':'close','RH_FAULT_OP':'4','RH_FAULT_AT':str(position)},result=7,stage=5)
for position,stage,result,state,files in [(1,5,7,5,{}),(4,3,7,5,{f'.vm-recovery/{ID}/.body.rec.tmp':raw}),(5,10,8,6,{f'.vm-recovery/{ID}/body.rec':raw})]:
 c=Case(f'PUBLISH close position {position}',dirs=[f'.vm-recovery/{ID}'],env={'RH_INITIAL_STATE':'1','RH_FAULT_FN':'close','RH_FAULT_OP':'2','RH_FAULT_AT':str(position)})
 c.call(2,payload=TEXT,result=result,state=state,stage=stage);c.files(files);c.call(8,state=0);c.close()
c=Case('CREATE root sync uncertainty without ID',env={'RH_FAULT_FN':'fsync','RH_FAULT_OP':'1'})
c.call(1,result=8,state=6,stage=10);assert list((c.root/'.vm-recovery').iterdir())==[];c.call(8,state=0);c.close()
c=Case('CREATE ID close uncertainty',dirs=['.vm-recovery'],env={'RH_FAULT_FN':'close','RH_FAULT_OP':'1'})
c.call(1,result=8,state=6,stage=10,out_id=ID);c.call(8,state=0);c.close()
c=Case('OWNER rejection leaves owned ID usable',dirs=[f'.vm-recovery/{ID}'],env={'RH_INITIAL_STATE':'1'})
c.call(2,request(2,identifier=OTHER),payload=TEXT,result=4,stage=1,unchanged=True)
c.call(2,payload=TEXT);c.files({f'.vm-recovery/{ID}/body.rec':raw});c.close()
c=Case('BEFORE create preserves source and view',files={f'.vm-recovery/{OTHER}/before.rec':record(2,bytes(8192),identifier=OTHER)},env={'RH_INITIAL_STATE':'3'})
c.call(1,state=3,out_id=ID);c.call(1,result=4,state=3,stage=1,unchanged=True);c.call(8,state=0);c.close()
c=Case('Argument rejection preserves held resources',env={'RH_INITIAL_STATE':'2'})
c.call(4,request(4,address=REQ,length=1),result=1,response=False);c.call(8,state=0);c.close()
c=Case('Actual final body transfer',dirs=[f'.vm-recovery/{ID}'],env={'RH_INITIAL_STATE':'1'})
payload=bytes(range(256))*2;q=request(2,address=0xFFE00,length=512)
c.call(2,q,payload=payload);c.call(4,request(4,address=0xFFE00,length=512),n=512,out_name=NAME,out_body=payload);c.close()
simple('GET empty at end address',4,request(4,address=SIZE,length=0),files={f'.vm-recovery/{ID}/body.rec':record(1,b'')},out_name=NAME,out_body=b'')
simple('SCAN unknown root',5,files={'.vm-recovery/not-an-id':b'keep'},result=6,stage=5)
simple('LIST last index64',5,request(5,index=64),dirs=[f'.vm-recovery/{i:016x}' for i in range(64)],result=2,n=64,next_index=64)
if len(sys.argv)>2:Path(sys.argv[2]).write_text(json.dumps(ledger,indent=2)+'\n')
print(f'recovery record core: {len(seen)} named process cases, {calls} ABI calls passed')
