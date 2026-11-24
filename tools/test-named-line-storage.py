"""Day 46: fixed stdout/file expectations; all writes use temporary directories."""
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

VM, EDITOR, ASM = (str(Path(x).resolve()) for x in sys.argv[1:4])
E = b'Editor> '
EQ = E + b'Goodbye from editor\nCPU halted.\n'
EU = E + b'Unknown command\n'
T = E + b'Text> '
EEOF = E + b'input EOF\n'
SAVED, LOADED = E + b'Saved.\n', E + b'Loaded.\n'
SAVE_FAIL, LOAD_FAIL = E + b'Save failed.\n', E + b'Load failed.\n'
EH = E + (b'Commands:\nhelp: show help\nset [text]: replace the stored line or read a line\n'
          b'show: print the stored line\nsave [name]: write the stored line (default: line.txt)\n'
          b'load [name]: read the stored line (default: line.txt)\nquit: return to shell\n')
DIRECTORY = object()
count = 0


def check(name, data, output, *, initial=None, final=None, monitor=False):
    global count
    initial = {} if initial is None else initial
    final = initial if final is None else final
    with tempfile.TemporaryDirectory(prefix='named-line-io-') as directory:
        root = Path(directory)
        for file, content in initial.items():
            if content is DIRECTORY:
                (root / file).mkdir()
            else:
                (root / file).write_bytes(content)
        command = [VM] if monitor else [VM, EDITOR]
        result = subprocess.run(command, input=data, cwd=root, capture_output=True, timeout=20)
        assert (result.returncode, result.stdout, result.stderr) == (0, output, b''), (name, result, output)
        assert {p.name for p in root.iterdir()} == set(final), (name, list(root.iterdir()), final)
        for file, content in final.items():
            if content is DIRECTORY:
                assert (root / file).is_dir() and not list((root / file).iterdir()), name
            else:
                assert (root / file).read_bytes() == content, (name, file)
    count += 1
    print(f'named-editor: {name} OK')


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
    check(f'invalid file {content[:65]!r}', b'set keep\nload a.txt\nshow\nquit\n',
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
with tempfile.TemporaryDirectory(prefix='named-layout-') as directory:
    rebuilt = Path(directory) / 'named-editor.bin'
    result = subprocess.run([ASM, str(Path(__file__).resolve().parent.parent / 'programs/named-editor.asm'),
                             str(rebuilt)], capture_output=True)
    assert (result.returncode, result.stderr) == (0, b''), result
    blob = Path(EDITOR).read_bytes()
    assert rebuilt.read_bytes() == blob
    code_size = blob.index(E + b'\0')
    strings = [E, EH[len(E):].split(b'save [name]:')[0],
               b'save [name]:' + EH[len(E):].split(b'save [name]:')[1],
               b'Goodbye from editor\n', b'Unknown command\n', b'help', b'quit', b'Text> ',
               b'set', b'show', b'save', b'load', b'Saved.\n', b'Save failed.\n', b'Loaded.\n', b'Load failed.\n']
    assert code_size % 4 == 0 and len(blob) <= 0x800
    assert blob[code_size:] == b''.join(x + b'\0' for x in strings)
    words = struct.unpack('>' + 'I' * (code_size // 4), blob[:code_size])
    for number in (4, 5, 9, 10): assert words.count(0x60000000 | number) == 1
    for number in (6, 8): assert (0x60000000 | number) not in words
    print(f'named-editor layout: {code_size//4} instructions / {code_size} code bytes; '
          f'{len(strings)} strings / {len(blob)-code_size} data bytes; total {len(blob)} <= 0x800')
    print('named-editor reassembly byte equality OK')
print(f'named-editor I/O: {count} cases passed')
