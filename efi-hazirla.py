import hashlib
import json
from pathlib import Path
import shutil
import sys
import tempfile

if len(sys.argv) != 3:
    sys.exit("Kullanım: python3 efi-hazirla.py kaynak/EFI yeni/EFI")
here = Path(__file__).resolve().parent
source, target = map(Path, sys.argv[1:])
if target.exists():
    sys.exit("Hedef zaten var.")
manifest = json.loads((here / "dosyalar.json").read_text())
target.parent.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
    tree = Path(tmp) / "EFI"
    for name, expected in manifest.items():
        rel = Path(name)
        if rel.is_absolute() or ".." in rel.parts:
            sys.exit("Geçersiz dosya yolu.")
        dest = tree / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / rel, dest)
        if hashlib.sha256(dest.read_bytes()).hexdigest() != expected:
            sys.exit(f"Sürüm uyuşmuyor: {rel}")
    shutil.copyfile(here / "EFI/OC/config.plist", tree / "OC/config.plist")
    tree.rename(target)
print("EFI oluşturuldu. Açılıştan önce kendi SMBIOS bilgilerinizi girin.")
