#!/usr/bin/env python3
"""Build a Dell Vostro 3520 EFI from verified source files and a sanitized config."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import plistlib
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
import uuid
import zipfile
from pathlib import Path, PurePosixPath

OPENCORE_REPO = "https://github.com/acidanthera/OpenCorePkg.git"
OPENCORE_TAG = "1.0.8"
UTBMAP_REL = "OC/Kexts/UTBMap.kext/Contents/Info.plist"


class CreatorError(RuntimeError):
    pass


class SourceEFI:
    def __init__(self, path: Path):
        self.archive: zipfile.ZipFile | None = None
        self.root: Path | None = None
        self.prefix = ""
        if path.is_dir():
            if (path / "EFI" / "BOOT").is_dir() and (path / "EFI" / "OC").is_dir():
                self.root = path / "EFI"
            elif (path / "BOOT").is_dir() and (path / "OC").is_dir():
                self.root = path
            else:
                raise CreatorError("Source folder must contain BOOT/ and OC/, or EFI/ containing them.")
        elif path.is_file() and zipfile.is_zipfile(path):
            self.archive = zipfile.ZipFile(path, "r")
            names = set(self.archive.namelist())
            if "EFI/BOOT/BOOTx64.efi" in names:
                self.prefix = "EFI/"
            elif "BOOT/BOOTx64.efi" not in names:
                self.close()
                raise CreatorError("ZIP must contain EFI/BOOT/BOOTx64.efi or BOOT/BOOTx64.efi.")
        else:
            raise CreatorError("Source must be an EFI folder or a .zip archive.")

    def read(self, relative: str) -> tuple[bytes, int]:
        safe = PurePosixPath(relative)
        if safe.is_absolute() or ".." in safe.parts or "\\" in relative:
            raise CreatorError(f"Unsafe manifest path: {relative}")
        if self.root is not None:
            path = self.root.joinpath(*safe.parts)
            if not path.is_file():
                raise CreatorError(f"Missing source file: {relative}")
            if path.is_symlink():
                raise CreatorError(f"Symlinks are not accepted in source EFI: {relative}")
            return path.read_bytes(), path.stat().st_mode & 0o777

        assert self.archive is not None
        member = self.prefix + safe.as_posix()
        try:
            info = self.archive.getinfo(member)
        except KeyError as exc:
            raise CreatorError(f"Missing file in source ZIP: {member}") from exc
        mode = (info.external_attr >> 16) & 0o777
        return self.archive.read(info), mode or 0o644

    def close(self) -> None:
        if self.archive is not None:
            self.archive.close()
            self.archive = None


def find_or_build_macserial(explicit: str | None, work: Path) -> Path:
    if explicit:
        candidate = Path(explicit).expanduser().resolve()
        if not candidate.is_file() or not os.access(candidate, os.X_OK):
            raise CreatorError(f"--macserial must point to an executable file: {candidate}")
        return candidate

    found = shutil.which("macserial")
    if found:
        return Path(found)

    git = shutil.which("git")
    make = shutil.which("make")
    compiler = shutil.which("clang") or shutil.which("cc")
    if not git or not make or not compiler:
        raise CreatorError(
            "macserial was not found. Install Xcode Command Line Tools (git, make, clang), "
            "or pass --macserial /path/to/macserial."
        )

    checkout = work / "OpenCorePkg"
    print(f"Building official macserial from OpenCorePkg {OPENCORE_TAG}...")
    try:
        subprocess.run(
            [git, "clone", "--depth", "1", "--branch", OPENCORE_TAG, OPENCORE_REPO, str(checkout)],
            check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        )
        subprocess.run(
            [make, "-C", str(checkout / "Utilities" / "macserial"), f"CC={compiler}"],
            check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        )
    except subprocess.CalledProcessError as exc:
        raise CreatorError("Could not build macserial from OpenCorePkg:\n" + (exc.stdout or "")[-4000:]) from exc

    candidate = checkout / "Utilities" / "macserial" / "macserial"
    if not candidate.is_file():
        raise CreatorError("OpenCorePkg build completed but macserial binary was not produced.")
    candidate.chmod(candidate.stat().st_mode | 0o111)
    return candidate


def generate_smbios(macserial: Path, product_name: str) -> dict[str, object]:
    try:
        result = subprocess.run(
            [str(macserial), "--generate", "--model", product_name, "--num", "1"],
            check=True, capture_output=True, text=True,
        )
    except subprocess.CalledProcessError as exc:
        raise CreatorError(
            "macserial could not generate identifiers: " + (exc.stderr or exc.stdout or "unknown error")
        ) from exc

    pair = None
    for line in result.stdout.splitlines():
        match = re.fullmatch(r"\s*([A-Z0-9]{10,12})\s*\|\s*([A-Z0-9]{13,17})\s*", line)
        if match:
            pair = match.group(1), match.group(2)
            break
    if pair is None:
        raise CreatorError("macserial returned an unexpected result; no SMBIOS values were written.")

    serial, mlb = pair
    rom = bytearray(secrets.token_bytes(6))
    rom[0] = (rom[0] & 0xFC) | 0x02
    return {
        "SystemSerialNumber": serial,
        "MLB": mlb,
        "SystemUUID": str(uuid.uuid4()).upper(),
        "ROM": bytes(rom),
    }


def create_efi(source_path: Path, target: Path, repo_root: Path,
               macserial_arg: str | None = None, drivers: Path | None = None) -> dict[str, str]:
    manifest_path = repo_root / "files.json"
    template_config = repo_root / "EFI" / "OC" / "config.plist"
    utbmap_path = repo_root / "EFI" / UTBMAP_REL
    if not manifest_path.is_file() or not template_config.is_file() or not utbmap_path.is_file():
        raise CreatorError("Repository is missing files.json, sanitized config.plist, or UTBMap.")
    if target.exists():
        raise CreatorError(f"Destination already exists; refusing to overwrite: {target}")

    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise CreatorError(f"Could not read files.json: {exc}") from exc
    if not isinstance(manifest, dict) or not manifest:
        raise CreatorError("files.json is empty or malformed.")

    try:
        config = plistlib.loads(template_config.read_bytes())
    except Exception as exc:
        raise CreatorError(f"Could not parse sanitized config.plist: {exc}") from exc
    generic = config.get("PlatformInfo", {}).get("Generic")
    if not isinstance(generic, dict):
        raise CreatorError("Template config has no PlatformInfo -> Generic dictionary.")
    product_name = generic.get("SystemProductName")
    if not isinstance(product_name, str) or not product_name:
        raise CreatorError("Template config has no SystemProductName.")

    target.parent.mkdir(parents=True, exist_ok=True)
    source = SourceEFI(source_path)
    try:
        with tempfile.TemporaryDirectory(prefix="vostro-efi-build-", dir=str(target.parent)) as temp_name:
            temp_root = Path(temp_name)
            tree = temp_root / "EFI"
            overrides = {}
            if drivers is not None:
                overrides = json.loads((repo_root / "v2.5/drivers.json").read_text())
                if len(overrides) != 4 or not set(overrides).issubset(manifest):
                    raise CreatorError("Invalid v2.5 driver manifest")
            copied = 0
            for name, expected in manifest.items():
                rel = PurePosixPath(name)
                if rel.is_absolute() or ".." in rel.parts or "\\" in name:
                    raise CreatorError(f"Invalid manifest path: {name}")
                if not isinstance(expected, str) or not re.fullmatch(r"[0-9a-fA-F]{64}", expected):
                    raise CreatorError(f"Invalid SHA-256 entry for {name}")
                if name in overrides:
                    selected = drivers.joinpath(*rel.parts[2:])
                    data = selected.read_bytes()
                    expected = overrides[name]
                    mode = 0o755 if 'MacOS' in rel.parts else 0o644
                elif name == UTBMAP_REL:
                    data = utbmap_path.read_bytes()
                    mode = utbmap_path.stat().st_mode & 0o777
                else:
                    data, mode = source.read(name)
                actual = hashlib.sha256(data).hexdigest()
                if actual.lower() != expected.lower():
                    raise CreatorError(f"Version mismatch for {name}: got {actual}, expected {expected}")
                destination = tree.joinpath(*rel.parts)
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(data)
                destination.chmod(mode or 0o644)
                copied += 1

            # The V12 patches are specific to the stock Dell graphics binary.
            graphics = [x for x in config["Kernel"].get("Patch", []) if x.get("Enabled") and x.get("Identifier") == "org.b00t0x.WhateverXe"]
            if graphics:
                image = (tree / "OC/Kexts/WhateverXe.kext/Contents/MacOS/WhateverXe").read_bytes()
                if len(graphics) != 8:
                    raise CreatorError("Expected eight V12 Dell graphics patches")
                for patch in graphics:
                    if image.count(patch["Find"]) != 1 or patch["MaxKernel"] != "25.99.99":
                        raise CreatorError("V12 binary mismatch: " + patch["Comment"])
                    image = image.replace(patch["Find"], patch["Replace"])
                for name in ("WhateverXe.kext", "CS8409HDA.kext", "RTL88WiFi.kext"):
                    if not any(x["BundlePath"] == name and x["Enabled"] and x["MaxKernel"] == "25.99.99" for x in config["Kernel"]["Add"]):
                        raise CreatorError("Missing Tahoe profile for " + name)
            identifiers = generate_smbios(find_or_build_macserial(macserial_arg, temp_root), product_name)
            generic.update(identifiers)
            config_path = tree / "OC" / "config.plist"
            config_path.parent.mkdir(parents=True, exist_ok=True)
            config_path.write_bytes(plistlib.dumps(config, fmt=plistlib.FMT_XML, sort_keys=False))
            verified = plistlib.loads(config_path.read_bytes())
            final_generic = verified["PlatformInfo"]["Generic"]
            for key in ("SystemSerialNumber", "MLB", "SystemUUID", "ROM"):
                if not final_generic.get(key):
                    raise CreatorError(f"Generated SMBIOS field is empty: {key}")
            if len(final_generic["ROM"]) != 6:
                raise CreatorError("Generated ROM must contain exactly six bytes.")
            tree.rename(target)
    finally:
        source.close()

    return {
        "model": product_name,
        "files": str(copied),
        "serial": str(identifiers["SystemSerialNumber"]),
        "mlb": str(identifiers["MLB"]),
        "uuid": str(identifiers["SystemUUID"]),
        "rom": bytes(identifiers["ROM"]).hex().upper(),
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Create a verified Dell Vostro 3520 EFI and generate fresh SMBIOS identifiers."
    )
    parser.add_argument("source", type=Path,
                        help="Source EFI folder or EFI.zip containing the matching binaries and SSDTs")
    parser.add_argument("destination", type=Path,
                        help="New output EFI folder; it must not already exist")
    parser.add_argument("--macserial",
                        help="Path to an existing macserial executable; otherwise official OpenCorePkg is built")
    parser.add_argument("--drivers", type=Path, help="Extracted v2.5 drivers directory for experimental Wi-Fi and Bluetooth")
    args = parser.parse_args(argv)
    repo_root = Path(__file__).resolve().parent
    try:
        result = create_efi(args.source.expanduser().resolve(),
                            args.destination.expanduser().resolve(), repo_root, args.macserial, args.drivers)
    except (CreatorError, OSError) as exc:
        print(f"EFI Creator: ERROR: {exc}", file=sys.stderr)
        return 1
    print("\nEFI CREATED SUCCESSFULLY")
    print(f"SMBIOS model : {result['model']}")
    print(f"Files copied : {result['files']} (SHA-256 verified)")
    print("Fresh per-build identifiers generated: serial, MLB, UUID and ROM")
    print(f"Output       : {args.destination.resolve()}")
    print("\nKeep this EFI private. Do not reuse another person's SMBIOS values.")
    print("The random ROM is not your physical NIC MAC; Apple iServices are not guaranteed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
