"""Independent fixtures for real VM block routing, child isolation and disposal.

No product CRC/record generator is used to construct expected files. Every
case compares the entire file tree and bytes, including unrelated sentinels.
"""
from pathlib import Path
import itertools,json,os,re,struct,subprocess,sys,tempfile,zlib
DRIVER=str(Path(sys.argv[1]).resolve())
NATIVE='--native' in sys.argv
OLD=bytes(range(256))*32
ID='0011223344556677';OTHER='8899aabbccddeeff';NAME=b'memo.txt'
ledger=[]
def word(n):return struct.pack('>I',n)
def record(kind,payload,identifier):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=kind
 h[12:20]=int(identifier,16).to_bytes(8,'big');h[20:24]=word(len(payload))
 h[24]=len(NAME);h[25:25+len(NAME)]=NAME;h[56:60]=word(zlib.crc32(h+payload))
 return bytes(h)+payload

def tree(root):
 return {str(p.relative_to(root)):('dir',) if p.is_dir() else ('file',p.read_bytes()) for p in root.rglob('*')}

def run(args):
 name='/'.join(map(str,args))
 with tempfile.TemporaryDirectory(prefix='recovery-vm-') as tmp:
  root=Path(tmp); files={'disk.img':OLD,'sentinel.txt':b'unchanged',
   f'.vm-recovery/{OTHER}/body.rec':record(1,b'other',OTHER),
   f'.vm-recovery/{OTHER}/before.rec':record(2,OLD,OTHER)}
  # Real child loaders consume these HALT programs; no inherited host context.
  for p in ['programs/run-child.bin','programs/editor.bin','programs/argument-editor.bin']:
   files[p]=word(0x01000000)
  for p,b in files.items():
   dst=root/p;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(b)
  if args[0]=='child-end':
   req=bytearray(128);req[:4]=word(1);req[16:33]=OTHER.encode()+b'\0'
   ending={'halt':0x01000000,'eof':0x60000002,'unknown':0xFF000000,'stack':0x02000000}[args[2]]
   program=bytearray(0x580)
   program[:16]=b''.join(word(n) for n in [0x40000009,0x40100500,0x60000010,ending])
   program[0x500:0x580]=req
   for p in ['programs/run-child.bin','programs/editor.bin','programs/argument-editor.bin']:(root/p).write_bytes(program)
  expected=tree(root)
  result=subprocess.run([DRIVER,*map(str,args)],cwd=root,input=b'',capture_output=True,
    env={**os.environ,'RH_RANDOM_ID':ID},timeout=15)
  assert result.returncode==0,(name,result.returncode,result.stdout,result.stderr)
  assert result.stderr==b'',(name,result.stderr)
  assert result.stdout.endswith(b'PASS VM routing/lifetime\n'),(name,result.stdout)
  if not NATIVE:assert re.search(rb'resources allocations=0 fds=0 opens=\d+ closes=\d+\n',result.stdout)
  if args[0]=='block' and args[1]==0 and args[2]==15 and args[3]<=0xFFE00 and args[4]<16:
   b=bytearray(OLD);b[512*args[4]:512*(args[4]+1)]=b'\xA5'*512;expected['disk.img']=('file',bytes(b))
  if args[0]=='end' and args[1]!=3:
   new=[p for p in (root/'.vm-recovery').iterdir() if p.name!=OTHER]
   assert len(new)==1 and re.fullmatch('[0-9a-f]{16}',new[0].name),(name,new)
   identifier=new[0].name
   if not NATIVE:assert identifier==ID
   base=f'.vm-recovery/{identifier}';expected[base]=('dir',)
   state=args[1]
   if state in (2,5,6):
    expected[base+'/body.rec']=('file',record(1,b'X\n',identifier))
    expected[base+'/before.rec']=('file',record(2,OLD,identifier))
   if state==4:expected[base+'/before.rec']=('file',record(2,OLD,identifier))
   # BEFORE_VIEW never creates a new ID.
  assert tree(root)==expected,(name,'file set or full bytes changed',tree(root).keys(),expected.keys())
  ledger.append({'case':name,'command':[DRIVER,*map(str,args)],'exit_code':0,
    'stdout':result.stdout.decode(),'stderr':result.stderr.decode(),'native':NATIVE,
    'assertions':'full guest memory; CPU preservation; view copies; all host file bytes; resources'})
  print(f'PASS {len(ledger)}: {name}')

for state,op in itertools.product(range(7),(14,15)):
 for at,block in [(0x7000,0),(0xFFE00,15),(0,1),(0xFFE01,0),(0xFFFFFFFF,0),(0x7000,16),(0x7000,0xFFFFFFFF)]:
  run(['block',state,op,at,block])
for shape,op in itertools.product(range(12),(6,8,11)) if '--block-only' not in sys.argv else ():run(['child',shape,op])
for op,end in itertools.product((6,8,11),('halt','eof','unknown','stack')) if '--block-only' not in sys.argv else ():run(['child-end',op,end])
for state,end in itertools.product((1,2,3,4,5,6),('halt','eof','unknown','register','stack','fetch','stopped')) if '--block-only' not in sys.argv else ():
 run(['end',state,end])
out=Path(sys.argv[2]);out.parent.mkdir(parents=True,exist_ok=True)
out.write_text(json.dumps({'case_count':len(ledger),'host':list(os.uname()),'native':NATIVE,'cases':ledger},indent=2)+'\n')
print(f'recovery VM routing/lifetime: {len(ledger)} isolated cases passed; ledger {out}')
