#!/usr/bin/env python3
import hashlib
import json
import plistlib
import sys
import tempfile
import uuid
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import efi_creator


def check(condition, message):
    if not condition:
        raise AssertionError(message)


def main():
    with tempfile.TemporaryDirectory(prefix="efi-creator-test-") as temp:
        root = Path(temp)
        repo = root / "repo"
        (repo / "EFI/OC/Kexts/UTBMap.kext/Contents").mkdir(parents=True)
        template = {
            "PlatformInfo": {
                "Generic": {
                    "SystemProductName": "MacBookPro16,2",
                    "SystemSerialNumber": "",
                    "MLB": "",
                    "SystemUUID": "",
                    "ROM": b"",
                }
            },
            "Kernel": {"Add": []},
            "NVRAM": {"Add": {}},
        }
        (repo / "EFI/OC/config.plist").write_bytes(plistlib.dumps(template))
        utbmap = plistlib.dumps({"IOKitPersonalities": {"XHCI": {"IOPCIPrimaryMatch": "0x51ed8086"}}})
        (repo / "EFI/OC/Kexts/UTBMap.kext/Contents/Info.plist").write_bytes(utbmap)

        payload = {
            "BOOT/BOOTx64.efi": b"test-boot-binary",
            "OC/ACPI/SSDT-EC.aml": b"test-ssdt-aml",
        }
        manifest = {name: hashlib.sha256(data).hexdigest() for name, data in payload.items()}
        manifest[efi_creator.UTBMAP_REL] = hashlib.sha256(utbmap).hexdigest()
        (repo / "files.json").write_text(json.dumps(manifest), encoding="utf-8")

        source_zip = root / "source-efi.zip"
        with zipfile.ZipFile(source_zip, "w", compression=zipfile.ZIP_DEFLATED) as archive:
            for name, data in payload.items():
                archive.writestr("EFI/" + name, data)
            archive.writestr("EFI/OC/config.plist", plistlib.dumps({"private": "SOURCE-CONFIG-MUST-NOT-COPY"}))

        macserial = root / "macserial"
        macserial.write_text(
            "#!/bin/sh\nprintf 'C02ABC123XYZ | C0209123456789ABC\\n'\n",
            encoding="utf-8",
        )
        macserial.chmod(0o755)
        output = root / "out/EFI"
        result = efi_creator.create_efi(source_zip, output, repo, str(macserial))

        check((output / "BOOT/BOOTx64.efi").read_bytes() == payload["BOOT/BOOTx64.efi"], "boot file copied")
        check((output / "OC/ACPI/SSDT-EC.aml").read_bytes() == payload["OC/ACPI/SSDT-EC.aml"], "SSDT copied")
        check((output / "OC/Kexts/UTBMap.kext/Contents/Info.plist").read_bytes() == utbmap, "repo UTBMap copied")
        generic = plistlib.loads((output / "OC/config.plist").read_bytes())["PlatformInfo"]["Generic"]
        check(generic["SystemSerialNumber"] == "C02ABC123XYZ", "generated serial used")
        check(generic["MLB"] == "C0209123456789ABC", "generated MLB used")
        check(str(uuid.UUID(generic["SystemUUID"])) == generic["SystemUUID"].lower(), "UUID is valid")
        check(len(generic["ROM"]) == 6, "ROM is six bytes")
        check(generic["ROM"][0] & 1 == 0 and generic["ROM"][0] & 2 == 2, "ROM is locally administered unicast")
        check("SOURCE-CONFIG-MUST-NOT-COPY" not in (output / "OC/config.plist").read_text(), "source config was not copied")
        check(result["model"] == "MacBookPro16,2", "SMBIOS model retained")

        try:
            efi_creator.create_efi(source_zip, output, repo, str(macserial))
        except efi_creator.CreatorError:
            pass
        else:
            raise AssertionError("existing output must not be overwritten")

        bad_zip = root / "bad-source.zip"
        with zipfile.ZipFile(bad_zip, "w") as archive:
            archive.writestr("EFI/BOOT/BOOTx64.efi", b"wrong hash")
        bad_output = root / "bad-out/EFI"
        try:
            efi_creator.create_efi(bad_zip, bad_output, repo, str(macserial))
        except efi_creator.CreatorError as exc:
            check("Version mismatch" in str(exc), "hash mismatch detected")
        else:
            raise AssertionError("source hash mismatch must fail")
        check(not bad_output.exists(), "failed build leaves no output EFI")

    print("PASS: EFI Creator ZIP input, SHA-256, SSDT copy, sanitized config, fresh SMBIOS, overwrite protection")


if __name__ == "__main__":
    main()
