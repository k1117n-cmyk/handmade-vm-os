"""Full console sessions, request faults, persistent media and monitor restart."""
from pathlib import Path
import subprocess,tempfile,sys
VM,BIN,HARNESS,ASM=(str(Path(p).resolve()) for p in sys.argv[1:5])
HEADER=b'HVFS'+bytes([1,9,16,8])+bytes(504)
EMPTY=HEADER+bytes(7680)
HELP=b'help: show commands\nmkfs YES: erase disk and initialize filesystem\nls: list names and lengths\nquit: exit\n'
BYE=b'Goodbye from fs inspect\nCPU halted.\n'
def entry(name,length):return b'\1'+name.ljust(32,b'\0')+length.to_bytes(2,'big')+bytes(29)
FIXTURE=HEADER+entry(b'memo.txt',0)+bytes(384)+entry(b'Z-1',512)+bytes(range(256))*28
LIST=b'memo.txt 0 bytes\nZ-1 512 bytes\n'
seen=set()
with tempfile.TemporaryDirectory(prefix='fs-inspect-') as directory:
 root=Path(directory);seed=root/'seed';seed.write_bytes(bytes([0xA5])*0x1382)
 def check(name,raw,media,notices,trace=(),after=None,fail_read=0,fail_write=0,eof=False,replace_at=0,replacement=None):
  assert name not in seen;seen.add(name)
  want=b''.join(b'FS> '+notice for notice in notices)+(b'FS> input EOF\n' if eof else b'FS> '+BYE)
  for instrumented in ([True] if fail_read or fail_write or replace_at else [False,True]):
   cwd=root/f'case-{len(seen)}-{instrumented}';cwd.mkdir();(cwd/'keep.txt').write_bytes(b'keep\0\xff')
   if media is not None:(cwd/'disk.img').write_bytes(media)
   state,tracefile=root/'state',root/'trace'
   cmd=[HARNESS,BIN,str(seed),str(state),str(fail_read),str(fail_write),str(tracefile)] if instrumented else [VM,BIN]
   if replace_at:
    replacement_file=root/'replacement';replacement_file.write_bytes(replacement)
    cmd += [str(replace_at),str(replacement_file)]
   r=subprocess.run(cmd,cwd=cwd,input=raw,capture_output=True,timeout=10)
   assert (r.returncode,r.stdout,r.stderr)==(0,want,b''),(name,instrumented,r,want)
   expected=media if after is None else after
   assert (cwd/'keep.txt').read_bytes()==b'keep\0\xff'
   assert {p.name for p in cwd.iterdir()}==({'disk.img','keep.txt'} if expected is not None else {'keep.txt'})
   if expected is not None:assert (cwd/'disk.img').read_bytes()==expected,name
   if instrumented:
    regs=list(map(int,state.read_bytes().split(b'\n',1)[0].split()))
    assert regs[8]==0x100000-(4 if eof else 0) and regs[9]>=0xFFFF4,(name,regs)
    assert tracefile.read_text().splitlines()==list(trace),(name,tracefile.read_text(),trace)
  print('fs I/O: '+name+' OK')
 reads=['R 0','R 1'];writes=['W '+str(i) for i in [*range(16),0]]
 for name,media,notice,tr in [('zero',bytes(8192),b'Invalid filesystem.\n',['R 0']),('empty',EMPTY,b'Empty.\n',reads),('fixture',FIXTURE,LIST,reads),('missing',None,b'Read failed.\n',['R 0']),('short',bytes(8191),b'Read failed.\n',['R 0']),('long',bytes(8193),b'Read failed.\n',['R 0']),('late invalid',HEADER+entry(b'good',1)+bytes(447)+b'\1'+bytes(7168),b'Invalid filesystem.\n',reads)]:
  check(name,b'ls\nquit\n',media,[notice],tr)
  check('inert '+name,b'help\nquit\n',media,[HELP])
 check('format then list',b'mkfs YES\nls\nquit\n',bytes([255])*8192,[b'Formatted.\n',b'Empty.\n'],writes+reads,EMPTY)
 for command in [b'',b'mkfs',b'mkfs yes',b'mkfs Yes',b'mkfs YES ',b' mkfs YES',b'mkfs  YES',b'mkfs YES extra',b'ls ',b' ls',b'ls x',b'help x',b'quit x',b'LS',b'\xff']:
  check('syntax '+repr(command),command+b'\nquit\n',FIXTURE,[b'Unknown command.\n'])
 for n in [1,126,127,128,300]:
  for eof in [False,True]:
   check(f'length {n} eof {eof}',b'x'*n+(b'' if eof else b'\nquit\n'),FIXTURE,[] if eof else [b'Input rejected.\n' if n>127 else b'Unknown command.\n'],eof=eof)
 for raw,notice in [(b'\0ls',b'Input rejected.\n'),(b'l\0s',b'Input rejected.\n'),(b'ls\0',b'Input rejected.\n'),(b'x'*128+b'\0',b'Input rejected.\n'),(b'\r',b'Unknown command.\n')]:
  check('control '+repr(raw),raw+b'\nhelp\nquit\n',FIXTURE,[notice,HELP])
 check('CRLF',b'help\r\nls\r\nquit\r\n',FIXTURE,[HELP,LIST],reads)
 for raw in [b'',b'mkfs YES',b'ls',b'quit\r',b'\0',b'x'*128]:check('EOF '+repr(raw),raw,FIXTURE,[],eof=True)
 for n in [1,2]:check(f'read failure {n}',b'ls\nhelp\nquit\n',FIXTURE,[b'Read failed.\n',HELP],reads[:n],fail_read=n)
 for n in range(1,18):
  # Nonzero media: writes before the injected failure zero precisely blocks 0..n-2.
  after=bytes(512*(n-1))+bytes([255])*(8192-512*(n-1))
  check(f'write failure {n}',b'mkfs YES\nls\nquit\n',bytes([255])*8192,[b'Format failed.\n',b'Invalid filesystem.\n'],writes[:n]+['R 0'],after=after,fail_write=n)
 check('repeat fresh mount',b'ls\n'*20+b'quit\n',FIXTURE,[LIST]*20,reads*20)
 check('read failure recovery',b'ls\nls\nquit\n',FIXTURE,[b'Read failed.\n',LIST],['R 0']+reads,fail_read=1)
 check('invalid then repaired media',b'ls\nls\nquit\n',bytes(8192),[b'Invalid filesystem.\n',b'Empty.\n'],['R 0']+reads,after=EMPTY,replace_at=2,replacement=EMPTY)
 check('success then corrupt media',b'ls\nls\nquit\n',FIXTURE,[LIST,b'Invalid filesystem.\n'],reads+['R 0'],after=bytes(8192),replace_at=3,replacement=bytes(8192))
 # Independent processes share the VM-formatted bytes, never a host-written canonical replacement.
 cwd=root/'restart';cwd.mkdir();(cwd/'disk.img').write_bytes(bytes([255])*8192)
 for raw,body in [(b'mkfs YES\nls\nquit\n',b'FS> Formatted.\nFS> Empty.\nFS> '+BYE),(b'ls\nquit\n',b'FS> Empty.\nFS> '+BYE)]:
  r=subprocess.run([VM,BIN],cwd=cwd,input=raw,capture_output=True)
  assert (r.returncode,r.stdout,r.stderr)==(0,body,b'') and (cwd/'disk.img').read_bytes()==EMPTY,r
 seen.add('direct restart');print('fs I/O: direct restart OK')
 raw=BIN.encode()+b'\nls\nquit\n'+BIN.encode()+b'\nls\nquit\nquit\n'
 want=b'Welcome to Handmade VM\n>'+ (b'FS> Empty.\nFS> '+BYE+b'>')*2+b'Goodbye from Handmade VM\n'
 r=subprocess.run([VM],cwd=cwd,input=raw,capture_output=True)
 assert (r.returncode,r.stdout,r.stderr)==(0,want,b'') and (cwd/'disk.img').read_bytes()==EMPTY,r
 seen.add('monitor restart');print('fs I/O: monitor restart OK')
 rebuilt=root/'rebuilt.bin';r=subprocess.run([ASM,'programs/fs-inspect.asm',str(rebuilt)],capture_output=True)
 assert r.returncode==0 and not r.stderr and rebuilt.read_bytes()==Path(BIN).read_bytes() and rebuilt.stat().st_size<=0x4000,r
 print(r.stdout.decode().strip())
 print(f'fs console I/O: {len(seen)} cases passed; stdout/stderr/exit/full media/guards/SP/request trace')
