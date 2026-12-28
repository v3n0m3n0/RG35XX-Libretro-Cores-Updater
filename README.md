# RG35XX Libretro Cores Updater

Standalone, non-destructive **Libretro Cores** updater (`Libretro-Cores-Updater.pak`) for **Anbernic RG35XX (2023 / OG)** running the **MiaUI / MinUI ecosystem**.

Updates only `/userdata/Cores/` with **11 heavy & custom-patched ARMv7 Cortex-A9 NEON cores** (standard 2D cores like `gb`/`gbc`/`nes`/`snes`/`md`/`gba`/`pce` are intentionally left untouched), backs up your existing cores automatically, and never touches ROMs, saves, BIOS files, kernel (`uImage`), or root filesystem (`/`).

> **Looking for everything in one download?** For a ready-to-flash SD card image or complete all-in-one package (kernel + system + all 20 cores + shaders + overlays + Web Manager), see **[MiaUI-Extended-Extreme-RG35XX](https://github.com/v3n0m3n0/MiaUI-Extended-Extreme-RG35XX)**.

---

## Included Cores (`v2.0.0` — 11 Heavy & Custom-Patched Cores)

| Core | System | Base & Patches | Size | MD5 |
| :--- | :--- | :--- | ---: | :--- |
| **`ppsspp_libretro.so`** | PSP | `hrydgard/ppsspp` `v2.0` + `lowram`, `v2-1`..`v2-6` (`L2` D-Pad hold, `norecentflip`) | `19,651,972 B` | `c44341fed5bd07a9a0967d3b50d2a15a` |
| **`ppsspp_xtreme_libretro.so`** | PSP *(Experimental)* | Alternative PPSSPP Xtreme build | `19,875,204 B` | `3e899a5519de801d2583e598713a4203` |
| **`yabadabadoo_libretro.so`** | Sega Saturn | `yabadabadoo` `v0.4` (`953bca6`) + `yabadabadoo-rg35xx-armhf.patch` | `2,015,560 B` | `231578c0c500f5ae4a049d751ee85d74` |
| **`parallel_n64_libretro.so`** | Nintendo 64 | `parallel-n64` Glide64 + `parallel_n64-rg35xx.patch` | `3,913,824 B` | `19ec9ed025c3f9cc2c341744505b158e` |
| **`km_morpheuscast_xtreme_libretro.so`** | Dreamcast | `morpheuscast` + patches `1`–`3` (perf/RAM/hygiene) | `4,316,708 B` | `0e06b6b1822705139e2585008b2b0436` |
| **`pcsx_rearmed_libretro.so`** | PlayStation | `pcsx_rearmed` + `pcsx_rearmed-memcard-resume.patch` | `1,368,796 B` | `cab4256d35f7c1c82ff685c20f366830` |
| **`fbneo_libretro.so`** | Arcade | `KMFDManic/FBNeo-Xtreme-Amped` (`9dac1c7`) | `45,547,588 B` | `7dc5522c22b705c1fadd753ed8b2d834` |
| **`km_mame2003_xtreme_amped_libretro.so`** | Arcade | `KMFDManic/mame2003-xtreme` (`9c034c4`) | `25,917,036 B` | `884b02cda5438fe5ecae09038f64e61d` |
| **`mednafen_vb_libretro.so`** | Virtual Boy | `mednafen_vb` + `mednafen_vb-frame-pitch.patch` | `133,800 B` | `adf17258134d9478c029f83d298c1211` |
| **`mednafen_wswan_libretro.so`** | WonderSwan | `mednafen_wswan` + `mednafen_wswan-turbo.patch` | `663,352 B` | `a5e372ad273fac148fabe851956bc5e6` |
| **`fake08_libretro.so`** | PICO-8 | `fake-08` + `fake08-zyperos-bundle.patch` | `732,952 B` | `921212bdb620653882b9fac6c7bcdfe0` |

### What's New in `v2.0.0`
- Expanded from 3 to **11 heavy & custom-patched cores**, adding **Sega Saturn (`yabadabadoo` v0.4)**, **Nintendo 64 (`parallel_n64` Glide64)**, **Dreamcast (`km_morpheuscast_xtreme`)**, **PlayStation (`pcsx_rearmed`)**, **Virtual Boy**, **WonderSwan**, **PICO-8**, and experimental **`ppsspp_xtreme`**.
- Updated **`ppsspp_libretro.so`** with `L2 + D-Pad` analog/D-pad hold (`ppsspp-v2-6-l2-dpad-hold.patch`) and `norecentflip` fix (`ppsspp-v2-5-norecentflip.patch`).
- **Default clock recommendation:** **`1488 MHz CPU / 400 MHz GPU`** on all heavy systems (`PSP`, `SS`, `N64`, `DC`, `PSX`) for best stability; optional per-game overclocking can be toggled in the pause menu.
- **Sega Saturn note:** Use Redump `.chd` or `.cue + .bin` dumps (MP3 tracks are not supported) with BIOS files in `/userdata/Bios/SS/`.

---

## Installation

1. Download **`Libretro-Cores-Updater.pak.zip`** from the [latest release](https://github.com/v3n0m3n0/RG35XX-Libretro-Cores-Updater/releases/latest) (verify with `SHA256SUMS.txt` if desired).
2. Unzip it and copy **`Libretro-Cores-Updater.pak`** to **`Tools`** on your SD card (`/mnt/SDCARD/Tools/Libretro-Cores-Updater.pak`).
3. On your RG35XX, press **`MENU`**, open **Tools**, and launch **Libretro Cores Updater**.
4. Select **Install / Update** (previous cores are backed up to `/userdata/Backup_Stock_Cores`).

To revert anytime, launch **Libretro Cores Updater** and select **Restore Previous Cores**.

---

## License & Source

- **GPL-2.0+ Cores** (`PPSSPP`, `PPSSPP Xtreme`, `Yabadabadoo`, `Parallel-N64`, `MorpheusCast Xtreme`, `PCSX-ReARMed`, `MAME 2003 Xtreme Amped`, `Mednafen VB`, `Mednafen WSwan`): See [`LICENSE`](LICENSE) and [`patches/`](patches/). Complete corresponding source for modifications is available for at least 3 years upon request via [GitHub Issues](https://github.com/v3n0m3n0/RG35XX-Libretro-Cores-Updater/issues) (GPLv2 §3(b)).
- **Non-Commercial / Other Licenses:** `FBNeo` ([`licenses/LICENSE-FBNEO.txt`](licenses/LICENSE-FBNEO.txt)), `MAME 2003` ([`licenses/LICENSE-MAME.txt`](licenses/LICENSE-MAME.txt)), `Fake-08` (MIT).
- **No ROMs or BIOS files** are included. Provided as-is, **WITHOUT ANY WARRANTY**.
- **Related:** [MiaUI-RG35XX-Unofficial-Update-Pack](https://github.com/v3n0m3n0/MiaUI-RG35XX-Unofficial-Update-Pack) · [RG35XX-Extreme-Kernel-Updater](https://github.com/v3n0m3n0/RG35XX-Extreme-Kernel-Updater) · [MiaUI-Extended-Extreme-RG35XX](https://github.com/v3n0m3n0/MiaUI-Extended-Extreme-RG35XX).
