"""Isolated dependency rebuilds; this probe is not the future editor."""
from pathlib import Path
import subprocess, tempfile, shutil, os, json, sys
ROOT=Path(__file__).resolve().parents[1]
count=0
records=[]
def run(cmd,cwd):
 r=subprocess.run(cmd,cwd=cwd,capture_output=True,timeout=30)
 assert (r.returncode,r.stderr)==(0,b''),(cmd,r)
 return r
with tempfile.TemporaryDirectory(prefix='shared-fs-layout-') as directory:
 root=Path(directory)
 names=['Makefile','tools/small-asm.c','tools/small-asm-source.h','tools/shared-fs-probe.asm']
 parts=['programs/parts/'+p for p in ['fs-mount.asm','fs-file-ops.asm','fs-name-tables.asm']]
 for name in names+parts:
  dest=root/name;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(ROOT/name,dest)
 target='build/shared-fs-probe.bin'
 run(['make',target],root);binary=root/target;original=binary.read_bytes()
 for name in parts:
  # Only the modified fragment is newer; then unchanged make must be silent.
  stamp=binary.stat().st_mtime
  for source in names+parts+['tools/small-asm']:
   os.utime(root/source,(stamp-20,stamp-20))
  part=root/name;part.write_text(part.read_text()+'; dependency test\n')
  os.utime(part,(stamp-1,stamp-1))
  os.utime(binary,(stamp-2,stamp-2))
  result=run(['make',target],root)
  assert b'assembled ' in result.stdout and binary.read_bytes()==original,(name,result)
  again=run(['make',target],root);assert b'assembled ' not in again.stdout,(name,again)
  count+=1;print('PASS dependency '+name)
  records.append({'fragment':name,'rebuilt':True,'second_make_did_not_rebuild':True})
print(f'shared FS layout: {count} dependency cases passed; probe {len(original)} bytes')
if len(sys.argv)>1:Path(sys.argv[1]).write_text(json.dumps(records,indent=2)+'\n')
