"""Run from workspace root with Lua 5.1 as the argument or on PATH."""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED
import subprocess,sys,xml.etree.ElementTree as ET
import re,hashlib
root=Path('BattleLens')
toc=(root/'BattleLens.toc').read_text()
version=re.search(r'^## Version: (.+)$',toc,re.M).group(1)
modules=[line for line in toc.splitlines() if line.endswith('.lua')]
assert sorted(modules)==sorted(f.name for f in root.glob('*.lua'))
assert '## Interface: 16001' in toc
main=(root/'Main.lua').read_text()
bindings=ET.parse(root/'Bindings.xml').getroot()
assert len(bindings)==7
for node in bindings:
    assert 'BINDING_NAME_'+node.attrib['name']+'=' in main
    cmd=re.fullmatch(r'BattleLensCommand\("([a-z]+)"\)',node.text.strip()).group(1)
    assert 'action=="'+cmd+'"' in main
files=[root/name for name in ['BattleLens.toc','Bindings.xml',*modules,'README.md']]
for file in files:
    assert file.is_file()
    file.read_text()
out=Path('安装包')/('BattleLens-'+version+'.zip')
out.parent.mkdir(exist_ok=True)
with TemporaryDirectory() as folder:
    temp=Path(folder)/out.name
    with ZipFile(temp,'w',ZIP_DEFLATED,compresslevel=9) as z:
        for file in files: z.write(file,file.as_posix())
    with ZipFile(temp) as z:
        assert z.testzip() is None
        assert set(z.namelist())=={f.as_posix() for f in files}
        z.extractall(folder)
    for file in files:
        assert file.read_bytes()==(Path(folder)/file).read_bytes()
    tests=Path('BattleLens-dev/tests')
    (Path(folder)/tests).mkdir(parents=True)
    for file in tests.glob('*.lua'): (Path(folder)/file).write_bytes(file.read_bytes())
    for suite in ['damage','roles','keys','integration','matrix']:
        subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'lua',str(tests/(suite+'.lua'))],cwd=folder,check=True)
    out.write_bytes(temp.read_bytes())
print(out,len(files),'files,',len(bindings),'bindings, SHA256',hashlib.sha256(out.read_bytes()).hexdigest())
