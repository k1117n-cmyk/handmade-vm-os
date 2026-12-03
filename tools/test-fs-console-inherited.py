"""Apply all unchanged 051 fixtures/expectations to 052's copied guest routines."""
from pathlib import Path
source = Path('tools/test-disk-directory-parts.py').read_text()
source = source.replace("Path('programs/fs-inspect.asm')", "Path('programs/fs-console.asm')")
source = source.replace("CONSTANTS=SOURCE.split", "PARTS=PARTS.split('; Console state:')[0]\nCONSTANTS=SOURCE.split")
source = source.replace('0x1382', '0x1420').replace('expected[0x1380:]=bytes(2)', 'expected[0x1380:0x1382]=bytes(2)')
source = source.replace('str(tracefile)],cwd=root', 'str(tracefile),"146"],cwd=root')
exec(compile(source, 'tools/test-disk-directory-parts.py (052 adapter)', 'exec'))
