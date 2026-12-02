"""Day 48: run the sample's exact routines, with independent byte/state expectations."""
from pathlib import Path
import subprocess
import sys
import tempfile

ASM, HARNESS = (str(Path(p).resolve()) for p in sys.argv[1:3])
source = Path('programs/multiline-editor.asm').read_text()
routines = source.split('; BEGIN_MULTILINE_PARTS\n', 1)[1].split('; END_MULTILINE_PARTS', 1)[0]
seen = set()


def image(rows):
    return b''.join(row.ljust(64, b'\0') for row in rows).ljust(512, b'\0')


with tempfile.TemporaryDirectory(prefix='multiline-parts-') as directory:
    root = Path(directory)

    def check(name, code, seed, expected, regs):
        assert name not in seen, name
        seen.add(name)
        asm, binary, initial, output = (root / x for x in ('part.asm', 'part.bin', 'seed', 'state'))
        asm.write_text(code + '\nHALT\n' + routines)
        r = subprocess.run([ASM, str(asm), str(binary)], capture_output=True, timeout=10)
        assert (r.returncode, r.stderr) == (0, b''), (name, r)
        assert binary.stat().st_size < 0x1FFF
        initial.write_bytes(seed)
        r = subprocess.run([HARNESS, str(binary), str(initial), str(output)], capture_output=True, timeout=10)
        assert (r.returncode, r.stdout, r.stderr) == (0, b'CPU halted.\n', b''), (name, r)
        header, data = output.read_bytes().split(b'\n', 1)
        values = list(map(int, header.split()))
        assert data == expected, (name, [(hex(i+0x1FFF), a, b) for i, (a,b) in enumerate(zip(data,expected)) if a != b][:12])
        for reg, value in regs.items():
            assert values[reg] == value, (name, reg, values, value)
        assert values[8] == 0x100000 and values[9] >= 0xFFFF8, (name, values)
        print(f'multiline parts: {name} OK')

    def seed_for(rows):
        seed = bytearray([0xA5] * 0x302)
        seed[0xC1] = len(rows)  # count address 0x20C0 relative to 0x1FFF
        seed[0x101:0x301] = image(rows)
        return seed

    for n in range(1, 10):
        seed = seed_for([])
        check(f'slot {n}', f'MOVI R1, {n}\nCALLI slot_pair', seed, seed,
              {1:n, 2:0x2100+(n-1)*64, 5:0x2100+n*64, 6:0x96, 7:0x97})

    for length in (0, 1, 62, 63, 64, 127):
        seed = seed_for([b'keep', b''])
        raw = (b'x' * length + b'\0')[:128].ljust(128, b'!')
        seed[1:129] = raw
        expected = seed.copy()
        if length <= 63:
            expected[129:193] = (b'x' * length).ljust(64, b'\0')
        check(f'prepare length {length}', 'MOVI R6, 0x2000\nCALLI prepare_line', seed, expected,
              {0:int(length>63), 5:0x95, 7:0x97})
    for name, raw, offset, content in [
        ('offset', b'?abc\0tail', 1, b'abc'),
        ('embedded NUL', b'ab\0tail', 0, b'ab'),
        ('byte values', bytes([9, 0x80, 0xFF, 32, 34, 92, 0]), 0, bytes([9,0x80,0xFF,32,34,92])),
    ]:
        seed=seed_for([b'keep']); seed[1:129]=raw.ljust(128,b'!'); expected=seed.copy()
        expected[129:193]=content.ljust(64,b'\0')
        check('prepare '+name,f'MOVI R6, {0x2000+offset}\nCALLI prepare_line',seed,expected,{0:0,5:0x95,7:0x97})

    for count in (0, 1, 7, 8):
        rows = [bytes([65+i]) * (63 if i%2 else i) for i in range(count)]
        for mode in (0, 1, 2, 3):
            for n in sorted({0, 1, max(1, count//2), count, count+1, 9, 10, 0xFFFFF}):
                for content in ([b'', b'x', b'z'*63] if mode in (0,1) else [b'unchanged']):
                    seed=seed_for(rows); seed[129:193]=content.ljust(64,b'\0')
                    expected=seed.copy(); final=rows.copy()
                    valid=(mode==0 and count<8 and 1<=n<=count+1) or (mode in (1,2) and 1<=n<=count)
                    if valid:
                        if mode==0: final.insert(n-1,content)
                        elif mode==1: final[n-1]=content
                        else: del final[n-1]
                        expected[0xC1]=len(final); expected[0x101:0x301]=image(final)
                    check(f'edit count={count} mode={mode} n={n} length={len(content)}',
                          f'MOVI R6, {n}\nMOVI R7, {mode}\nCALLI edit_line',seed,expected,
                          {0:int(not valid),6:n,7:mode})
print(f'multiline parts: {len(seen)} cases passed; memory/guards/registers/SP checked')
