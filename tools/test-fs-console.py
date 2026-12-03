"""Complete sessions on normal and instrumented VMs; never use the user's disk."""
from pathlib import Path
import subprocess,sys,tempfile
VM,BIN,HARNESS,ASM=(str(Path(p).resolve()) for p in sys.argv[1:5])
HEADER=b'HVFS'+bytes([1,9,16,8])+bytes(504)
EMPTY=HEADER+bytes(7680)
HELP=b'help: show commands\nmkfs YES: erase disk and initialize filesystem\nls: list names and lengths\nput name [text]: save one line\nget name: show one line\nrm name: remove a file\nquit: exit\n'
BYE=b'Goodbye from fs console\nCPU halted.\n'
READS=['R 0','R 1'];WRITES=['W '+str(i) for i in [*range(16),0]]
def entry(name,length):return b'\1'+name.ljust(32,b'\0')+length.to_bytes(2,'big')+bytes(29)
def file_image(text,name=b'a',slot=0):
 media=bytearray(EMPTY);media[512+64*slot:576+64*slot]=entry(name,len(text));media[1024+512*slot:1536+512*slot]=text.ljust(512,b'\0');return bytes(media)
seen=set()
with tempfile.TemporaryDirectory(prefix='fs-console-') as directory:
 root=Path(directory);seed=root/'seed';seed.write_bytes(bytes([0xA5])*0x1420)
 def check(name,raw,media,notices,trace=(),after=None,fr=0,fw=0,eof=False,replace=0,replacement=None):
  assert name not in seen;seen.add(name)
  want=b''.join(b'FS> '+n for n in notices)+(b'FS> input EOF\n' if eof else b'FS> '+BYE)
  for instrumented in ([True] if fr or fw or replace else [False,True]):
   cwd=root/f'{len(seen)}-{instrumented}';cwd.mkdir();(cwd/'keep.txt').write_bytes(b'keep\0\xff')
   if media is not None:(cwd/'disk.img').write_bytes(media)
   state,tr=root/'state',root/'trace'
   cmd=[HARNESS,BIN,str(seed),str(state),str(fr),str(fw),str(tr),'0x12345678'] if instrumented else [VM,BIN]
   if replace:
    rep=root/'replacement';rep.write_bytes(replacement);cmd += [str(replace),str(rep)]
   r=subprocess.run(cmd,cwd=cwd,input=raw,capture_output=True,timeout=20)
   assert (r.returncode,r.stdout,r.stderr)==(0,want,b''),(name,instrumented,r,want)
   expected=media if after is None else after
   assert (cwd/'keep.txt').read_bytes()==b'keep\0\xff'
   assert {p.name for p in cwd.iterdir()}==({'keep.txt','disk.img'} if expected is not None else {'keep.txt'})
   if expected is not None:assert (cwd/'disk.img').read_bytes()==expected,(name,'media')
   if instrumented:
    regs=list(map(int,state.read_bytes().split(b'\n',1)[0].split()))
    assert regs[8]==0x100000-(4 if eof else 0) and regs[9]>=0xFFFF4,(name,regs)
    assert tr.read_text().splitlines()==list(trace),(name,tr.read_text(),trace)
  print(f'fs52 I/O: {name} OK; requests={list(trace)}')
 for cmd in [b'',b' put a x',b'putx',b'getx',b'rmx',b'PUT a x',b'help x',b'help ',b'ls ',b'ls x',b'quit x',b'mkfs',b'mkfs yes',b'mkfs Yes',b'mkfs  YES',b'mkfs YES ',b'mkfs YES x',b'\xff']:
  check('unknown '+repr(cmd),cmd+b'\nquit\n',EMPTY,[b'Unknown command.\n'])
 for verb in [b'put',b'get',b'rm']:
  for suffix in [b'',b' ',b'  a',b' .a',b' a/',b' '+b'a'*32,b' "a"']:
   check('invalid '+repr(verb+suffix),verb+suffix+b'\nhelp\nquit\n',EMPTY,[b'Invalid name.\n',HELP])
 for verb in [b'get',b'rm']:
  for suffix in [b'a ',b'a b']:
   check('trailing '+repr(verb+suffix),verb+b' '+suffix+b'\nquit\n',EMPTY,[b'Invalid name.\n'])
 for text,body in [(b'',b'\n'),(b' ',b'\n'),(b'  a',b' a\n'),(b' hello  ',b'hello  \n'),(b' '+b'x'*63,b'x'*63+b'\n'),(b' \xff',b'\xff\n')]:
  media=file_image(body)
  check('put spacing '+repr(text),b'put a'+text+b'\nget a\nls\nquit\n',EMPTY,[b'Saved.\n',body,f'a {len(body)} bytes\n'.encode()],READS+['W 2','W 1']+READS+['R 2']+READS,after=media)
 check('text too long',b'put a '+b'x'*64+b'\nquit\n',EMPTY,[b'Text too long.\n'])
 check('name before body',b'put / '+b'x'*64+b'\nquit\n',EMPTY,[b'Invalid name.\n'])
 for n in [127,128,300]:
  check(f'input length {n}',b'x'*n+b'\nhelp\nquit\n',EMPTY,[b'Unknown command.\n' if n==127 else b'Input rejected.\n',HELP])
 # A valid-name long body of exactly 127 and 128 total bytes exercises order.
 for n in [127,128]:
  check(f'put input length {n}',b'put a '+b'x'*(n-6)+b'\nquit\n',EMPTY,[b'Text too long.\n' if n==127 else b'Input rejected.\n'])
 for raw in [b'put a he\0llo',b'\0',b'x'*128+b'\0']:
  check('NUL '+repr(raw),raw+b'\nhelp\nquit\n',EMPTY,[b'Input rejected.\n',HELP])
 check('CRLF',b'put a h\ri\r\nget a\r\nquit\r\n',EMPTY,[b'Saved.\n',b'hi\n'],READS+['W 2','W 1']+READS+['R 2'],after=file_image(b'hi\n'))
 for raw in [b'',b'put a hi',b'get a',b'rm a',b'mkfs YES',b'quit\r',b'\0',b'x'*128]:
  check('EOF '+repr(raw),raw,EMPTY,[],eof=True)
 for text in [b'\n',b'x'*63+b'\n',b'',b'x'*64+b'\n',b'a\nb\n',b'a\0b\n',b'a\rb\n',b'abc',b'\xff\n']:
  valid=1<=len(text)<=64 and text[-1:]==b'\n' and not any(c in text[:-1] for c in [0,10,13])
  check('display '+repr(text),b'get a\nquit\n',file_image(text),[text if valid else b'Invalid text.\n'],READS+['R 2'])
 for media,title,tr in [(None,'missing',['R 0']),(bytes(8191),'short',['R 0']),(bytes(8193),'long',['R 0']),(bytes(8192),'zero',['R 0']),(HEADER+bytes(511)+b'\1'+bytes(7168),'late directory',READS)]:
  for verb,notice in [(b'put a x',b'Save failed.\n'),(b'get a',b'Load failed.\n'),(b'rm a',b'Remove failed.\n')]:
   check(title+' '+repr(verb),verb+b'\nhelp\nquit\n',media,[notice,HELP],tr)
 for verb,notice,requests in [(b'put a x',b'Save failed.\n',READS+['W 2','W 1']),(b'get a',b'Load failed.\n',READS+['R 2']),(b'rm a',b'Remove failed.\n',READS+['W 1'])]:
  for n in range(1,4 if verb.startswith(b'get') else 3):
   check('read fault '+repr(verb)+str(n),verb+b'\nhelp\nquit\n',file_image(b'hi\n'),[notice,HELP],requests[:n],fr=n)
  for n in range(1,3 if verb.startswith(b'put') else 1 if verb.startswith(b'get') else 2):
   before=file_image(b'hi\n');after=before
   if verb.startswith(b'put') and n==2:
    after=bytearray(before);after[1024:1536]=b'x\n'+bytes(510);after=bytes(after)
   check('write fault '+repr(verb)+str(n),verb+b'\nhelp\nquit\n',before,[notice,HELP],READS+[x for x in requests if x.startswith('W')][:n],after=after,fw=n)
 for n in range(1,18):
  after=bytes(512*(n-1))+bytes([255])*(8192-512*(n-1))
  check(f'format failure {n}',b'mkfs YES\nls\nquit\n',bytes([255])*8192,[b'Format failed.\n',b'Invalid filesystem.\n'],WRITES[:n]+['R 0'],after=after,fw=n)
 check('format explicit',b'mkfs YES\nls\nquit\n',bytes([255])*8192,[b'Formatted.\n',b'Empty.\n'],WRITES+READS,after=EMPTY)
 full=HEADER+b''.join(entry(f'n{i}'.encode(),2) for i in range(8))+b'X\n'.ljust(512,b'\0')*8+bytes(3072)
 check('full new',b'put a x\nquit\n',full,[b'Save failed.\n'],READS)
 after=bytearray(full);after[512:576]=entry(b'n0',2);after[1024:1536]=b'z\n'+bytes(510)
 check('full overwrite',b'put n0 z\nget n0\nquit\n',full,[b'Saved.\n',b'z\n'],READS+['W 2','W 1']+READS+['R 2'],after=bytes(after))
 after=bytearray(file_image(b'old\n'));after[512:576]=entry(b'b',4);after[1024:1536]=b'new\n'+bytes(508)
 check('remove reuse',b'rm a\nput b new\nget b\nquit\n',file_image(b'old\n'),[b'Removed.\n',b'Saved.\n',b'new\n'],READS+['W 1']+READS+['W 2','W 1']+READS+['R 2'],after=bytes(after))
 check('missing',b'get a\nrm a\nquit\n',EMPTY,[b'Load failed.\n',b'Remove failed.\n'],READS*2)
 check('repair and remount',b'get a\nget a\nquit\n',bytes(8192),[b'Load failed.\n',b'hi\n'],['R 0']+READS+['R 2'],replace=2,replacement=file_image(b'hi\n'),after=file_image(b'hi\n'))
 check('corrupt and remount',b'get a\nget a\nquit\n',file_image(b'hi\n'),[b'hi\n',b'Load failed.\n'],READS+['R 2','R 0'],replace=4,replacement=bytes(8192),after=bytes(8192))
 # Separate real VM processes share guest-written bytes across restarts.
 cwd=root/'restart';cwd.mkdir();(cwd/'disk.img').write_bytes(bytes(8192))
 for raw,want,expected in [(b'mkfs YES\nput a hello\nquit\n',b'FS> Formatted.\nFS> Saved.\nFS> '+BYE,file_image(b'hello\n')),(b'get a\nput a x\nquit\n',b'FS> hello\nFS> Saved.\nFS> '+BYE,file_image(b'x\n')),(b'get a\nquit\n',b'FS> x\nFS> '+BYE,file_image(b'x\n'))]:
  r=subprocess.run([VM,BIN],cwd=cwd,input=raw,capture_output=True);assert (r.returncode,r.stdout,r.stderr)==(0,want,b'') and (cwd/'disk.img').read_bytes()==expected,r
 seen.add('direct restart new and overwritten');print('fs52 I/O: direct restart new and overwritten OK')
 raw=BIN.encode()+b'\nget a\nquit\n'+BIN.encode()+b'\nget a\nquit\nquit\n'
 want=b'Welcome to Handmade VM\n>'+ (b'FS> x\nFS> '+BYE+b'>')*2+b'Goodbye from Handmade VM\n'
 r=subprocess.run([VM],cwd=cwd,input=raw,capture_output=True);assert (r.returncode,r.stdout,r.stderr)==(0,want,b'') and (cwd/'disk.img').read_bytes()==file_image(b'x\n'),r
 seen.add('monitor restart');print('fs52 I/O: monitor restart OK')
 rebuilt=root/'rebuilt.bin';r=subprocess.run([ASM,'programs/fs-console.asm',str(rebuilt)],capture_output=True)
 assert r.returncode==0 and not r.stderr and rebuilt.read_bytes()==Path(BIN).read_bytes() and rebuilt.stat().st_size<=0x4000,r
 print(r.stdout.decode().strip());print(f'fs52 console I/O: {len(seen)} cases passed')
