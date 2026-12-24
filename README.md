# RG35XX Libretro Cores Updater

Standalone, non-destructive **Libretro Cores** updater (`Libretro-Cores-Updater.pak`) for **Anbernic RG35XX (2023 / OG)** running the **MiaUI / MinUI ecosystem**.

It updates only `/userdata/Cores/` with optimized ARMv7 Cortex-A9 NEON cores, backs up your existing cores automatically, and never touches ROMs, saves, BIOS files, ports, kernel (`uImage`), or root filesystem (`/`).

---

## Included Cores (`v1.1.0`)

| Core | Base | Target Path | Size | MD5 |
| :--- | :--- | :--- | ---: | :--- |
| **`ppsspp_libretro.so`** | `hrydgard/ppsspp` **`v2.0`** (`30ac244`) + MiaUI `v3.0.2` / RG35XX patches | `/userdata/Cores/ppsspp_libretro.so` | `19,642,724 B` (`18.7 MiB`) | `9344d68749cab70cb50958c810f83b65` |
| **`km_mame2003_xtreme_amped_libretro.so`** | `KMFDManic/mame2003-xtreme` (`9c034c4`) | `/userdata/Cores/km_mame2003_xtreme_amped_libretro.so` | `25,917,036 B` (`24.7 MiB`) | `884b02cda5438fe5ecae09038f64e61d` |
| **`fbneo_libretro.so`** | `KMFDManic/FBNeo-Xtreme-Amped` (`9dac1c7`) | `/userdata/Cores/fbneo_libretro.so` | `45,547,588 B` (`43.4 MiB`) | `7dc5522c22b705c1fadd753ed8b2d834` |

### What's New in `v1.1.0`
- **PPSSPP `v2.3` (hybrid):** Combines RG35XX PowerVR GLES 2.0 OOM/CLUT/CHD/shader-cache fixes with **MiaUI `v3.0.2`** upstream optimizations (inline ARMv7 NEON math, `GLES2` plane handling, streaming texture recycling, `ppsspp_dpad_mode`, 1 MB savestate alignment). **`150%–300%` FPS gain** vs. stock `v1.20.4`, zero X11 dependencies.
- **MAME 2003 Xtreme Amped:** Cortex-A9 NEON build (`USE_CYCLONE=1`) with RG35XX video fixes for fast arcade emulation (MAME 0.78 ROMsets).
- **FinalBurn Neo (`FBNeo-Xtreme-Amped`):** Arcade-only Cortex-A9 NEON build with 7z and CHD support.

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

## License & Source

- **PPSSPP (`ppsspp_libretro.so`) — GNU GPL v2.0+ ([`LICENSE`](LICENSE)):** Built from [`hrydgard/ppsspp`](https://github.com/hrydgard/ppsspp) `v2.0` (`30ac244`) with RG35XX patches and optimizations derived from [`MiaUI-GPU-RG35XX`](https://github.com/miaui-cfw/MiaUI-GPU-RG35XX) (`v3.0.2`) in [`patches/`](patches/) and [`tools/build_ppsspp_core.ps1`](tools/build_ppsspp_core.ps1), modified on `2026-12-24` by `@v3n0m3n0` (GPLv2 §2(a)). Complete corresponding source is available for at least 3 years upon request via [GitHub Issues](https://github.com/v3n0m3n0/RG35XX-Libretro-Cores-Updater/issues) (GPLv2 §3(b)).
- **MAME 2003 Xtreme Amped (`km_mame2003_xtreme_amped_libretro.so`) — MAME License (Non-Commercial) ([`licenses/LICENSE-MAME.txt`](licenses/LICENSE-MAME.txt)):** Built from [`KMFDManic/mame2003-xtreme`](https://github.com/KMFDManic/mame2003-xtreme) (`9c034c4`, derived from MAME 0.78) with [`patches/mame2003-xtreme-rg35xx-video.patch`](patches/mame2003-xtreme-rg35xx-video.patch) and [`tools/build_mame2003_xtreme_core.ps1`](tools/build_mame2003_xtreme_core.ps1).
- **FinalBurn Neo (`fbneo_libretro.so`) — FBNeo License (Non-Commercial) ([`licenses/LICENSE-FBNEO.txt`](licenses/LICENSE-FBNEO.txt)):** Built from [`KMFDManic/FBNeo-Xtreme-Amped`](https://github.com/KMFDManic/FBNeo-Xtreme-Amped) (`9dac1c7`, upstream [FinalBurn Neo](https://neo-source.com)) with [`patches/fbneo-xtreme-rg35xx-error-fmt.patch`](patches/fbneo-xtreme-rg35xx-error-fmt.patch) and [`tools/build_fbneo_xtreme_core.ps1`](tools/build_fbneo_xtreme_core.ps1).
- **Non-Commercial / No ROMs:** No copyrighted ROM images are included. MAME and FBNeo cores are strictly for non-commercial use under their respective licenses.
- **No Warranty (GPLv2 §§11–12):** Provided as-is, **WITHOUT ANY WARRANTY** of any kind.
- **Related:** [MiaUI-RG35XX-Unofficial-Update-Pack](https://github.com/v3n0m3n0/MiaUI-RG35XX-Unofficial-Update-Pack) · [RG35XX-Extreme-Kernel-Updater](https://github.com/v3n0m3n0/RG35XX-Extreme-Kernel-Updater).
