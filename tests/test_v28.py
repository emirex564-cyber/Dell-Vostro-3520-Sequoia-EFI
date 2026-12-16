from pathlib import Path
import plistlib, subprocess, tempfile
root=Path(__file__).resolve().parents[1]
template=(root/'EFI/OC/config.plist').read_bytes()
assert template==(root/'v2.8/Profile.plist').read_bytes()
c=plistlib.loads(template)
assert not any(c['PlatformInfo']['Generic'][x] for x in ('SystemSerialNumber','MLB','ROM','SystemUUID'))
patches=[x for x in c['Kernel']['Patch'] if x['Identifier']=='org.b00t0x.WhateverXe']
assert len(patches)==8 and all(x['Enabled'] and x['MaxKernel']=='25.99.99' for x in patches)
with tempfile.TemporaryDirectory() as td:
    td=Path(td)
    c['Kernel']['Patch']=c['Kernel']['Patch'][:-3]
    for x in c['Kernel']['Add']:
        if x['BundlePath'] in ('WhateverXe.kext','RTL88WiFi.kext','CS8409HDA.kext'): x['MaxKernel']='24.99.99'
    (td/'old').write_bytes(plistlib.dumps(c))
    for src,dst in [('old','one'),('one','two')]:
        subprocess.run(['bash',root/'v2.8/EFI.sh','check',td/src,td/dst],check=True)
        assert plistlib.loads((td/dst).read_bytes())==plistlib.loads(template)
print('PASS: profile migration, repeat installation, blank identifiers')
