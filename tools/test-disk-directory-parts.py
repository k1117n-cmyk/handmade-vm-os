"""Fixtures/expectations are host bytes; every operation executes extracted VM code."""
from pathlib import Path
import subprocess,sys,tempfile
ASM,HARNESS=(str(Path(p).resolve()) for p in sys.argv[1:3])
SOURCE=Path('programs/fs-inspect.asm').read_text()
PARTS=SOURCE.split('; BEGIN_FS_PARTS\n')[1].split('; END_FS_PARTS')[0]
CONSTANTS=SOURCE.split('; END_FS_PARTS\n')[1]
HEADER=b'HVFS'+bytes([1,9,16,8])+bytes(504)
seen=set()
def entry(name=b'a',length=0):
    return b'\1'+name.ljust(32,b'\0')+length.to_bytes(2,'big')+bytes(29)
def image(directory=bytes(512)):
    return HEADER+directory+bytes(range(256))*28

def main():
 with tempfile.TemporaryDirectory(prefix='fs-parts-') as directory:
  root=Path(directory);cache={}
  def run(name,code,seed=None,disk=None,result=0,stdout=b'',trace=(),fail_read=0,fail_write=0,raw=b'',preserve=False,expected=None):
   assert name not in seen;seen.add(name)
   if code not in cache:
    src=root/f'{len(cache)}.asm';binary=src.with_suffix('.bin')
    src.write_text(code+'\nHALT\n'+PARTS+CONSTANTS)
    r=subprocess.run([ASM,str(src),str(binary)],capture_output=True);assert r.returncode==0,(name,r)
    cache[code]=binary
   seed=bytearray([0xA5]*0x1382) if seed is None else bytearray(seed)
   initial,out,tracefile=root/'seed',root/'state',root/'trace';initial.write_bytes(seed)
   media=root/'disk.img'
   if disk is None:media.unlink(missing_ok=True)
   else:media.write_bytes(disk)
   r=subprocess.run([HARNESS,str(cache[code]),str(initial),str(out),str(fail_read),str(fail_write),str(tracefile)],cwd=root,input=raw,capture_output=True,timeout=10)
   eof='fs_read_line' in code and b'\n' not in raw
   want=stdout+(b'input EOF\n' if eof else b'CPU halted.\n')
   assert (r.returncode,r.stdout,r.stderr)==(0,want,b''),(name,r,want)
   line,data=out.read_bytes().split(b'\n',1);regs=list(map(int,line.split()))
   if result is not None:assert regs[0]==result,(name,regs)
   actual_trace=tracefile.read_text().splitlines();assert actual_trace==list(trace),(name,actual_trace,trace)
   if 'fs_read_line' not in code:assert data[0x800:]==seed[0x800:],(name,'caller/input changed')
   if preserve:assert data==seed,(name,'changed seed')
   if expected is not None:assert data==expected,(name,'unexpected bytes')
   assert regs[8]==0x100000-(4 if eof else 0)
   print('fs parts: '+name+' OK')
   return data,regs,media.read_bytes() if media.exists() else None
  def validate(name,region,content,valid):
   seed=bytearray([0xA5]*0x1382);seed[region:region+512]=content
   return run(name,'CALLI validate_header' if region==0 else 'CALLI validate_directory',seed,result=int(not valid),preserve=True)
  validate('header canonical',0,HEADER,True)
  for offset in range(512):
   bad=bytearray(HEADER);bad[offset]^=1;validate(f'header corrupt byte {offset}',0,bad,False)
  validate('directory empty',512,bytes(512),True)
  for slot in range(8):
   for offset in range(64):
    bad=bytearray(512);bad[slot*64+offset]=2 if offset==0 else 1
    validate(f'free slot {slot} byte {offset}',512,bad,False)
  for state in [2,255]:validate(f'state {state}',512,bytes([state])+bytes(511),False)
  for n in [0,1,31,32]:validate(f'name length {n}',512,(b'\1'+b'a'*n).ljust(64,b'\0')+bytes(448),1<=n<=31)
  for pos in [0,1]:
   for ch in range(256):
    name=bytes([ch])+b'z' if pos==0 else b'a'+bytes([ch])+b'z'
    valid=(48<=ch<=57 or 65<=ch<=90 or 97<=ch<=122 or (pos==1 and ch in b'._-'))
    validate(f'name char {ch} position {pos}',512,entry(name)+bytes(448),valid)
  for offset in range(2,33):
   bad=bytearray(entry());bad[offset]=1;validate(f'name padding {offset}',512,bad+bytes(448),False)
  for offset in range(35,64):
   bad=bytearray(entry());bad[offset]=1;validate(f'reserved {offset}',512,bad+bytes(448),False)
  for length in [0,1,255,256,511,512,513,65535]:validate(f'length {length}',512,entry(length=length)+bytes(448),length<=512)
  for i in range(8):
   for j in range(i+1,8):
    d=bytearray(512);d[i*64:(i+1)*64]=entry(b'dup');d[j*64:(j+1)*64]=entry(b'dup')
    validate(f'duplicate {i} {j}',512,d,False)
  valid_dir=entry(b'memo.txt',0)+bytes(384)+entry(b'Z-1',512)
  validate('case sensitive',512,entry(b'a')+entry(b'A')+bytes(384),True)
  for value in range(513):run(f'decimal {value}',f'MOVI R0, {value}\nCALLI print_length',result=None,stdout=str(value).encode())
  cases=[('empty',bytes(512),b'Empty.\n'),('holes',valid_dir,b'memo.txt 0 bytes\nZ-1 512 bytes\n'),('one',entry(b'X',1)+bytes(448),b'X 1 bytes\n'),('eight',b''.join(entry(f'n{i}'.encode(),[0,1,255,256,511,512,3,10][i]) for i in range(8)),b''.join(f'n{i} {n} bytes\n'.encode() for i,n in enumerate([0,1,255,256,511,512,3,10])))]
  for name,d,stdout in cases:
   run('mount '+name,'CALLI fs_mount',disk=image(d),trace=['R 0','R 1'])
   _,regs,_=run('list '+name,'CALLI fs_list',disk=image(d),trace=['R 0','R 1'],stdout=stdout)
   assert regs[9]==0xFFFF4
  for proc in ['fs_mount','fs_list']:
   for n in [1,2]:run(f'{proc} read failure {n}',f'CALLI {proc}',disk=image(),trace=['R 0','R 1'][:n],result=1,fail_read=n)
   for title,media,tr,result in [('zero',bytes(8192),['R 0'],2),('missing',None,['R 0'],1),('short',bytes(8191),['R 0'],1),('long',bytes(8193),['R 0'],1),('late invalid',image(entry()+bytes(447)+b'\1'),['R 0','R 1'],2)]:
    run(proc+' '+title,'CALLI '+proc,disk=media,trace=tr,result=result)
  before=bytes([0xFF])*8192;writes=['W '+str(n) for n in [*range(16),0]]
  _,_,after=run('format all bytes','CALLI fs_format',disk=before,trace=writes)
  assert after==HEADER+bytes(8192-512)
  for n in range(1,18):
   run(f'format failure {n}','CALLI fs_format',disk=before,trace=writes[:n],fail_write=n,result=1)
  for a,b in [(b'',b''),(b'ls',b'ls'),(b'ls',b'lsX'),(b'lsX',b'ls'),(b'LS',b'ls'),(b'\xff',b'\xff')]:
   seed=bytearray([0xA5]*0x1382);seed[0x1300:0x1300+len(a)+1]=a+b'\0';seed[0x1340:0x1340+len(b)+1]=b+b'\0'
   run('compare '+repr((a,b)),'MOVI R1, 0x5300\nMOVI R2, 0x5340\nCALLI compare_command',seed,result=int(a==b),preserve=True)
  read_inputs=[b'',b'a',b'\r',b'\n',b'\r\n',b'ls\r\n',b'\0\n',b'a\0b\n',b'\xff\n']+[b'x'*n+s for n in [0,1,126,127,128,300] for s in [b'\n',b'']]+[b'x'*127+b'\r\n',b'x'*128+b'\0\n']
  for i,raw in enumerate(read_inputs):
   seed=bytearray([0xA5]*0x1382);expected=seed.copy();expected[0x1380:]=bytes(2);pos=0
   for ch in raw:
    if ch==10:expected[0x1300+pos]=0;break
    if ch==13:continue
    if ch==0:expected[0x1381]=1;continue
    if pos==127:expected[0x1380]=1;continue
    expected[0x1300+pos]=ch;pos+=1
   run(f'input {i}','CALLI fs_read_line',seed,result=None,raw=raw,expected=expected)
  old=Path('programs/block-demo.asm').read_text().split('compare_command:\n')[1].split('fill_pattern:')[0]
  new=PARTS.split('compare_command:\n')[1].split('validate_header:')[0]
  assert old.strip()==new.strip()
  print(f'fs guest parts: {len(seen)} cases passed; all case names above; guards/SP/I/O trace checked')
if __name__=='__main__':main()
