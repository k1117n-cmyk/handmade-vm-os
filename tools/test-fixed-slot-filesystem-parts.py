"""Run extracted guest code; fixtures and full-byte expectations are independent."""
from pathlib import Path
import subprocess,sys,tempfile,os
ASM,HARNESS=(str(Path(p).resolve()) for p in sys.argv[1:3])
SOURCE=Path('programs/fs-console.asm').read_text()
# Extract only the FS routines, leaving console dispatch outside the component.
BODY=SOURCE.split('; BEGIN_FS_PARTS\n')[1].split('; END_FS_PARTS')[0]
PARTS=BODY.split('; Console state:')[0]+'; 4680 buffer pointer'+BODY.split('; 4680 buffer pointer',1)[1]
CONSTANTS=SOURCE.split('; END_FS_PARTS\n')[1]
HEADER=b'HVFS'+bytes([1,9,16,8])+bytes(504)
READS=['R 0','R 1']
seen=set()
def entry(name=b'a',length=0):return b'\1'+name.ljust(32,b'\0')+length.to_bytes(2,'big')+bytes(29)
def image(d=bytes(512)):return HEADER+d+bytes(range(256))*28

def main():
 with tempfile.TemporaryDirectory(prefix='fs52-parts-') as directory:
  root=Path(directory);cache={}
  def run(name,proc='fs_put',media=None,text=b'',filename=b'a\0',value=0,result=0,trace=(),after=None,fr=0,fw=0,actual=None,seed=None,code=None,stdout=None,replace=0,replacement=None,out_r3=None,get_slot=0):
   assert name not in seen;seen.add(name)
   code=code or f'MOVI R0, 0x5000\nMOVI R1, 0x5200\nCALLI {proc}\nHALT\n'
   if code not in cache:
    src=root/f'{len(cache)}.asm';binary=src.with_suffix('.bin')
    src.write_text(code+'\n'+PARTS+CONSTANTS)
    r=subprocess.run([ASM,str(src),str(binary)],capture_output=True);assert r.returncode==0,(name,r)
    cache[code]=binary
   seed=bytearray([0xA5])*0x1420 if seed is None else bytearray(seed)
   seed[0x1000:0x1000+len(text)]=text
   seed[0x1200:0x1200+len(filename)]=filename
   initial,out,tr=root/'seed',root/'state',root/'trace';initial.write_bytes(seed)
   disk=root/'disk.img'
   if media is None:disk.unlink(missing_ok=True)
   else:disk.write_bytes(media)
   cmd=[HARNESS,str(cache[code]),str(initial),str(out),str(fr),str(fw),str(tr),str(value)]
   if replace:
    rep=root/'replacement';rep.write_bytes(replacement);cmd += [str(replace),str(rep)]
   env=os.environ.copy()
   if proc in ["fs_remove","fs_mount","validate_header","validate_directory","validate_fs_name","find_fs_entry"]:env["FS_ASSERT_R2_STABLE"]="1"
   r=subprocess.run(cmd,cwd=root,capture_output=True,timeout=20,env=env)
   assert (r.returncode,r.stdout,r.stderr)==(0,b'CPU halted.\n' if stdout is None else stdout,b''),(name,r)
   line,data=out.read_bytes().split(b'\n',1);regs=list(map(int,line.split()))
   assert regs[0]==result,(name,regs)
   assert regs[2]==(value if actual is None else actual),(name,'R2',regs[2],value,actual)
   if out_r3 is not None:assert regs[3]==out_r3,(name,'R3',regs[3],out_r3)
   assert tr.read_text().splitlines()==list(trace),(name,tr.read_text(),trace)
   expected=seed.copy()
   if proc=='fs_get' and result==0 and actual is not None:expected[0x1000:0x1000+actual]=media[1024+get_slot*512:1024+get_slot*512+actual]
   assert data[0xE00:]==expected[0xE00:],(name,'caller changed')
   if proc in ['validate_header','validate_directory','validate_fs_name','find_fs_entry']:
    assert data[:0x600]==seed[:0x600],(name,'helper changed header/directory/data')
   if after is None:after=media
   assert (disk.read_bytes() if disk.exists() else None)==after,(name,'media bytes')
   assert regs[8]==0x100000 and regs[9]>=0xFFFF4
   print(f'fs52 parts: {name} OK; requests={list(trace)} R0={regs[0]} R2={regs[2]} R3={regs[3]} SP={regs[8]:X} minSP={regs[9]:X}')
   return data,regs,after
  def put_expected(media,name,text,slot):
   out=bytearray(media);out[512+slot*64:576+slot*64]=entry(name,len(text));out[1024+slot*512:1536+slot*512]=text.ljust(512,b'\0');return bytes(out)
  # All lengths, all byte values, zero/FF/control payloads. put and get are
  # separate executions with independent seeds so no cached data can help.
  for pattern,label in [(bytes(range(256))*2,'ramp'),(bytes(512),'zero'),(bytes([255])*512,'ff')]:
   for n in range(513):
    text=pattern[:n];before=image();after=put_expected(before,b'a',text,0)
    run(f'{label} put {n}',media=before,text=text,value=n,trace=READS+['W 2','W 1'],after=after)
    run(f'{label} get {n}',proc='fs_get',media=after,value=n,actual=n,trace=READS+['R 2'])
  for value in [513,0xFFFFFFFF]:
   for proc in ['fs_put','fs_get']:run(f'{proc} invalid size {value}',proc,media=image(),value=value,result=1)
  for proc in ['fs_put','fs_get','fs_remove']:
   for name in [b'\0',b'a'*32,b'a'*31+b'\0',b'a\0\xff'+bytes(29),b'1\0',b'.a\0',b'a/\0',b'A._-9\0']:
    valid=(name in [b'a'*31+b'\0',b'a\0\xff'+bytes(29),b'1\0',b'A._-9\0'])
    media=image();after=put_expected(media,name.split(b'\0')[0],b'',0) if valid and proc=='fs_put' else media
    run(proc+' name '+repr(name),proc,media=media,filename=name,value=0,result=0 if valid and proc=='fs_put' else 1,trace=READS+(['W 2','W 1'] if proc=='fs_put' else []) if valid else [],after=after)
  # Exhaust the name byte grammar at first and subsequent positions.
  for pos in [0,1]:
   for ch in range(1,256):
    name=(b'a' if pos else b'')+bytes([ch])+b'z\0'
    valid=48<=ch<=57 or 65<=ch<=90 or 97<=ch<=122 or (pos==1 and ch in b'._-')
    run(f'name grammar {pos} {ch}',proc='validate_fs_name',filename=name,value=0x12345678,result=int(not valid))
  full=b''.join(entry(f'n{i}'.encode(),512) for i in range(8));base=image(full)
  for slot in range(8):
   name=f'n{slot}'.encode();text=b'X\0\r\n';after=put_expected(base,name,text,slot)
   run(f'overwrite slot {slot}',media=base,filename=name+b'\0',text=text,value=len(text),trace=READS+[f'W {2+slot}','W 1'],after=after)
   # get successful partial write leaves all other caller bytes untouched.
   run(f'get slot {slot}',proc='fs_get',media=after,filename=name+b'\0',value=512,actual=len(text),get_slot=slot,trace=READS+[f'R {2+slot}'])
   removed=bytearray(base);removed[512+slot*64:576+slot*64]=bytes(64);removed=bytes(removed)
   for v in [0,0xFFFFFFFF,0x12345678,0x80000000]:
    run(f'remove slot {slot} R2 {v}',proc='fs_remove',media=base,filename=name+b'\0',value=v,trace=READS+['W 1'],after=removed)
   run(f'reuse slot {slot}',media=removed,text=b'R',value=1,trace=READS+[f'W {2+slot}','W 1'],after=put_expected(removed,b'a',b'R',slot))
  run('full new rejected',media=base,result=1,trace=READS)
  holes=bytearray(full);holes[64:128]=bytes(64);holes[256:320]=bytes(64)
  run('lowest hole',media=image(holes),text=b'hi',value=2,trace=READS+['W 3','W 1'],after=put_expected(image(holes),b'a',b'hi',1))
  for proc in ['fs_put','fs_get','fs_remove']:
   media=put_expected(image(),b'a',b'abc',0)
   for n in [1,2]:run(f'{proc} read failure {n}',proc,media=media,value=2,result=1,trace=READS[:n],fr=n)
   for name,bad,tr in [('header',bytes(8192),['R 0']),('late directory',HEADER+entry(b'a',3)+bytes(447)+b'\1'+bytes(7168),READS),('duplicate',image(entry(b'a',1)+bytes(384)+entry(b'a',2)),READS)]:
    run(f'{proc} invalid {name}',proc,media=bad,value=2,result=1,trace=tr)
  for capacity in [0,1,255,256,511,512]:
   media=put_expected(image(),b'a',bytes(512),0)
   run(f'capacity {capacity}',proc='fs_get',media=media,value=capacity,result=int(capacity<512),actual=512 if capacity==512 else None,trace=READS+(['R 2'] if capacity==512 else []))
  for length in [0,1,255,256,511]:
   for offset in sorted({length,(length+511)//2,511}):
    media=bytearray(put_expected(image(),b'a',bytes(length),0));media[1024+offset]=1;media=bytes(media)
    run(f'bad padding length {length} offset {offset}',proc='fs_get',media=media,value=512,result=1,trace=READS+['R 2'])
  media=put_expected(image(),b'a',b'abc',0)
  run('get data read failure',proc='fs_get',media=media,value=512,result=1,trace=READS+['R 2'],fr=3)
  for n in [1,2]:
   after=media if n==1 else put_expected(media,b'a',b'XYZ',0)
   run(f'put write failure {n}',media=media,text=b'XYZ',value=3,result=1,trace=READS+['W 2','W 1'][:n],fw=n,after=after)
  for v in [0,0xFFFFFFFF,0x12345678,0x80000000]:
   seed=bytearray([0xA5])*0x1420;seed[:512]=HEADER;seed[512:1024]=entry()+bytes(448)
   for proc in ['validate_header','validate_directory','fs_mount','validate_fs_name','find_fs_entry']:
    run(f'{proc} R2 {v}',proc,media=image(entry()+bytes(448)),value=v,trace=READS if proc=='fs_mount' else [],seed=seed)
   for title,bad,fr,fw,tr in [('name',media,0,0,[]),('missing',image(),0,0,READS),('read0',media,1,0,['R 0']),('read1',media,2,0,READS),('header',bytes(8192),0,0,['R 0']),('directory',image(bytes(511)+b'\1'),0,0,READS),('write',media,0,1,READS+['W 1'])]:
    run(f'remove failure {title} R2 {v}',proc='fs_remove',media=bad,filename=b'\0' if title=='name' else b'a\0',value=v,result=1,fr=fr,fw=fw,trace=tr)
  for match,free,directory in [(0,1,entry()+bytes(448)),(8,0,bytes(512)),(8,8,full),(7,1,entry(b'other')+bytes(384)+entry())]:
   seed=bytearray([0xA5])*0x1420;seed[512:1024]=directory
   run(f'find result {match} {free}',proc='find_fs_entry',seed=seed,value=0xFFFFFFFF,result=match,out_r3=free)
  for proc in ['validate_header','validate_directory']:
   for v in [0,0xFFFFFFFF,0x12345678,0x80000000]:
    run(f'{proc} invalid R2 {v}',proc,value=v,result=1)
  malformed=bytearray(media);malformed[1535]=1;malformed=bytes(malformed)
  run('put replaces invalid old padding',media=malformed,text=b'x',value=1,trace=READS+['W 2','W 1'],after=put_expected(malformed,b'a',b'x',0))
  twice='MOVI R0, 0x5000\nMOVI R1, 0x5200\nCALLI fs_put\nMOVI R0, 0x5000\nMOVI R1, 0x5200\nCALLI fs_put\nHALT\n'
  for n in [1,2]:
   run(f'write failure then retry {n}',media=media,text=b'XYZ',value=3,code=twice,fw=n,trace=READS+['W 2','W 1'][:n]+READS+['W 2','W 1'],after=put_expected(media,b'a',b'XYZ',0))
  mount_twice='CALLI fs_mount\nCALLI fs_mount\nHALT\n'
  run('mount repaired after failure',proc='fs_mount',media=bytes(8192),value=0xFFFFFFFF,code=mount_twice,trace=['R 0']+READS,replace=2,replacement=image(),after=image())
  run('mount corrupt after success',proc='fs_mount',media=image(),value=0x80000000,code=mount_twice,result=2,trace=READS+['R 0'],replace=3,replacement=bytes(8192),after=bytes(8192))
  for filename,match in [(b'a\0',0),(b'A\0',1),(b'ab\0',2),(b'abc\0',8)]:
   seed=bytearray([0xA5])*0x1420;seed[512:1024]=entry(b'a')+entry(b'A')+entry(b'ab')+bytes(320)
   run('find case and prefix '+repr(filename),proc='find_fs_entry',seed=seed,filename=filename,result=match,value=0xFFFFFFFF,out_r3=3)
  print(f'fs52 guest parts: {len(seen)} cases passed')
if __name__=='__main__':main()
