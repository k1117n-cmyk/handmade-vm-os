"""End-to-end expectations: console output, complete medium and guest state."""
from pathlib import Path
import subprocess
import tempfile
import sys
VM,BIN,CREATOR,ASM,HARNESS=(str(Path(p).resolve()) for p in sys.argv[1:6])
PATTERN=bytes(range(256))*2
HELP=b'help: show commands\nwrite: write pattern to block 15\nread: verify pattern in block 15\nquit: exit\n'
GOODBYE=b'Goodbye from block demo\nCPU halted.\n'
seen=set()
def expected(raw,disk):
    data=bytearray([0xA5])*0x282;output=b''
    lines=raw.split(b'\n')
    for i,line in enumerate(lines):
        complete=i<len(lines)-1
        output+=b'Block> '
        content=line.replace(b'\r',b'');nul=b'\0' in content
        content=content.replace(b'\0',b'')
        data[0x280:]=bytes([len(content)>127,nul])
        saved=content[:127];data[512:512+len(saved)]=saved
        if not complete:return output+b'input EOF\n',disk,bytes(data),True
        data[512+len(saved)]=0
        if nul or len(content)>127:output+=b'Input rejected.\n';continue
        if content==b'quit':return output+GOODBYE,disk,bytes(data),False
        if content==b'help':output+=HELP;continue
        if content==b'write':
            data[:512]=PATTERN
            if disk is not None and len(disk)==8192:
                disk=disk[:7680]+PATTERN;output+=b'Written: block 15, 512 bytes.\n'
            else:output+=b'Write failed.\n'
            continue
        if content==b'read':
            if disk is None or len(disk)!=8192:output+=b'Read failed.\n'
            else:
                data[:512]=disk[7680:]
                output+=b'Read verified: block 15, 512 bytes.\n' if disk[7680:]==PATTERN else b'Read mismatch.\n'
            continue
        output+=b'Unknown command.\n'
    raise AssertionError('unreachable')
with tempfile.TemporaryDirectory(prefix='block-io-') as directory:
    root=Path(directory)
    seed,state=root/'seed',root/'state';seed.write_bytes(bytes([0xA5])*0x282)
    def run_case(name,raw,disk):
        assert name not in seen;seen.add(name)
        stdout,after,data,eof=expected(raw,disk)
        for instrumented in [False,True]:
            cwd=root/f'case-{len(seen)}-{int(instrumented)}';cwd.mkdir()
            (cwd/'keep.txt').write_bytes(b'preserve\0\xff')
            if disk is not None:(cwd/'disk.img').write_bytes(disk)
            cmd=[HARNESS,BIN,str(seed),str(state)] if instrumented else [VM,BIN]
            r=subprocess.run(cmd,cwd=cwd,input=raw,capture_output=True,timeout=10)
            assert (r.returncode,r.stdout,r.stderr)==(0,stdout,b''),(name,instrumented,r,stdout)
            assert {p.name for p in cwd.iterdir()}==({'keep.txt','disk.img'} if after is not None else {'keep.txt'}),name
            assert (cwd/'keep.txt').read_bytes()==b'preserve\0\xff'
            if after is not None:assert (cwd/'disk.img').read_bytes()==after,name
            if instrumented:
                header,actual=state.read_bytes().split(b'\n',1);values=list(map(int,header.split()))
                assert actual==data,(name,[(hex(i+0x5000),a,b) for i,(a,b) in enumerate(zip(actual,data)) if a!=b][:10])
                assert values[8]==0x100000-(4 if eof else 0) and values[9]==0xFFFFC
    zero=bytes(8192);pattern=zero[:7680]+PATTERN
    base=[('quit',b'quit\n'),('help',b'help\nquit\n'),('write/read',b'write\nread\nquit\n'),('read',b'read\nquit\n'),('eof',b''),('partial write',b'write'),('unknown',b'bad\nquit\n'),('empty',b'\nquit\n'),('read EOF',b'read\n')]
    for title,raw in base:
        for media_name,media in [('missing',None),('zero',zero),('pattern',pattern)]:run_case(title+' '+media_name,raw,media)
    for n in [0,8191,8193]:run_case('bad size '+str(n),b'write\nread\nhelp\nquit\n',bytes(n))
    for offset in [0,1,255,256,510,511]:
        corrupt=bytearray(pattern);corrupt[7680+offset]^=1
        run_case('mismatch '+str(offset),b'read\nwrite\nread\nquit\n',bytes(corrupt))
    for command in [b' write',b'write ',b'write 15',b'READ',b'help x',b'quit x',b'read\t',b'\xff']:
        run_case('syntax '+repr(command),command+b'\nquit\n',pattern)
    for n in [1,126,127,128,300]:
        for suffix in [b'\nquit\n',b'']:
            run_case('length '+repr((n,suffix)),b'x'*n+suffix,pattern)
    for raw in [b'\0write\n',b'wr\0ite\n',b'write\0\n',b'x'*128+b'\0\n',b'read\r\n',b'\r\n',b'write\r',b'quit\r\n']:
        run_case('controls '+repr(raw),raw+(b'quit\n' if raw.endswith(b'\n') else b''),zero)
    run_case('repeat',b'write\nread\n'*30+b'quit\n',zero)
    # Distinct processes, same persistent image; no helper manufactures saved bytes.
    cwd=root/'restart';cwd.mkdir();(cwd/'disk.img').write_bytes(zero)
    for raw in [b'write\nquit\n',b'read\nquit\n']:
        stdout,after,_,_=expected(raw,(cwd/'disk.img').read_bytes())
        r=subprocess.run([VM,BIN],cwd=cwd,input=raw,capture_output=True,timeout=10)
        assert (r.returncode,r.stdout,r.stderr)==(0,stdout,b'') and (cwd/'disk.img').read_bytes()==after
    seen.add('restart')
    cwd=root/'monitor';cwd.mkdir();(cwd/'disk.img').write_bytes(zero)
    raw=BIN.encode()+b'\nwrite\nquit\n'+BIN.encode()+b'\nread\nquit\nquit\n'
    want=b'Welcome to Handmade VM\n>'+expected(b'write\nquit\n',zero)[0]+b'>'+expected(b'read\nquit\n',pattern)[0]+b'>Goodbye from Handmade VM\n'
    r=subprocess.run([VM],cwd=cwd,input=raw,capture_output=True,timeout=10)
    assert (r.returncode,r.stdout,r.stderr)==(0,want,b''),(r,want)
    assert (cwd/'disk.img').read_bytes()==pattern;seen.add('monitor restart')
    # CLI output/errors and exact new-file/old-file behavior.
    for name,args,initial,success in [
        ('create',['disk.img'],None,True),('other path',['other.img'],None,True),
        ('existing',['disk.img'],b'keep',False),('no arg',[],None,False),
        ('extra args',['disk.img','extra'],None,False),('bad directory',['absent/disk.img'],None,False),
        ('empty path',[''],None,False)]:
        cwd=root/('creator-'+name.replace(' ','-'));cwd.mkdir()
        if initial is not None:(cwd/'disk.img').write_bytes(initial)
        r=subprocess.run([CREATOR,*args],cwd=cwd,capture_output=True,timeout=10)
        out=f'Created disk image: {args[0]} (8192 bytes)\n'.encode() if success else b''
        err=b'' if success else (b'Usage: create-disk-image PATH\n' if len(args)!=1 else b'Create failed.\n')
        assert (r.returncode,r.stdout,r.stderr)==(0 if success else 1,out,err),(name,r)
        if success:assert (cwd/args[0]).read_bytes()==zero
        elif initial is not None:assert (cwd/'disk.img').read_bytes()==initial
        else:assert list(cwd.iterdir())==[]
        seen.add('creator '+name)
    cwd=root/'symlink';cwd.mkdir();(cwd/'original').write_bytes(b'keep');(cwd/'disk.img').symlink_to('original')
    r=subprocess.run([CREATOR,'disk.img'],cwd=cwd,capture_output=True,timeout=10)
    assert (r.returncode,r.stdout,r.stderr)==(1,b'',b'Create failed.\n')
    assert (cwd/'disk.img').is_symlink() and (cwd/'original').read_bytes()==b'keep';seen.add('creator symlink')
    rebuilt=root/'rebuilt.bin'
    r=subprocess.run([ASM,'programs/block-demo.asm',str(rebuilt)],capture_output=True,timeout=10)
    assert r.returncode==0 and r.stderr==b'' and rebuilt.read_bytes()==Path(BIN).read_bytes()
    assert rebuilt.stat().st_size<=0x4000
    print(r.stdout.decode().strip())
print(f'block I/O and creator: {len(seen)} cases passed; normal/instrumented sessions, exact stdout/files/guards/SP')
