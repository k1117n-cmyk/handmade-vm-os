"""Include expansion: independent bytes, locations, output protection and resources."""
from pathlib import Path
import os
import errno
import subprocess
import sys
import tempfile

ASM = str(Path(sys.argv[1]).resolve())
EXPAND = str(Path(sys.argv[2]).resolve())
FAULTS = str(Path(sys.argv[3]).resolve())
count = 0


def run(args, **kwargs):
    return subprocess.run(args, capture_output=True, timeout=20, **kwargs)


def check(name, condition):
    global count
    assert condition, name
    count += 1
    print(f'PASS {count}: {name}')


with tempfile.TemporaryDirectory(prefix='small-asm-include-') as directory:
    root = Path(directory)
    main, output = root/'main.asm', root/'out.bin'
    (root/'parts').mkdir()
    child = root/'parts'/'body.asm'
    child.write_text('HALT\n')

    def good(name, text, expected, cwd=None):
        main.write_bytes(text.encode() if isinstance(text, str) else text)
        result = run([ASM, str(main), str(output)], cwd=cwd)
        check(name, result.returncode == 0 and result.stderr == b'' and output.read_bytes() == expected)
        return result

    def bad(name, text, where=None, message=None, cwd=None):
        main.write_bytes(text.encode() if isinstance(text, str) else text)
        for existing in (False, True):
            output.unlink(missing_ok=True)
            if existing:
                output.write_bytes(b'KEEP')
            result = run([ASM, str(main), str(output)], cwd=cwd)
            assert result.returncode == 1 and result.stdout == b'', (name,result)
            if where is not None:
                assert str(where).encode() in result.stderr, (name,result)
            if message is not None:
                assert message.encode() in result.stderr, (name,result)
            assert output.read_bytes() == b'KEEP' if existing else not output.exists(), (name,result)
        check(name+' (new/existing output)', True)

    halt = bytes.fromhex('01000000')
    good('simple + instruction count', '.include "parts/body.asm"\n', halt)
    child.write_text('CALLI entry\n')
    good('cross-file forward/backward + MOVI',
         'entry: MOVI R0, text\n.include "parts/body.asm"\nHALT\ntext: .string "X"\n',
         bytes.fromhex('4000000c69000000010000005800'))
    child.write_bytes(b'INC R1')
    good('no final newline preserves parent boundary', '.include "parts/body.asm"\nHALT', bytes.fromhex('2010000001000000'))
    child.write_text('HALT\n')
    good('repeat completed file twice', '.include "parts/body.asm"\n.include "parts/body.asm"\n', halt*2)
    good('dot and dotdot', '.include "parts/../parts/./body.asm"\n', halt)
    (root/'parts'/'nested.asm').write_text('.include "../parts/body.asm"\n')
    good('nested relative to declaring file', '.include "parts/nested.asm"\n', halt, cwd='/tmp')
    for filename in ['a b.asm','semi;hash#.asm','a:b.asm',r'literal\n.asm','MixedCase.asm']:
        (root/'parts'/filename).write_text('HALT\n')
        good('literal path '+repr(filename), '.include "parts/'+filename+'"\n', halt)
    for suffix in ['; comment', '# comment', ' \t; tail', '\t# tail']:
        good('comments '+suffix, ' \t.include\t "parts/body.asm"'+suffix+'\n', halt)
    good('commented include and quoted punctuation', '; x: .include "missing"\n# .include "missing"\n.string "a:b;#"\n', b'a:b;#\0')
    (root/'parts'/'empty.asm').write_text('')
    good('label before empty include', 'entry:\n.include "parts/empty.asm"\nJUMP entry\n', bytes.fromhex('68000000'))
    child.write_text('.string "X"\n.align 4\n')
    good('label before data/align', 'start:\n.include "parts/body.asm"\nMOVI R0, start\nHALT\n', bytes.fromhex('580000004000000001000000'))
    good('existing label + instruction', 'entry: HALT\n', halt)
    child.write_text('HALT\n')
    good('CRLF include', '.include "parts/body.asm"\r\n', halt)
    prefix='.include "parts/body.asm";'
    good('physical 254 bytes no newline', prefix+'x'*(254-len(prefix)), halt)
    good('physical 255 bytes including newline', prefix+'x'*(254-len(prefix))+'\n', halt)
    bad('physical 255 without newline', prefix+'x'*(255-len(prefix)), str(main)+':1:', 'line too long')
    bad('physical 256 including newline', prefix+'x'*(255-len(prefix))+'\n', str(main)+':1:', 'line too long')
    for text in ['.INCLUDE "parts/body.asm"', '.Include "parts/body.asm"', '.include"parts/body.asm"',
                 '.include parts/body.asm', '.include ""', '.include "parts/body.asm',
                 '.include "parts/body.asm" "extra"', '.include "/tmp/body.asm"',
                 'entry: .include "parts/body.asm"', ' \tentry :\t.include "parts/body.asm" # c',
                 '.include "parts/a\\"b.asm"', '.include "parts/a\nb.asm"', '.include "parts/a\x00b.asm"']:
        bad('invalid '+repr(text), text+'\n', str(main)+':1:')
    # Ordinary sources without include reject NUL, including a final line at EOF.
    for text, line in [(b'\0HALT\n', 1), (b'HALT\0tail\n', 1),
                       (b'HALT\nHALT\0\n', 2), (b'HALT\nHALT\0', 2)]:
        bad('ordinary source NUL '+repr(text), text, str(main)+f':{line}:', 'NUL in source')
    other_cwd=root/'cwd'
    (other_cwd/'parts').mkdir(parents=True)
    (other_cwd/'parts/not-here.asm').write_text('HALT\n')
    bad('no fallback search in distinct cwd', '.include "parts/not-here.asm"\n', str(main)+':1:', 'cannot open include', cwd=other_cwd)
    child.write_text('\nBOGUS\n')
    bad('child instruction location', '.include "parts/body.asm"\n', str(child)+':2:', 'unsupported')
    child.write_text('JUMP absent\n')
    bad('child undefined location on pass2', '.include "parts/body.asm"\n', str(child)+':1:', 'undefined label')
    child.write_text('same: HALT\n')
    bad('duplicate shared labels', 'same:\n.include "parts/body.asm"\n', str(child)+':1:', 'duplicate label')
    bad('parent error after include maps physical line', '.include "parts/body.asm"\n\nBOGUS\n', str(main)+':3:', 'unsupported')
    child.write_text('.include "../main.asm"\n')
    bad('indirect cycle', '.include "parts/body.asm"\n', str(child)+':1:', 'include cycle')
    bad('direct dot cycle', '.include "./main.asm"\n', str(main)+':1:', 'include cycle')
    (root/'alias.asm').symlink_to(main)
    bad('symlink cycle', '.include "alias.asm"\n', str(main)+':1:', 'include cycle')
    child.write_text('HALT\n')
    good('completed real path can be included again', '.include "parts/body.asm"\n.include "parts/../parts/body.asm"\n', halt*2)
    (root/'child-alias.asm').symlink_to(child)
    good('completed symlink can be included again', '.include "parts/body.asm"\n.include "child-alias.asm"\n', halt*2)
    for i in range(1,18):
        (root/f'depth{i}.asm').write_text(f'.include "depth{i+1}.asm"\n' if i<16 else 'HALT\n')
    good('depth16 accepted', '.include "depth1.asm"\n', halt)
    (root/'depth16.asm').write_text('.include "depth17.asm"\n')
    bad('depth17 rejected', '.include "depth1.asm"\n', str(root/'depth16.asm')+':1:', 'depth')
    harddir = root/'harddir'
    harddir.mkdir()
    hardbody = harddir/'alias.asm'
    hardbody.write_text('.include "next/alias.asm"\n')
    nested = harddir
    for _ in range(17):
        nested = nested/'next'
        nested.mkdir()
        os.link(hardbody,nested/'alias.asm')
    bad('hard link recursion bounded by depth', '.include "harddir/alias.asm"\n', message='depth')
    child.write_text(''.join(f'L{i}:\n' for i in range(512,1024))+'HALT\n')
    good('1024 labels across inputs', ''.join(f'L{i}:\n' for i in range(512))+'.include "parts/body.asm"\n', halt)
    bad('1025 labels across inputs', 'extra:\n'+''.join(f'L{i}:\n' for i in range(512))+'.include "parts/body.asm"\n', str(child)+':512:', 'too many labels')
    child.write_text('HALT\n')
    main.write_text('.include "parts/body.asm"\n')
    for cwd, source in [(root,'main.asm'),(root/'parts','../main.asm'),('/tmp',str(main))]:
        result=run([ASM,source,str(output)],cwd=cwd)
        check('cwd/top-level input '+str(source), result.returncode==0 and result.stderr==b'' and output.read_bytes()==halt)
    main.write_text('entry:\n.include "parts/body.asm"\n')
    result=run([EXPAND,str(main)])
    check('shared expander preserves source text', result.returncode==0 and result.stderr==b'' and result.stdout==b'entry:\nHALT\n')
    child.write_text('.include "missing"\n')
    result=run([EXPAND,str(main)])
    check('expander failure emits no partial stdout', result.returncode==1 and result.stdout==b'' and str(child).encode() in result.stderr)
    # A missing top-level input preserves the legacy perror(path) diagnostic.
    missing=root/'missing-top-level.asm'
    for existing in (False,True):
        output.unlink(missing_ok=True)
        if existing: output.write_bytes(b'KEEP')
        result=run([ASM,str(missing),str(output)],env={**os.environ,'LC_ALL':'C'})
        assert (result.returncode,result.stdout,result.stderr)==(1,b'',f'{missing}: {os.strerror(errno.ENOENT)}\n'.encode()),result
        assert output.read_bytes()==b'KEEP' if existing else not output.exists()
    check('missing top-level input: OS cause, no line number, new/existing output preserved',True)

    # The complete product diagnostic is independent of the test-only footer.
    main_location=str(main)
    nested_location=str(root/'parts/nested.asm')
    body_location=str(root/'parts/../parts/body.asm')
    io_error=os.strerror(errno.EIO)
    fault_diagnostics={
        ('malloc',1):f'{main_location}: source allocation failed\n',
        ('malloc',2):f'{main_location}: source path allocation failed\n',
        ('malloc',3):f'{main_location}:1: include path allocation failed\n',
        ('malloc',4):f'{main_location}:1: source allocation failed\n',
        ('malloc',5):f'{main_location}:1: source path allocation failed\n',
        ('malloc',6):f'{nested_location}:1: include path allocation failed\n',
        ('malloc',7):f'{nested_location}:1: source allocation failed\n',
        ('malloc',8):f'{nested_location}:1: source path allocation failed\n',
        ('realloc',1):f'{body_location}:1: source map allocation failed\n',
        ('realloc',2):f'{body_location}:129: source map allocation failed\n',
        ('tmpfile',1):f'{main_location}: temporary source creation failed\n',
        ('tmpfile',2):f'temporary output: {io_error}\n',
        ('fopen',1):f'{main_location}: {io_error}\n',
        ('fopen',2):f'{nested_location}: cannot open input: {io_error}\n{main_location}:1: cannot open include\n',
        ('fopen',3):f'{body_location}: cannot open input: {io_error}\n{nested_location}:1: cannot open include\n',
        ('fgetc',1):f'{main_location}: {io_error}\n',
        ('fgetc',35):f'{nested_location}: input read failed: {io_error}\n{main_location}:1: include read failed\n',
        ('fwrite',1):f'{body_location}:1: temporary source write failed\n',
        ('fwrite',100):f'{body_location}:100: temporary source write failed\n',
        ('fflush',1):f'{main_location}: temporary source flush/seek failed\n',
        ('fflush',2):f'temporary output: {io_error}\n',
        ('fseek',1):f'{main_location}: temporary source flush/seek failed\n',
        ('fseek',2):f'temporary source: {io_error}\n',
        ('fclose',1):f'{body_location}: input close failed\n',
        ('fclose',2):f'{nested_location}: input close failed\n',
        ('fclose',3):f'{main_location}: input close failed\n',
        ('fgets',1):f'temporary source: {io_error}\n',
        ('fgets',145):f'temporary source: {io_error}\n',
        ('fputc',1):f'temporary output: {io_error}\n',
    }
    # Many lines force map growth; every failure is deterministic, in a separate process.
    child.write_text('HALT\n'*140)
    main.write_text('.include "parts/nested.asm"\n')
    for fault, at in [('malloc',i) for i in range(1,9)]+[('realloc',1),('realloc',2),('tmpfile',1),('tmpfile',2),
                       ('fopen',1),('fopen',2),('fopen',3),('fgetc',1),('fgetc',35),('fwrite',1),('fwrite',100),
                       ('fflush',1),('fflush',2),('fseek',1),('fseek',2),('fclose',1),('fclose',2),('fclose',3),('fgets',1),('fgets',145),('fputc',1)]:
        for existing in (False,True):
            output.unlink(missing_ok=True)
            if existing: output.write_bytes(b'KEEP')
            result=run([FAULTS,str(main),str(output)],env={**os.environ,'ASM_TEST_FAULT':fault,'ASM_TEST_AT':str(at),'LC_ALL':'C'})
            assert result.returncode==1, (fault,at,result)
            expected_diagnostic=fault_diagnostics[(fault,at)].encode()
            footer=b'test-resources: fired=1 allocations=0 streams=0\n'
            assert result.stderr==expected_diagnostic+footer, (fault,at,result.stderr,expected_diagnostic+footer)
            assert result.stdout==b'' and (output.read_bytes()==b'KEEP' if existing else not output.exists()), (fault,at,result)
        check(f'fault {fault} #{at}, exact cause/location, output preserved, resources released',True)
    # A full valid line has already been staged before top-level read fails.
    main.write_text('HALT\nHALT\n')
    for existing in (False, True):
        output.unlink(missing_ok=True)
        if existing: output.write_bytes(b'KEEP')
        result=run([FAULTS,str(main),str(output)], env={**os.environ,
                   'ASM_TEST_FAULT':'fgetc','ASM_TEST_AT':'8','LC_ALL':'C'})
        expected=(f'{main}: {io_error}\n'.encode() +
                  b'test-resources: fired=1 allocations=0 streams=0\n')
        assert (result.returncode,result.stdout,result.stderr)==(1,b'',expected),result
        assert output.read_bytes()==b'KEEP' if existing else not output.exists(),result
    check('top-level mid-read after completed line: exact cause, output preserved, resources released',True)
    main.write_text('.include "parts/nested.asm"\n')
    result=run([FAULTS,str(main),str(output)])
    check('normal completion releases all tracked resources', result.returncode==0 and b'allocations=0 streams=0' in result.stderr)
print(f'small-asm-include: {count} cases passed')
