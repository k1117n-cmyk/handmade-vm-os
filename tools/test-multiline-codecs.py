"""Execute exact Day 49 assembly parts and compare bytes, registers, guards and SP."""
from pathlib import Path
import subprocess,sys,tempfile
ASM,HARNESS=(str(Path(p).resolve()) for p in sys.argv[1:3])
text=Path('programs/stored-multiline-editor.asm').read_text()
parts=text.split('; BEGIN_STORAGE_PARTS\n',1)[1].split('; END_STORAGE_PARTS',1)[0]
seen=set()
def rows_image(rows):return b''.join(r.ljust(64,b'\0') for r in rows).ljust(512,b'\0')
def seed_for(rows):
 data=bytearray([0xA5]*0x803);data[0xC1]=len(rows);data[0x101:0x301]=rows_image(rows);return data
with tempfile.TemporaryDirectory(prefix='multiline-codecs-') as directory:
 root=Path(directory)
 def check(name,code,seed,expected,regs,ignore=()):
  assert name not in seen;seen.add(name)
  asm,binary,initial,dump=(root/p for p in ['part.asm','part.bin','seed','state'])
  asm.write_text(code+'\nHALT\n'+parts+'\ndefault_storage_name: .string "lines.txt"\n')
  r=subprocess.run([ASM,str(asm),str(binary)],capture_output=True,timeout=10);assert (r.returncode,r.stderr)==(0,b''),(name,r)
  assert binary.stat().st_size<0x1FFF;initial.write_bytes(seed)
  r=subprocess.run([HARNESS,str(binary),str(initial),str(dump)],capture_output=True,timeout=10)
  assert (r.returncode,r.stdout,r.stderr)==(0,b'CPU halted.\n',b''),(name,r)
  header,actual=dump.read_bytes().split(b'\n',1);values=list(map(int,header.split()))
  for a,b in ignore:expected[a:b]=actual[a:b]
  assert actual==expected,(name,[(hex(i+0x1FFF),a,b) for i,(a,b) in enumerate(zip(actual,expected)) if a!=b][:10])
  for reg,value in regs.items():assert values[reg]==value,(name,reg,values,value)
  assert values[8]==0x100000 and values[9]>=0xFFFF4,(name,values)
  print('multiline codec: '+name+' OK')
 for count in (0,1,7,8):
  for length in (0,1,62,63):
   rows=[bytes([65+i])*length for i in range(count)];seed=seed_for(rows);expected=seed.copy();payload=b''.join(row+b'\n' for row in rows)
   expected[0x401:0x401+len(payload)]=payload
   check(f'encode {count} rows length {length}','CALLI encode_lines',seed,expected,{0:0,2:len(payload)})
 vectors=[('zero',b'',[]),('one empty',b'\n',[b'']),('eight empty',b'\n'*8,[b'']*8),
  ('normal',b'alpha\nbeta\n',[b'alpha',b'beta']),('last empty',b'a\n\n',[b'a',b'']),
  ('maximum', (b'x'*63+b'\n')*8,[b'x'*63]*8),('511 bytes',(b'x'*63+b'\n')*7+b'y'*62+b'\n',[b'x'*63]*7+[b'y'*62]),
  ('literal bytes',b' \t\x01\x7F\x80\xFF"\\ \n',[b' \t\x01\x7F\x80\xFF"\\ ']),
  ('missing LF',b'abc',None),('missing final LF',b'a\nb',None),('CRLF',b'a\r\n',None),
  ('CR only',b'\r',None),('NUL body',b'a\0b\n',None),('NUL after LF',b'a\n\0',None),
  ('nine empty',b'\n'*9,None),('ninth body',b'\n'*8+b'a\n',None),('64-byte line',b'x'*64+b'\n',None),
  ('512 no LF',b'x'*512,None),('over capacity',b'x'*513,None)]
 for name,raw,rows in vectors:
  seed=seed_for([b'old',b'']);seed[0x401:0x401+min(len(raw),512)]=raw[:512];expected=seed.copy();valid=rows is not None
  if valid:expected[0x601:0x801]=rows_image(rows);expected[0x801]=len(rows)
  check('decode '+name,f'MOVI R2, {len(raw)}\nCALLI decode_lines',seed,expected,{0:int(not valid),2:len(raw)},() if valid else [(0x601,0x801)])
 for count in (0,1,7,8):
  rows=[bytes([65+i])*63 for i in range(count)];seed=seed_for([b'old']);seed[0x601:0x801]=rows_image(rows);seed[0x801]=count;expected=seed.copy()
  expected[0xC1]=count;expected[0x101:0x301]=rows_image(rows)
  check(f'commit {count} rows','CALLI commit_lines',seed,expected,{0:0,3:0x93,4:0x94,6:0x96,7:0x97})
 names=[b'',b' ',b'   ',b'a',b'a'*31,b'a'*32,b'a'*127,b'A0.z_-',b'  memo.txt   ',b'a b',b'.a',b'../a',b'a/b',b'a\\b',b'"a"',b'a\tb',b'\x80',b'a\xFF']
 for raw in names:
  value=raw.strip(b' ');normalized=value or b'lines.txt'
  good=(1<=len(normalized)<=31 and normalized[:1].isalnum() and all(c in b'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-' for c in normalized))
  seed=seed_for([b'keep']);seed[1:129]=(raw+b'\0').ljust(128,b'!');expected=seed.copy()
  if good:expected[0x301:0x321]=normalized.ljust(32,b'\0')
  check(f'name {raw!r}','MOVI R6, 0x2000\nCALLI prepare_storage_name',seed,expected,{0:int(not good)},() if good else [(0x301,0x321)])
 for position in (0,1):
  for ch in range(256):
   valid=(48<=ch<=57 or 65<=ch<=90 or 97<=ch<=122 or (position>0 and ch in (46,95,45)))
   seed=seed_for([b'keep'])
   check(f'character {ch} position {position}',f'MOVI R0, {ch}\nMOVI R5, {position}\nCALLI storage_name_character',seed,seed.copy(),
         {0:ch,1:0x91,2:0x92,5:position,6:0x96,7:int(valid)})
print(f'multiline codec: {len(seen)} cases passed; exact parts/memory/registers/stack checked')
