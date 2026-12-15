"""Normal VM executable: selected view disposal at CLI/monitor boundaries."""
from pathlib import Path
import json,os,struct,subprocess,sys,tempfile,zlib
VM=str(Path(sys.argv[1]).resolve());OTHER='8899aabbccddeeff';OLD=bytes(range(256))*32
rows=[]
def word(n):return struct.pack('>I',n)
def fixture():
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=2;h[12:20]=int(OTHER,16).to_bytes(8,'big')
 h[20:24]=word(8192);h[24]=8;h[25:33]=b'memo.txt';h[56:60]=word(zlib.crc32(h+OLD));return h+OLD

def tree(root):return {str(p.relative_to(root)):p.read_bytes() for p in root.rglob('*') if p.is_file()}
endings={'halt':(0x01000000,b'CPU halted.\n'),'eof':(0x60000002,b'input EOF\n'),
 'unknown':(0xFF000000,b'unknown instruction: FF000000\n'),
 'register':(0x10F00000,b'invalid register: rd=R15 rs=R0\n'),
 'stack':(0x02000000,b'stack underflow\n')}
for mode in ('direct','monitor'):
 for ending,(opcode,output) in endings.items():
  if mode=='monitor' and ending=='eof':continue
  with tempfile.TemporaryDirectory(prefix='recovery-cli-') as tmp:
   root=Path(tmp);record=root/f'.vm-recovery/{OTHER}/before.rec';record.parent.mkdir(parents=True);record.write_bytes(fixture())
   (root/'disk.img').write_bytes(OLD);(root/'sentinel.txt').write_bytes(b'unchanged')
   req=bytearray(128);req[:4]=word(1);req[16:33]=OTHER.encode()+b'\0'
   program=bytearray(0x580);program[:16]=b''.join(word(n) for n in [0x40000009,0x40100500,0x60000010,opcode]);program[0x500:]=req
   (root/'first.bin').write_bytes(program)
   # Next launch writes through the old plain block service. A leaked BEFORE
   # view would reject it; both status output and all media bytes are checked.
   second=bytearray(0x900);second[:20]=b''.join(word(n) for n in [0x40000700,0x40100000,0x6000000F,0x60000000,0x01000000]);second[0x700:]=b'\xA5'*512
   (root/'second.bin').write_bytes(second);before=tree(root)
   if mode=='direct':
    r=subprocess.run([VM,'first.bin'],cwd=root,input=b'',capture_output=True,timeout=10)
    assert r.returncode==0 and r.stdout==output and r.stderr==b'',(mode,ending,r)
    assert tree(root)==before
    again=subprocess.run([VM,'second.bin'],cwd=root,input=b'',capture_output=True,timeout=10)
    assert again.returncode==0 and again.stdout==b'\0\nCPU halted.\n' and again.stderr==b'',again
    rawlog={'first_stdout':r.stdout.decode(),'restart_stdout':again.stdout.decode()}
   else:
    r=subprocess.run([VM],cwd=root,input=b'first.bin\nsecond.bin\nquit\n',capture_output=True,timeout=10)
    expected=b'Welcome to Handmade VM\n>'+output+b'>\0\nCPU halted.\n>Goodbye from Handmade VM\n'
    assert r.returncode==0 and r.stdout==expected and r.stderr==b'',(mode,ending,r,expected)
    rawlog={'stdout':r.stdout.decode()}
   after=dict(before);after['disk.img']=b'\xA5'*512+OLD[512:];assert tree(root)==after
   rows.append({'case':mode+'/'+ending,'exit_code':0,'stderr':'',**rawlog,'assertion':'complete file tree/bytes and stdout; plain write after view termination'})
   print('PASS',len(rows),mode,ending)
out=Path(sys.argv[2]);out.write_text(json.dumps({'host':list(os.uname()),'vm':VM,'case_count':len(rows),'cases':rows},indent=2)+'\n')
print(f'recovery CLI/monitor: {len(rows)} isolated cases passed; ledger {out}')
