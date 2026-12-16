from pathlib import Path as P
import shutil,subprocess,plistlib,tempfile,os,hashlib
import sys
repo=P(__file__).resolve().parents[1]
root=P(sys.argv[1]).resolve()
source=P(sys.argv[2]).resolve()
assert (root/'drivers').is_dir() and (source/'OC/Kexts').is_dir()
src=(root/'service-helper/efi.sh').read_text()
with tempfile.TemporaryDirectory() as td:
 d=P(td)
 oc=d/'OC'
 (oc/'Kexts').mkdir(parents=True)
 for name in ['RTL88WiFi','RTL8821C-Dell','WhateverXe']:
  path=(source/'OC/Kexts')/(name+'.kext')
  shutil.copytree(path,oc/'Kexts'/path.name)
 template=plistlib.loads((repo/'EFI/OC/config.plist').read_bytes())
 for key in ('PciRoot(0x0)/Pci(0x2,0x0)', 'PciRoot(0x0)/Pci(0x1F,0x3)'):
  template['DeviceProperties']['Add'].setdefault(key,{})['hda-gfx']=b'onboard-1\0'
 expected=plistlib.loads(plistlib.dumps(template))
 args=template['NVRAM']['Add']['7C436110-AB2A-4BBB-A880-FE41995C9F82']
 args['boot-args']+=' -wex-edp-blank'
 (oc/'config.plist').write_bytes(plistlib.dumps(template))
 s=src[:src.index('[[ "$EUID"')]+f'oc="{oc}"\ncfg="$oc/config.plist"\n'+src[src.index('bak="$oc'):]
 s=s.replace('root=$(cd "$(dirname "$0")/.." && pwd -P)',f'root="{root}"')
 def run(action,expect=True,fail=False):
  t=s
  if fail:t=t.replace('    mv "$tmp/new/$t" "$t"','    false')
  r=subprocess.run(['bash','-c',t,'mock',action],capture_output=True,text=True)
  print(action,r.returncode,(r.stdout+r.stderr)[-160:])
  assert (r.returncode==0)==expect
 def digest():
  return {str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in oc.rglob('*') if p.is_file() and 'Vostro-2.5' not in str(p)}
 before=digest()
 run('install',False,True)
 assert digest()==before
 run('install')
 assert plistlib.loads((oc/'config.plist').read_bytes())==expected
 run('install')
 cfg=oc/'config.plist'
 normal=cfg.read_bytes()
 cfg.write_bytes(normal+b'\n')
 run('restore',False)
 cfg.write_bytes(normal)
 run('restore')
 assert before==digest()
 run('install')
 print('roundtrip passed')
