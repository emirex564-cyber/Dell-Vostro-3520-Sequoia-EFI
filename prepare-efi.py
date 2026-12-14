import hashlib
import json
from pathlib import Path
import shutil
import sys
import tempfile

if len(sys.argv) != 3:
    sys.exit("Usage: python3 prepare-efi.py source/EFI new/EFI")
here = Path(__file__).resolve().parent
source, target = map(Path, sys.argv[1:])
if target.exists():
    sys.exit("The destination already exists.")
manifest = json.loads((here / "files.json").read_text())
target.parent.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
    tree = Path(tmp) / "EFI"
    for name, expected in manifest.items():
        rel = Path(name)
        if rel.is_absolute() or ".." in rel.parts:
            sys.exit("Invalid file path.")
        dest = tree / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        # UTBMap is a codeless, model-specific map maintained in this repository.
        # All other EFI payload files still come from the verified local source EFI.
        source_file = (here / "EFI" / rel
                       if name == "OC/Kexts/UTBMap.kext/Contents/Info.plist"
                       else source / rel)
        shutil.copyfile(source_file, dest)
        if hashlib.sha256(dest.read_bytes()).hexdigest() != expected:
            sys.exit(f"Version mismatch: {rel}")
    shutil.copyfile(here / "EFI/OC/config.plist", tree / "OC/config.plist")
    tree.rename(target)
print("EFI created. Enter your own SMBIOS information before booting.")
