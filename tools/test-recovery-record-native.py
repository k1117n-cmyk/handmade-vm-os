"""Normal bindings, actual host entropy, independent record bytes."""
from pathlib import Path
import subprocess,sys,tempfile,re,zlib
DRIVER=str(Path(sys.argv[1]).resolve())
def expected(identifier):
 h=bytearray(64);h[:8]=b'HVMREC01';h[8]=1;h[12:20]=int(identifier,16).to_bytes(8,'big')
 h[20:24]=(5).to_bytes(4,'big');h[24]=8;h[25:33]=b'memo.txt';payload=b'A\n\nB\n'
 h[56:60]=zlib.crc32(h+payload).to_bytes(4,'big');return bytes(h)+payload
for protected in [False,True]:
 with tempfile.TemporaryDirectory(prefix='recovery-native-') as tmp:
  root=Path(tmp);disk=bytes(range(256))*32;(root/'disk.img').write_bytes(disk)
  keep=root/'.vm-recovery/8899aabbccddeeff/body.rec'
  if protected:keep.parent.mkdir(parents=True);keep.write_bytes(b'keep existing bytes')
  r=subprocess.run([DRIVER],cwd=root,capture_output=True,timeout=20)
  assert r.returncode==0 and r.stderr==b'' and re.fullmatch(b'[0-9a-f]{16}\n',r.stdout),r
  identifier=r.stdout.decode().strip();body=root/f'.vm-recovery/{identifier}/body.rec'
  assert body.read_bytes()==expected(identifier)
  assert (root/'disk.img').read_bytes()==disk
  if protected:assert keep.read_bytes()==b'keep existing bytes'
  assert len(list((root/'.vm-recovery').rglob('body.rec')))==1+int(protected)
  assert not list((root/'.vm-recovery').rglob('.*.tmp'))
  print(f'PASS native {protected}: ID={identifier}; full bytes/CRC/GET/release/old data preserved')
print('recovery record native: 2 isolated actual-I/O cases passed')
