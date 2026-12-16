from pathlib import Path
import tempfile, plistlib, subprocess, copy
repo=Path(__file__).resolve().parents[1]
template=plistlib.loads((repo/'EFI/OC/config.plist').read_bytes())
gpu='PciRoot(0x0)/Pci(0x2,0x0)'
audio='PciRoot(0x0)/Pci(0x1F,0x3)'
assert audio not in template['DeviceProperties']['Add']
assert 'hda-gfx' not in template['DeviceProperties']['Add'][gpu]
with tempfile.TemporaryDirectory() as d:
    def clean(c,before=None):
        p=Path(d)/'config.plist'
        p.write_bytes(plistlib.dumps(c))
        args=['bash',str(repo/'v2.6/Remove-HDMI.command'),'check',str(p)]
        if before:
            q=Path(d)/'before'
            q.write_bytes(plistlib.dumps(before))
            args.append(str(q))
        return plistlib.loads(subprocess.check_output(args))
    old=copy.deepcopy(template)
    for key in [gpu,audio]:
        old['DeviceProperties']['Add'].setdefault(key,{})['hda-gfx']=b'onboard-1\0'
    assert clean(old)==template
    assert clean(template)==template
    assert clean(old,old)==old
    old['DeviceProperties']['Add'][audio]['layout-id']=7
    old['DeviceProperties']['Add'][gpu]['hda-gfx']=b'custom'
    out=clean(old)['DeviceProperties']['Add']
    assert out[audio]=={'layout-id':7} and out[gpu]['hda-gfx']==b'custom'
print('PASS: HDMI cleanup, preservation and second run')
