"""Spec 047: independently fixed output/file vectors; isolated temporary directories."""
from pathlib import Path
from collections import Counter
import struct
import subprocess
import sys
import tempfile

VM, SHELL, EDITOR, CHILD, ASM = (str(Path(x).resolve()) for x in sys.argv[1:6])
shell_blob, editor_blob, child_blob = (Path(x).read_bytes() for x in (SHELL, EDITOR, CHILD))
S = b'Command> '
SQ = S + b'Goodbye from Handmade VM\nCPU halted.\n'
FIN, FAIL = b'Editor finished.\n', b'Editor failed.\n'
SEOF = S + b'input EOF\n'
SH = S + (b'Commands:\nhelp: show help\necho [text]: print text or read a line\n'
          b'run: start run-child.bin\nedit [name]: start argument-editor.bin\nquit: quit\n')
MISSING = object()
counts = Counter()
seen = set()
E = b'Editor> '
EQ = E + b'Goodbye from editor\nCPU halted.\n'
EU = E + b'Unknown command\n'
T = E + b'Text> '
EEOF = E + b'input EOF\n'
SAVED, LOADED = E + b'Saved.\n', E + b'Loaded.\n'
SAVE_FAIL, LOAD_FAIL = E + b'Save failed.\n', E + b'Load failed.\n'
EH = E + (b'Commands:\nhelp: show help\nset [text]: replace the stored line or read a line\n'
          b'show: print the stored line\nsave [name]: write the stored line (default: startup name or line.txt)\n'
          b'load [name]: read the stored line (default: startup name or line.txt)\nquit: return to shell\n')
DIRECTORY = object()

def run_case(group, name, data, output, *, initial=None, final=None,
             target=None, editor=editor_blob, child=child_blob, monitor=False):
    assert (group, name) not in seen, (group, name)
    seen.add((group, name))
    initial = {} if initial is None else initial
    final = initial if final is None else final
    with tempfile.TemporaryDirectory(prefix='editor-transfer-io-') as directory:
        root = Path(directory)
        (root / 'programs').mkdir()
        for binary, content in [('argument-editor.bin', editor), ('run-child.bin', child)]:
            if content is MISSING: continue
            path = root / 'programs' / binary
            if content is DIRECTORY: path.mkdir()
            else: path.write_bytes(content)
        for file, content in initial.items():
            if content is DIRECTORY: (root / file).mkdir()
            else: (root / file).write_bytes(content)
        command = [VM] if monitor else [VM, target or SHELL]
        r = subprocess.run(command, input=data, cwd=root, capture_output=True, timeout=30)
        assert (r.returncode, r.stdout, r.stderr) == (0, output, b''), (group, name, r, output)
        if group == 'shell' and name.startswith(('reject name ', 'reject full input ')):
            assert editor == editor_blob and E not in r.stdout, (name, r.stdout)
        assert {p.name for p in root.iterdir() if p.name != 'programs'} == set(final), (name, list(root.iterdir()), final)
        for file, content in final.items():
            if content is DIRECTORY: assert (root / file).is_dir() and not list((root / file).iterdir()), name
            else: assert (root / file).read_bytes() == content, (name, file)
        for binary, content in [('argument-editor.bin', editor), ('run-child.bin', child)]:
            path = root / 'programs' / binary
            if content is MISSING: assert not path.exists(), name
            elif content is DIRECTORY: assert path.is_dir() and not list(path.iterdir()), name
            else: assert path.read_bytes() == content, name
    counts[group] += 1
    print(f'{group}: {name} OK')


def check(name, data, output, *, initial=None, final=None, monitor=False):
    # The inherited vectors are literal expectations, never derived from VM output.
    run_case('editor direct', name, data, output, initial=initial, final=final, target=EDITOR, monitor=monitor)
    if not monitor:
        eof = output.endswith(b'input EOF\n')
        run_case('editor via shell', name, b'edit\n' + data + (b'' if eof else b'quit\n'),
                 S + output + (FAIL + SEOF if eof else FIN + SQ), initial=initial, final=final)

editor_vectors = [
    ('initial empty', b'show\nquit\n', E + b'\n' + EQ),
    ('inline set', b'set hello\nshow\nquit\n', E * 2 + b'hello\n' + EQ),
    ('replace shorter', b'set abcdef\nset x\nshow\nquit\n', E * 3 + b'x\n' + EQ),
    ('clear inline', b'set abc\nset \nshow\nquit\n', E * 3 + b'\n' + EQ),
    ('clear next line', b'set abc\nset\n\nshow\nquit\n', E + T + E + b'\n' + EQ),
    ('next line spaces', b'set\n  hello  \nshow\nquit\n', T + E + b'  hello  \n' + EQ),
    ('inline spaces', b'  set   a  b  \n  show   \nquit\n', E * 2 + b'a  b  \n' + EQ),
    ('separator only', b'set keep\nset    \nshow\nquit\n', E * 3 + b'\n' + EQ),
    ('help', b'help\nquit\n', EH + EQ),
    ('help and unknown preserve', b'set keep\nhelp\nwho\nshow\nquit\n', E + EH + EU + E + b'keep\n' + EQ),
    ('shell commands refused', b'set keep\necho hi\nrun\nedit\nshow\nquit\n', E + EU * 3 + E + b'keep\n' + EQ),
    ('arguments rejected', b'set keep\nhelp x\nshow x\nquit x\nshow\nquit\n',
     E + EU * 3 + E + b'keep\n' + EQ),
    ('exact names', b'SET x\nsets x\nSHOW\nsaves\nloads\nquit\n', EU * 5 + EQ),
    ('tabs refused', b'set\tx\n\tset x\nshow\t\nquit\n', EU * 3 + EQ),
    ('empty commands preserve', b'set keep\n\n   \nshow\nquit\n', E + EU * 2 + E + b'keep\n' + EQ),
    ('literal quotes slash tab', b'set "a\\b\tc"\nshow\nquit\n', E * 2 + b'"a\\b\tc"\n' + EQ),
    ('CRLF and embedded CR', b'se\rt h\ri\r\nshow\r\nquit\r\n', E * 2 + b'hi\n' + EQ),
    ('CR alone', b'set hi\rquit\nshow\nquit\n', E * 2 + b'hiquit\n' + EQ),
    ('CR next line', b'set\na\rb\r\nshow\nquit\n', T + E + b'ab\n' + EQ),
    ('NUL inline', b'set ab\0tail\nshow\nquit\n', E * 2 + b'ab\n' + EQ),
    ('NUL next line', b'set\nab\0tail\nshow\nquit\n', T + E + b'ab\n' + EQ),
    ('NUL name', b'set\0tail\nhello\nshow\nquit\n', T + E + b'hello\n' + EQ),
    ('NUL before name', b'\0set hi\nshow\nquit\n', EU + E + b'\n' + EQ),
    ('text is not command', b'set\nquit\nshow\nquit\n', T + E + b'quit\n' + EQ),
    ('UTF-8', 'set こんにちは\nshow\nquit\n'.encode(), E * 2 + 'こんにちは\n'.encode() + EQ),
    ('UTF-8 truncation', b'set ' + 'あ'.encode() * 21 + b'\nshow\nquit\n',
     E * 2 + ('あ'.encode() * 21)[:59] + b'\n' + EQ),
    ('last byte separator', b' ' * 59 + b'set x\nshow\nquit\n', E * 2 + b'\n' + EQ),
    ('discarded separator', b' ' * 60 + b'set x\nhello\nshow\nquit\n', T + E + b'hello\n' + EQ),
    ('space-filled input', b' ' * 63 + b'set hi\nshow\nquit\n', EU + E + b'\n' + EQ),
    ('quit padding', b'  quit   \n', EQ),
    ('repeated copy calls', b'set abcdef\nset x\nshow\nset \nshow\n' * 1000 + b'quit\n',
     (E * 3 + b'x\n' + E * 2 + b'\n') * 1000 + EQ),
]

for name, data, output in editor_vectors:
    check(name, data, output)
for name, data, output in [
    ('empty EOF', b'', EEOF),
    ('partial command EOF', b'save a.txt', EEOF),
    ('next text EOF', b'set\n', T + b'input EOF\n'),
    ('partial text EOF', b'set keep\nset\npartial', E + T + b'input EOF\n'),
    ('overflow EOF', b'save ' + b'x' * 4096, EEOF),
]:
    check(name, data, output)
check('two files round trip',
      b'set first\nsave a.txt\nset second\nsave b.txt\nload a.txt\nshow\nload b.txt\nshow\nquit\n',
      E + SAVED + E + SAVED + LOADED + E + b'first\n' + LOADED + E + b'second\n' + EQ,
      final={'a.txt': b'first', 'b.txt': b'second'})
check('default does not remember previous name',
      b'set named\nsave a.txt\nset default\nsave\nset x\nload a.txt\nshow\nload\nshow\nquit\n',
      E + SAVED + E + SAVED + E + LOADED + E + b'named\n' + LOADED + E + b'default\n' + EQ,
      final={'a.txt': b'named', 'line.txt': b'default'})
check('line.txt aliases default', b'set hi\nsave line.txt\nset x\nload\nshow\nset bye\nsave\nload line.txt\nshow\nquit\n',
      E + SAVED + E + LOADED + E + b'hi\n' + E + SAVED + LOADED + E + b'bye\n' + EQ,
      final={'line.txt': b'bye'})
check('padded name', b'set hi\n save   a.txt    \nset x\n load   a.txt   \nshow\nquit\n',
      E + SAVED + E + LOADED + E + b'hi\n' + EQ, final={'a.txt': b'hi'})
check('CR ignored', b'set hi\r\nsa\rve a.\rtxt\r\nload a.txt\r\nshow\r\nquit\r\n',
      E + SAVED + LOADED + E + b'hi\n' + EQ, final={'a.txt': b'hi'})
check('default padding', b'set hi\n save    \nset x\n load   \nshow\nquit\n',
      E + SAVED + E + LOADED + E + b'hi\n' + EQ, final={'line.txt': b'hi'})
check('missing preserves', b'set keep\nload absent.txt\nshow\nquit\n',
      E + LOAD_FAIL + E + b'keep\n' + EQ)
check('directory failures continue', b'set keep\nsave a.txt\nload a.txt\nshow\nquit\n',
      E + SAVE_FAIL + LOAD_FAIL + E + b'keep\n' + EQ, initial={'a.txt': DIRECTORY})
check('no automatic load or save', b'show\nset unsaved\nquit\n', E + b'\n' + E + EQ,
      initial={'line.txt': b'original', 'a.txt': b'original'})
check('EOF no save', b'set unsaved\n', E + EEOF, initial={'line.txt': b'original'})
check('shorter overwrite', b'set x\nsave a.txt\nquit\n', E + SAVED + EQ,
      initial={'a.txt': b'long previous contents'}, final={'a.txt': b'x'})
for length in (0, 1, 59, 62, 63, 64, 4096):
    for ending in (b'\n', b'\r\n'):
        for inline in (False, True):
            content = b'x' * min(length, 59 if inline else 63)
            data = (b'set ' if inline else b'set\n') + b'x' * length + ending
            check(f'body boundary {length} inline={inline} ending={ending!r}',
                  data + b'save a.txt\nset other\nload a.txt\nshow\nquit\n',
                  (E if inline else T) + SAVED + E + LOADED + E + content + b'\n' + EQ,
                  final={'a.txt': content})
for content in (b'', b'x', b'x' * 62, b'x' * 63, b'  a  b  ', 'こんにちは'.encode(), b'\xff\x80'):
    check(f'valid file {content!r}', b'set keep\nload a.txt\nshow\nquit\n',
          E + LOADED + E + content + b'\n' + EQ, initial={'a.txt': content})
for content in (b'x' * 64, b'x' * 65, b'x' * 4096, b'\0', b'a\0b', b'hello\n', b'hello\r\n',
                b'a\rb', b'\n', b'x' * 62 + b'\n', b'x' * 62 + b'\0'):
    check(f'invalid file {content[:65]!r} length={len(content)}', b'set keep\nload a.txt\nshow\nquit\n',
          E + LOAD_FAIL + E + b'keep\n' + EQ, initial={'a.txt': content})
for name in (b'a', b'Z', b'0', b'abc_09-X.txt', b'a' * 31):
    check(f'valid name {name!r}', b'set hi\nsave ' + name + b'\nset x\nload ' + name + b'\nshow\nquit\n',
          E + SAVED + E + LOADED + E + b'hi\n' + EQ, final={name.decode(): b'hi'})
invalid_names = [b'.', b'..', b'.hidden', b'-x', b'_x', b'a' * 32, b'a' * 4096,
                 b'../a', b'/tmp/a', b'a/b', b'a\\b', b'"a.txt"', b"'a.txt'", b'a b',
                 b'a\tb', b'\ta', b'a:', b'a?', b'a\x7f', b'a\xff', 'あ.txt'.encode()]
for name in invalid_names:
    for operation, failure in [(b'save', SAVE_FAIL), (b'load', LOAD_FAIL)]:
        check(f'invalid {operation!r} name {name[:40]!r}',
              b'set keep\n' + operation + b' ' + name + b'\nshow\nquit\n',
              E + failure + E + b'keep\n' + EQ, initial={'a.txt': b'original'})
for operation, failure in [(b'save', SAVE_FAIL), (b'load', LOAD_FAIL)]:
    for suffix in (b'\0', b' a.txt\0tail', b' a.txt ' + b' ' * 1000):
        check(f'input invalid {operation!r} {suffix[:20]!r}',
              b'set keep\n' + operation + suffix + b'\nshow\nquit\n',
              E + failure + E + b'keep\n' + EQ, initial={'line.txt': b'original', 'a.txt': b'original'})
    for line in (b' ' * 58 + operation + b' a', b' ' * 60 + operation + b' a'):
        check(f'overflow leading spaces {operation!r} {len(line)}',
              b'set keep\n' + line + b'\nshow\nquit\n',
              E + failure + E + b'keep\n' + EQ)
check('59 spaces save fails without changing files', b'set keep\n' + b' ' * 59 + b'save a\nshow\nquit\n',
      E + SAVE_FAIL + E + b'keep\n' + EQ)
# Entire 63-byte line accepted; a 64-byte line rejected even if only spaces were lost.
for total in (62, 63, 64):
    name = b'a' * 31
    line = b'save ' + name + b' ' * (total - 36)
    good = total <= 63
    check(f'whole line boundary {total}', b'set hi\n' + line + b'\nshow\nquit\n',
          E + (SAVED if good else SAVE_FAIL) + E + b'hi\n' + EQ,
          final={name.decode(): b'hi'} if good else {})
check('input flags reset after invalid operation',
      b'set hi\nsave a.txt\0tail\nsave a.txt\nload a.txt\nshow\nquit\n',
      E + SAVE_FAIL + SAVED + LOADED + E + b'hi\n' + EQ, final={'a.txt': b'hi'})
check('1000 repeated named operations', b'set abcdef\nsave a.txt\nset x\nload a.txt\nshow\n' * 1000 + b'quit\n',
      (E + SAVED + E + LOADED + E + b'abcdef\n') * 1000 + EQ, final={'a.txt': b'abcdef'})
check('monitor return and fresh restart', (EDITOR + '\n').encode() + b'set lost\nquit\n' +
      (EDITOR + '\n').encode() + b'show\nquit\nquit\n',
      b'Welcome to Handmade VM\n>' + E + EQ + b'>' + E + b'\n' + EQ + b'>Goodbye from Handmade VM\n', monitor=True)
# Startup name is a persistent default; an explicit operation name is temporary.
for filename in ('memo.txt', 'a', 'a' * 31, 'A0._-'):
    arg = filename.encode()
    run_case('startup', f'{filename} round trip/fresh empty',
             b'edit ' + arg + b'\nshow\nload\nset first\nsave\nquit\nedit ' + arg + b'\nshow\nload\nshow\nquit\nquit\n',
             S + E + b'\n' + LOAD_FAIL + E + SAVED + EQ + FIN + S + E + b'\n' + LOADED + E + b'first\n' + EQ + FIN + SQ,
             final={filename: b'first'})
    run_case('startup', f'{filename} no auto load',
             b'edit ' + arg + b'\nshow\nquit\nquit\n', S + E + b'\n' + EQ + FIN + SQ,
             initial={filename: b'original'})
    run_case('startup', f'{filename} explicit alternate does not change default',
             b'edit ' + arg + b'\nset initial\nsave\nset alternate\nsave other.txt\nset x\nload other.txt\nshow\nload\nshow\nsave\nquit\nquit\n',
             S + E + SAVED + E + SAVED + E + LOADED + E + b'alternate\n' + LOADED + E + b'initial\n' + SAVED + EQ + FIN + SQ,
             final={filename: b'initial', 'other.txt': b'alternate'})
    for data in (b'', b'x' * 63, 'こんにちは'.encode()):
        run_case('startup', f'{filename} valid load {data!r}',
                 b'edit ' + arg + b'\nload\nshow\nquit\nquit\n', S + LOADED + E + data + b'\n' + EQ + FIN + SQ,
                 initial={filename: data})
    for data in (b'x' * 64, b'a\0b', b'a\nb', b'a\rb', DIRECTORY):
        run_case('startup', f'{filename} invalid load {data!r}',
                 b'edit ' + arg + b'\nset keep\nload\nshow\nquit\nquit\n', S + E + LOAD_FAIL + E + b'keep\n' + EQ + FIN + SQ,
                 initial={filename: data})
    run_case('startup', f'{filename} EOF no auto save', b'edit ' + arg + b'\nset lost\n',
             S + E + EEOF + FAIL + SEOF, initial={filename: b'original'})
run_case('startup', 'different names do not leak between children',
         b'edit a.txt\nset first\nsave\nquit\nedit b.txt\nset second\nsave\nquit\nedit\nset default\nsave\nquit\nquit\n',
         (S + E + SAVED + EQ + FIN) * 3 + SQ,
         final={'a.txt': b'first', 'b.txt': b'second', 'line.txt': b'default'})
run_case('startup', 'explicit line.txt shares default file',
         b'edit line.txt\nload\nshow\nquit\nedit\nload\nshow\nquit\nquit\n',
         (S + LOADED + E + b'shared\n' + EQ + FIN) * 2 + SQ, initial={'line.txt': b'shared'})
run_case('startup', 'failed explicit operation preserves startup default',
         b'edit memo.txt\nset keep\nload absent\nsave ../x\nsave\nquit\nquit\n',
         S + E + LOAD_FAIL + SAVE_FAIL + SAVED + EQ + FIN + SQ, final={'memo.txt': b'keep'})
run_case('startup', 'save failure continues',
         b'edit memo.txt\nset keep\nsave\nshow\nsave other.txt\nquit\nquit\n',
         S + E + SAVE_FAIL + E + b'keep\n' + SAVED + EQ + FIN + SQ,
         initial={'memo.txt': DIRECTORY}, final={'memo.txt': DIRECTORY, 'other.txt': b'keep'})

# Shell input vectors are independent of the implementation's parsing helpers.
for name, data, expected in [
    ('help', b'help\nquit\n', SH + SQ),
    ('echo inline', b'echo hi\nquit\n', S + b'hi\n' + SQ),
    ('echo next line', b'echo\nhello\nquit\n', S + b'Text> hello\n' + SQ),
    ('echo separator only', b'echo \nquit\n', S + b'\n' + SQ),
    ('echo spaces', b'  echo   a  b  \nquit\n', S + b'a  b  \n' + SQ),
    ('echo NUL', b'echo a\0b\nquit\n', S + b'a\n' + SQ),
    ('unknown and responsibility', b'set hi\nshow\nsave\nload\nEDIT\neditx a\nquit\n', (S + b'Unknown command\n') * 6 + SQ),
    ('nonempty arguments', b'help x\nrun x\nquit x\nquit\n', (S + b'Unknown command\n') * 3 + SQ),
    ('empty lines', b'\n   \nquit\n', (S + b'Unknown command\n') * 2 + SQ),
    ('CRLF', b'he\rlp\r\nquit\r\n', SH + SQ),
    ('empty EOF', b'', SEOF),
    ('partial edit EOF', b'edit memo.txt', SEOF),
    ('partial text EOF', b'echo\npartial', S + b'Text> input EOF\n'),
    ('overflow EOF', b'edit ' + b'x' * 4096, SEOF),
]: run_case('shell', name, data, expected)
for name in (b'../a', b'.hidden', b'/tmp/a', b'a/b', b'a\\b', b'"a"', b"'a'", b'a b', b'a\tb', b'\ta', b'a:', b'a?', b'a\xff', 'あ'.encode(), b'a' * 32, b'a' * 4096):
    run_case('shell', f'reject name {name[:40]!r}', b'edit ' + name + b'\necho back\nquit\n',
             S + FAIL + S + b'back\n' + SQ, initial={'memo.txt': b'original'})
for data in (b'edit\0', b'edit memo.txt\0tail', b'edit a ' + b' ' * 1000,
             b' ' * 59 + b'edit a', b' ' * 60 + b'edit a', b' ' * 63 + b'edit a', b' ' * 4096 + b'edit a'):
    run_case('shell', f'reject full input {data[:70]!r}/{len(data)}', data + b'\nquit\n', S + FAIL + SQ)
for total in (62, 63, 64):
    line = b'edit ' + b'a' * 31 + b' ' * (total - 36)
    valid = total <= 63
    run_case('shell', f'whole line {total}', line + b'\n' + (b'quit\n' if valid else b'') + b'quit\n',
             S + (EQ + FIN if valid else FAIL) + SQ)
for data in (b'edit', b' edit   ', b'ed\rit', b'edit   memo.txt   '):
    run_case('shell', f'accepted padding/CR {data!r}', data + b'\nquit\nquit\n', S + EQ + FIN + SQ)
run_case('shell', 'bad edit flags reset on next line', b'edit a\0tail\nedit memo.txt\nset hi\nsave\nquit\nquit\n',
         S + FAIL + S + E + SAVED + EQ + FIN + SQ, final={'memo.txt': b'hi'})
for length in (0, 1, 59, 62, 63, 64, 4096):
    run_case('shell', f'echo boundary {length}', b'echo ' + b'x' * length + b'\nquit\n', S + b'x' * min(length, 58) + b'\n' + SQ)

def words(*instructions): return struct.pack('>' + 'I' * len(instructions), *instructions)
def assemble(source):
    with tempfile.TemporaryDirectory(prefix='transfer-asm-') as directory:
        path = Path(directory)
        (path / 'child.asm').write_text(source)
        r = subprocess.run([ASM, str(path / 'child.asm'), str(path / 'child.bin')], capture_output=True)
        assert (r.returncode, r.stderr) == (0, b''), r
        return (path / 'child.bin').read_bytes()
for binary, name in [(MISSING, 'missing'), (DIRECTORY, 'directory')]:
    run_case('launch', name, b'edit memo.txt\necho back\nquit\n', S + FAIL + S + b'back\n' + SQ, editor=binary)
for length in (0, 1, 2, 3, 0xB01):
    run_case('launch', f'invalid size {length}', b'edit a\nquit\n', S + FAIL + SQ, editor=b'\0' * length)
for length in (4, 0xAFF, 0xB00):
    run_case('launch', f'valid size {length}', b'edit a\nquit\n', S + b'CPU halted.\n' + FIN + SQ,
             editor=words(0x01000000) + b'\0' * (length - 4))
for name, binary, diagnostic in [
    ('unknown', words(0xFF000000), b'unknown instruction: FF000000\n'),
    ('RET', words(0x02000000), b'stack underflow\n'),
    ('unimplemented 7', words(0x60000007), b'unimplemented syscall: 7\n'),
    ('write out of range', words(0x401FFFFF,0x20100000,0x31100000), b'memory address out of range: 0x00100000\n'),
    ('fetch out of range', words(0x401FFFFC,0x40000040,0x31100000,0x680FFFFC), b'pc out of range: 0x00100000\n'),
]:
    run_case('launch', name, b'edit a\necho back\nquit\n', S + diagnostic + FAIL + S + b'back\n' + SQ, editor=binary)
run_case('launch', 'shared input', b'edit a\nXecho back\nquit\n', S + b'XCPU halted.\n' + FIN + S + b'back\n' + SQ,
         editor=words(0x60000002,0x60000003,0x01000000))
run_case('launch', 'child EOF', b'edit a\n', S + b'input EOF\n' + FAIL + SEOF, editor=words(0x60000002,0x01000000))
for number in (6, 8, 11):
    nested = assemble(f'SYSCALL {number}\nMOVI R1, 1\nCMP R0, R1\nJNZ failed\nHALT\nfailed: SYSCALL 7\n')
    run_case('launch', f'nested {number} rejected', b'edit a\nquit\n', S + b'CPU halted.\n' + FIN + SQ, editor=nested)
    run_case('launch', f'run child rejects {number}', b'run\nquit\n', S + b'CPU halted.\nRun finished.\n' + SQ, child=nested)
run_case('launch', 'old run fixed path', b'run\nquit\n', S + b'A\nCPU halted.\nRun finished.\n' + SQ)
run_case('launch', 'run missing', b'run\necho back\nquit\n', S + b'Run failed.\n' + S + b'back\n' + SQ, child=MISSING)
# Probe initial flags, registers, argument, outside memory and fresh state at real entry.
fresh = 'JZ failed\nMOVI R1, 0xB00\nCMP R0, R1\nJNZ failed\nMOVI R0, 0\n'
for register in range(2, 8): fresh += f'CMP R0, R{register}\nJNZ failed\n'
fresh += 'LDB R0, [R1]\nMOVI R2, 97\nCMP R0, R2\nJNZ failed\nINC R1\nLDB R0, [R1]\nMOVI R2, 0\nCMP R0, R2\nJNZ failed\nMOVI R1, 0x900\nLDB R0, [R1]\nCMP R0, R2\nJNZ failed\nMOVI R0, 88\nSTB [R1], R0\nCALLI finish\nfinish: CMP R0, R0\nHALT\nfailed: SYSCALL 7\n'
run_case('launch', '1000 fresh child states', b'edit a\n' * 1000 + b'quit\n', (S + b'CPU halted.\n' + FIN) * 1000 + SQ, editor=assemble(fresh))
run_case('launch', '1000 editor sessions', b'edit a\nshow\nset lost\nquit\n' * 1000 + b'quit\n',
         (S + E + b'\n' + E + EQ + FIN) * 1000 + SQ)
run_case('launch', 'monitor shell return/restart', SHELL.encode() + b'\nedit a\nset lost\nquit\nquit\n' + SHELL.encode() + b'\nedit a\nshow\nquit\nquit\nquit\n',
         b'Welcome to Handmade VM\n>' + S + E + EQ + FIN + SQ + b'>' + S + E + b'\n' + EQ + FIN + SQ + b'>Goodbye from Handmade VM\n', monitor=True)

# Literal string tables and required syscall bytes verify layout independently.
editor_strings = [E, EH[len(E):].split(b'save [name]:')[0],
                  b'save [name]: write the stored line (default: startup name or line.txt)\n',
                  b'load [name]: read the stored line (default: startup name or line.txt)\nquit: return to shell\n',
                  b'line.txt', b'Goodbye from editor\n', b'Unknown command\n', b'help', b'quit', b'Text> ',
                  b'set', b'show', b'save', b'load', b'Saved.\n', b'Save failed.\n', b'Loaded.\n', b'Load failed.\n']
shell_strings = [S, SH[len(S):], b'Goodbye from Handmade VM\n', b'Unknown command\n', b'help', b'quit', b'echo', b'Text> ',
                 b'run', b'edit', b'Run finished.\n', b'Run failed.\n', b'Editor finished.\n', b'Editor failed.\n']
for binary, strings, required, absent in [(SHELL, shell_strings, (6,11), (4,5,8,9,10)), (EDITOR, editor_strings, (9,10), (4,5,6,8,11))]:
    with tempfile.TemporaryDirectory(prefix='transfer-layout-') as directory:
        rebuilt = Path(directory) / 'rebuilt.bin'
        r = subprocess.run([ASM, str(Path(binary).with_suffix('.asm')), str(rebuilt)], capture_output=True)
        assert (r.returncode, r.stderr) == (0,b''), r
        blob = Path(binary).read_bytes()
        assert rebuilt.read_bytes() == blob
        code_size = blob.index(strings[0] + b'\0')
        assert code_size % 4 == 0 and len(blob) <= 0x800
        assert blob[code_size:] == b''.join(x + b'\0' for x in strings)
        instructions = struct.unpack('>' + 'I' * (code_size//4), blob[:code_size])
        for number in required: assert instructions.count(0x60000000 | number) == 1
        for number in absent: assert (0x60000000 | number) not in instructions
        print(f'layout {Path(binary).name}: {code_size//4} instructions / {code_size} code bytes + {len(strings)} strings / {len(blob)-code_size} data bytes = {len(blob)} bytes <= 0x800; reassembly equality OK')
assert assemble(Path(CHILD).with_suffix('.asm').read_text()) == child_blob
print('run-child reassembly equality OK')
for group, count in counts.items(): print(f'transfer I/O {group}: {count} cases passed')
print(f'transfer I/O total: {sum(counts.values())} cases passed; unique group/name keys verified')
