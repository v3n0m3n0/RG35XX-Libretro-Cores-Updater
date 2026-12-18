# RG35XX Libretro Cores Updater

Standalone, non-destructive **Libretro Cores** updater (`Libretro-Cores-Updater.pak`) for **Anbernic RG35XX (2023 / OG)** running the **MiaUI / MinUI ecosystem**.

It updates only `/userdata/Cores/` with optimized ARMv7 cores, backs up your existing cores automatically, and never touches ROMs, saves, BIOS files, ports, kernel (`uImage`), or root filesystem (`/`).

---

## Included Core (`v1.0.0` — PPSSPP `v2.2` Low-RAM)

| Core | Base | Target Path | Size | MD5 |
| :--- | :--- | :--- | ---: | :--- |
| **`ppsspp_libretro.so`** | `hrydgard/ppsspp` **`v2.0`** (`30ac244`) | `/userdata/Cores/ppsspp_libretro.so` | `19,723,588 B` | `6ccdb029df35f6181ae8d072834cdfc2` |

- **`150%–300%` FPS gain** in demanding 3D titles vs. the stock **`v1.20.4`** core (`30.9 MB` -> `19.7 MB`), with fewer micro-stutters.
- **PowerVR GLES 2.0 memory stability:** >50% lower peak VRAM/RAM usage and `0.0 MB` ZRAM swap pressure, preventing OOM crashes.
- **Zero X11 / Wayland dependencies:** Pure EGL/GLESv2 build for MiaUI / MinUI rootfs.

---

## Installation

1. Download **`Libretro-Cores-Updater.pak.zip`** from the [latest release](https://github.com/v3n0m3n0/RG35XX-Libretro-Cores-Updater/releases/latest) (verify with `SHA256SUMS.txt` if desired).
2. Unzip it and copy **`Libretro-Cores-Updater.pak`** to **`Tools`** on your SD card (`/mnt/SDCARD/Tools/Libretro-Cores-Updater.pak`).
3. On your RG35XX, press **`MENU`**, open **Tools**, and launch **Libretro Cores Updater**.
4. Select **Install / Update** (previous cores are backed up to `/userdata/Backup_Stock_Cores`).

To revert anytime, launch **Libretro Cores Updater** and select **Restore Previous Cores**.

---

## Recommended `PSP.pak/default.cfg` Settings

`Libretro-Cores-Updater.pak` does not overwrite your configs. Recommended options for `/userdata/Emus/PSP.pak/default.cfg`:

```ini
ppsspp_psp_model = psp_1000
ppsspp_cpu_core = JIT
ppsspp_depth_raster = off
ppsspp_texture_filtering = Auto
ppsspp_locked_cpu_speed = disabled
ppsspp_io_timing_method = Host
ppsspp_inflight_frames = Up to 2
ppsspp_force_lag_sync = disabled
ppsspp_detect_vsync_swap_interval = disabled
ppsspp_smart_2d_texture_filtering = disabled
```

---

## License & Source (GNU GPL v2+)

- **License:** **GNU GPL v2.0 (or later)** — see [`LICENSE`](LICENSE) (includes full GPLv2 text & PSPSDK BSD notice). Free to use, modify, and redistribute in custom builds/CFW images under GPLv2+.
- **Source & Modifications:** Built from [`hrydgard/ppsspp`](https://github.com/hrydgard/ppsspp) `v2.0` (`30ac244`) with RG35XX patches in [`patches/`](patches/) and [`tools/build_ppsspp_core.ps1`](tools/build_ppsspp_core.ps1), modified on `2026-12-16` by `@v3n0m3n0` (GPLv2 §2(a)).
- **Written Offer (GPLv2 §3(b)):** Complete corresponding source is available for at least 3 years upon request via [GitHub Issues](https://github.com/v3n0m3n0/RG35XX-Libretro-Cores-Updater/issues).
- **No Warranty (GPLv2 §§11–12):** Provided as-is, **WITHOUT ANY WARRANTY** of any kind.
- **Related:** [MiaUI-RG35XX-Unofficial-Update-Pack](https://github.com/v3n0m3n0/MiaUI-RG35XX-Unofficial-Update-Pack).
