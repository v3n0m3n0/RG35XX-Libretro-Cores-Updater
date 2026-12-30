#!/usr/bin/env python3
"""Builds Libretro-Cores-Updater.pak.zip (11 heavy & custom-patched cores).

Reuses the exact Libretro-Cores-Updater.pak installer shell (launch.sh +
updater.py) from the existing package, replacing payload/ and manifest.json
with the 11 selected ARMv7 Cortex-A9 NEON cores from sibling RG35XX/build/cores/.
Excludes standard 2D cores (gb/gbc/nes/snes/md/gba/pce).
"""
import argparse
import hashlib
import json
import pathlib
import stat
import zipfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_SOURCE_DIR = REPO_ROOT.parent / "RG35XX"

CORE_WHITELIST = [
    "ppsspp_libretro.so",
    "ppsspp_xtreme_libretro.so",
    "yabadabadoo_libretro.so",
    "parallel_n64_libretro.so",
    "km_morpheuscast_xtreme_libretro.so",
    "pcsx_rearmed_libretro.so",
    "fbneo_libretro.so",
    "km_mame2003_xtreme_amped_libretro.so",
    "mednafen_vb_libretro.so",
    "mednafen_wswan_libretro.so",
    "fake08_libretro.so",
]

VERSION = "2.1.0"


def _verify_arm32_elf(path: pathlib.Path) -> None:
    hdr = path.read_bytes()[:20]
    if hdr[:4] != b"\x7fELF" or hdr[4] != 1 or hdr[5] != 1 or hdr[18:20] != b"\x28\x00":
        raise ValueError(f"{path.name} is not a valid 32-bit little-endian ARM ELF")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source-dir", type=pathlib.Path, default=DEFAULT_SOURCE_DIR)
    args = parser.parse_args()

    cores_dir = args.source_dir.resolve() / "build" / "cores"
    out_zip = REPO_ROOT / "release" / "Libretro-Cores-Updater.pak.zip"
    sums_path = REPO_ROOT / "release" / "SHA256SUMS.txt"

    # Extract existing installer shell files (launch.sh, updater.py, etc. — everything except payload/ and manifest.json)
    shell_files: dict[str, tuple[bytes, int]] = {}
    with zipfile.ZipFile(out_zip, "r") as zin:
        for info in zin.infolist():
            if info.is_dir():
                continue
            if info.filename.startswith("Libretro-Cores-Updater.pak/payload/"):
                continue
            if info.filename == "Libretro-Cores-Updater.pak/manifest.json":
                continue
            mode = (info.external_attr >> 16) & 0xFFFF
            if mode == 0:
                mode = 0o755 if info.filename.endswith((".sh", ".py")) else 0o644
            shell_files[info.filename] = (zin.read(info.filename), mode)

    if "Libretro-Cores-Updater.pak/launch.sh" not in shell_files:
        raise RuntimeError("Missing Libretro-Cores-Updater.pak/launch.sh in base zip")

    manifest = {
        "name": "Libretro Cores Updater",
        "version": VERSION,
        "backup_dir": "/userdata/Backup_Stock_Cores",
        "manage_modules": False,
        "obsolete_files": [
            "/userdata/Cores/ppsspp_v2_libretro.so",
        ],
        "files": [],
    }

    tmp_zip = out_zip.with_suffix(".zip.tmp")
    with zipfile.ZipFile(tmp_zip, "w", compression=zipfile.ZIP_DEFLATED) as zout:
        for fname, (data, mode) in sorted(shell_files.items()):
            zi = zipfile.ZipInfo(fname, date_time=(2026, 12, 31, 0, 0, 0))
            zi.create_system = 3
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = ((stat.S_IFREG | mode) & 0xFFFF) << 16
            zout.writestr(zi, data)

        print(f"=== {len(CORE_WHITELIST)} Cores ===")
        for core_name in CORE_WHITELIST:
            src = cores_dir / core_name
            if not src.is_file():
                raise FileNotFoundError(f"Missing core binary: {src}")
            _verify_arm32_elf(src)
            data = src.read_bytes()
            md5 = hashlib.md5(data).hexdigest()
            manifest["files"].append({
                "name": core_name,
                "dest": f"/userdata/Cores/{core_name}",
                "mode": "755",
                "md5": md5,
                "size": len(data),
            })
            zi = zipfile.ZipInfo(f"Libretro-Cores-Updater.pak/payload/{core_name}", date_time=(2026, 12, 31, 0, 0, 0))
            zi.create_system = 3
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = ((stat.S_IFREG | 0o755) & 0xFFFF) << 16
            zout.writestr(zi, data)
            print(f"  {core_name:36s} {len(data):>10d} B  md5={md5}")

        zi_m = zipfile.ZipInfo("Libretro-Cores-Updater.pak/manifest.json", date_time=(2026, 12, 31, 0, 0, 0))
        zi_m.create_system = 3
        zi_m.compress_type = zipfile.ZIP_DEFLATED
        zi_m.external_attr = ((stat.S_IFREG | 0o644) & 0xFFFF) << 16
        zout.writestr(zi_m, (json.dumps(manifest, indent=2) + "\n").encode("utf-8"))

    tmp_zip.replace(out_zip)
    zsha = hashlib.sha256(out_zip.read_bytes()).hexdigest()
    sums_path.write_text(f"{zsha}  Libretro-Cores-Updater.pak.zip\n", encoding="utf-8", newline="\n")
    print(f"[OK] Built {out_zip.name} ({out_zip.stat().st_size} B, SHA-256: {zsha})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
