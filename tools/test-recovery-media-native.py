"""Normal bindings and host-generated IDs; independent complete record bytes."""
from pathlib import Path
import json,os,subprocess,sys,tempfile,struct,zlib
DRIVER=str(Path(sys.argv[1]).resolve());OLD=bytes(range(256))*32;NEW=bytes(v^255 for v in OLD)
def record(kind,payload,id):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=kind;h[12:20]=int(id,16).to_bytes(8,'big');h[20:24]=struct.pack('>I',len(payload));h[24]=8;h[25:33]=b'memo.txt';h[56:60]=struct.pack('>I',zlib.crc32(h+payload));return bytes(h)+payload
rows=[]
for missing in (False,True):
 with tempfile.TemporaryDirectory(prefix='recovery-media-native-') as d:
  root=Path(d);(root/'disk.img').write_bytes(OLD);(root/'unrelated.txt').write_bytes(b'sentinel')
  old=root/'.vm-recovery/8899aabbccddeeff';old.mkdir(parents=True);(old/'body.rec').write_bytes(record(1,b'old','8899aabbccddeeff'))
  result=subprocess.run([DRIVER]+(['missing'] if missing else []),cwd=root,stdout=subprocess.PIPE,stderr=subprocess.PIPE,check=True)
  a,b=result.stdout.decode().splitlines();assert len(a)==len(b)==16 and a!=b
  expected={'disk.img':OLD,'unrelated.txt':b'sentinel','.vm-recovery/8899aabbccddeeff/body.rec':record(1,b'old','8899aabbccddeeff')}
  for id,kinds in [(a,[(1,b'A\n\nB\n'),(2,OLD),(3,NEW)]),(b,[(3,OLD)] if missing else [(2,NEW),(3,OLD)])]:
   for k,data in kinds:expected[f'.vm-recovery/{id}/'+['','body.rec','before.rec','after.rec'][k]]=record(k,data,id)
  actual={str(p.relative_to(root)):p.read_bytes() for p in root.rglob('*') if p.is_file()}
  assert actual==expected,(missing,'file set/bytes')
  rows.append({'missing':missing,'saved':a,'restored':b,'files':{p:len(v) for p,v in expected.items()},'stdout':result.stdout.decode(),'stderr':result.stderr.decode()})
  print(f'PASS native media missing={missing}: real IDs, save/restore, all record/disk bytes, other ID preserved')
if len(sys.argv)>2:Path(sys.argv[2]).write_text(json.dumps({'host':os.uname().sysname,'cases':rows},indent=2)+'\n')
print('recovery media native: 2 isolated actual-I/O sequences passed')
