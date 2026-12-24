param(
    [string]$RepoUrl = "https://github.com/KMFDManic/FBNeo-Xtreme-Amped.git",
    [string]$SrcName = "fbneo-xtreme-src",
    [string]$OutName = "fbneo_libretro.so",
    [int]$UseCyclone = 1
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$SrcDir = Join-Path $Root "build\$SrcName"
$OutDir = Join-Path $Root "build\cores"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if (-not (Test-Path (Join-Path $SrcDir ".git"))) {
    Write-Host "Cloning $RepoUrl into $SrcDir..."
    git clone --depth 1 $RepoUrl $SrcDir
    if ($LASTEXITCODE -ne 0) { throw "git clone $RepoUrl failed" }
} else {
    Write-Host "Using existing $SrcDir"
}

Write-Host "=== Building $OutName in Docker (RG35XX Cortex-A9 NEON, Arcade-only + 7z) ==="
$dockerScript = @'
set -e
SRC_DIR="/root/workspace/build/${SRC_NAME:-fbneo-xtreme-src}"
OUT_SO="/root/workspace/build/cores/${OUT_NAME:-fbneo_libretro.so}"
TOOLCHAIN="/opt/rg35xx/bin/arm-buildroot-linux-gnueabihf-"
CC="${TOOLCHAIN}gcc"
CXX="${TOOLCHAIN}g++"
AR="${TOOLCHAIN}ar"
STRIP="${TOOLCHAIN}strip"
READELF="${TOOLCHAIN}readelf"
NM="${TOOLCHAIN}nm"

BUILD=/tmp/fbneo_xtreme_build
rm -rf "$BUILD"
mkdir -p "$BUILD"
echo "Copying sources to $BUILD for fast native-FS compilation..."
cp -a "$SRC_DIR/." "$BUILD/"
cd "$BUILD"

# Normalize CRLF -> LF on modified/patched files
for f in src/burner/libretro/libretro.cpp src/burner/libretro/ugui_tools.c src/burner/libretro/Makefile src/burner/libretro/Makefile.common src/burner/libretro/Makefile.all; do
    [ -f "$f" ] && sed -i 's/\r$//' "$f"
done

for PATCH in /root/workspace/patches/fbneo-xtreme-*.patch; do
    [ -f "$PATCH" ] || continue
    echo "Applying patch: $(basename "$PATCH")"
    git -c safe.directory="$BUILD" -C "$BUILD" apply --ignore-whitespace "$PATCH"
done

# Trim 11 non-Arcade home console/computer driver dirs from Makefile.common
LIBRETRO_DIR="$BUILD/src/burner/libretro"
python3 - "$LIBRETRO_DIR/Makefile.common" <<'PY'
import sys, re
p = sys.argv[1]
txt = open(p, "r").read()
drop = {
    "CHANNELF_DIR", "COLECO_DIR", "GBA_DIR", "MD_DIR", "MSX_DIR",
    "NES_DIR", "PCE_DIR", "SG1000_DIR", "SMS_DIR", "SNES_DIR", "SPECTRUM_DIR"
}
lines = txt.splitlines(True)
out = []
in_drv = False
removed = 0
for line in lines:
    if line.startswith("FBNEO_BURN_DRIVERS_DIRS :="):
        in_drv = True
    if in_drv:
        hit = any(f"$({d})" in line for d in drop)
        if hit:
            removed += 1
            continue
        if line.strip() == "$(FBNEO_BURN_DRIVERS_DIR)":
            in_drv = False
    out.append(line)
assert removed == len(drop), f"Expected to remove {len(drop)} console dirs, removed {removed}"
open(p, "w").write("".join(out))
print(f"Trimmed {removed} console driver dirs from Makefile.common")
PY

# Blacklist Atari 2600 console driver inside ATARI_DIR
python3 - "$LIBRETRO_DIR/Makefile.all" <<'PY'
import sys
p = sys.argv[1]
txt = open(p, "r").read()
needle = "BURN_BLACKLIST += $(ADSP2100_CPU_DIR)/2100ops.c \\\n"
assert needle in txt, "BURN_BLACKLIST anchor not found"
txt = txt.replace(needle, needle + "\t$(ATARI_DIR)/d_atari2600.cpp \\\n", 1)
open(p, "w").write(txt)
print("Blacklisted $(ATARI_DIR)/d_atari2600.cpp in Makefile.all")
PY

cd "$LIBRETRO_DIR"

# Generate consistent driverlist.h and tables sequentially (-j1; GNU Make 4.3 ignores .WAIT)
run_build() {
    local use_cyclone="$1"
    echo "=== Building FBNeo-Xtreme-Amped (Arcade-only + 7z, USE_CYCLONE=${use_cyclone}) ==="
    rm -f fbneo_libretro.so

    cat > Makefile.rg35xx <<EOF
CC := ${CC}
CXX := ${CXX}
AR := ${AR}
platform := unix
HAVE_NEON := 1
USE_CYCLONE := ${use_cyclone}
EXTERNAL_ZLIB := 1
INCLUDE_7Z_SUPPORT := 1
INCLUDE_CHD_SUPPORT := 1
FASTMATH := 1
USE_SPEEDHACKS := 1
USE_EXPERIMENTAL_FLAGS := 0
REGEN_HEADERS := 0
ARCH := arm
FBNEO_DEFINES := -DSUPPORT_SPLIT_DRIVER -DBUILD_ATARI -DBUILD_CAPCOM -DBUILD_CAVE -DBUILD_CPS3 -DBUILD_DATAEAST -DBUILD_GALAXIAN -DBUILD_IREM -DBUILD_KONAMI -DBUILD_MIDWAY -DBUILD_NEOGEO -DBUILD_PGM -DBUILD_PGM2 -DBUILD_PRE90S -DBUILD_PSIKYO -DBUILD_PST90S -DBUILD_SEGA -DBUILD_TAITO -DBUILD_TOAPLAN
PLATFORM_DEFINES := -marm -mcpu=cortex-a9 -mfpu=neon -mfloat-abi=hard
include Makefile
CFLAGS += -fdata-sections -ffunction-sections -fno-unwind-tables -fno-asynchronous-unwind-tables -fno-stack-protector -fno-ident -fmerge-all-constants -DHWCAP2_CRC32=0 -DHWCAP2_SHA1=0 -DHWCAP2_SHA2=0 -DHWCAP2_AES=0
CXXFLAGS += -fdata-sections -ffunction-sections -fno-unwind-tables -fno-asynchronous-unwind-tables -fno-stack-protector -fno-ident -fmerge-all-constants -DHWCAP2_CRC32=0 -DHWCAP2_SHA1=0 -DHWCAP2_SHA2=0 -DHWCAP2_AES=0
LDFLAGS += -static-libgcc -static-libstdc++ -Wl,--gc-sections -Wl,-z,noexecstack
EOF

    local make_vars=(
        "platform=unix"
        "PLATFORM_DEFINES=-marm -mcpu=cortex-a9 -mfpu=neon -mfloat-abi=hard"
        "HAVE_NEON=1"
        "USE_CYCLONE=${use_cyclone}"
        "EXTERNAL_ZLIB=1"
        "INCLUDE_7Z_SUPPORT=1"
        "INCLUDE_CHD_SUPPORT=1"
        "FASTMATH=1"
        "USE_SPEEDHACKS=1"
        "USE_EXPERIMENTAL_FLAGS=0"
        "REGEN_HEADERS=0"
    )

    if [ ! -f "$BUILD/src/dep/generated/.rg35xx_regen_done" ]; then
        echo "--- Step 1: make generate-files (-j1) ---"
        make -f Makefile.rg35xx "${make_vars[@]}" -j1 generate-files
        touch "$BUILD/src/dep/generated/.rg35xx_regen_done"
    fi

    echo "--- Step 2: make (-j$(nproc)) ---"
    make -f Makefile.rg35xx "${make_vars[@]}" -j"$(nproc)"
}

check_binary() {
    local so="$1"
    echo "=== ELF Verification: $so ==="
    ls -lh "$so"
    "$READELF" -h "$so" | grep -E 'Machine:|Class:'
    "$READELF" -A "$so" | grep -E 'Tag_CPU_arch|Tag_FP_arch|Tag_NEON|Tag_DIV_use' || true
    echo "--- NEEDED / TEXTREL ---"
    "$READELF" -d "$so" | grep -E 'NEEDED|TEXTREL' || true

    if "$READELF" -d "$so" | grep -q 'libstdc++'; then
        echo "ERROR: dynamic libstdc++ dependency detected!"
        return 1
    fi
    if "$READELF" -d "$so" | grep -q 'TEXTREL'; then
        echo "WARN: TEXTREL detected!"
        return 2
    fi
    if "$READELF" -A "$so" | grep -qE 'Tag_DIV_use:.*Allowed'; then
        echo "ERROR: armv7ve / hardware divide instructions detected (unsafe on Cortex-A9)!"
        return 1
    fi
    for sym in retro_init retro_run retro_load_game; do
        if ! "$NM" -D "$so" | grep -q " T ${sym}$"; then
            echo "ERROR: missing exported symbol ${sym}"
            return 1
        fi
    done
    return 0
}

REQ_CYC="${USE_CYCLONE:-1}"
set +e
run_build "$REQ_CYC"
BUILD_RC=$?
set -e

SO="$LIBRETRO_DIR/fbneo_libretro.so"
if [ "$BUILD_RC" != "0" ] || [ ! -f "$SO" ]; then
    if [ "$REQ_CYC" = "1" ]; then
        echo "=== Fallback: USE_CYCLONE=1 failed to build. Rebuilding with USE_CYCLONE=0 (Musashi C) ==="
        make -f Makefile.rg35xx clean-objs >/dev/null 2>&1 || true
        run_build 0
    else
        echo "ERROR: build failed (rc=$BUILD_RC)"
        exit 1
    fi
fi

set +e
check_binary "$SO"
RC=$?
set -e
if [ "$RC" = "2" ] && [ "$REQ_CYC" = "1" ]; then
    echo "=== Fallback: TEXTREL detected with USE_CYCLONE=1. Rebuilding with USE_CYCLONE=0 ==="
    make -f Makefile.rg35xx clean-objs >/dev/null 2>&1 || true
    run_build 0
    check_binary "$SO"
elif [ "$RC" != "0" ]; then
    exit "$RC"
fi

"$STRIP" --strip-unneeded "$SO"
cp -f "$SO" "$OUT_SO"
ls -lh "$OUT_SO"
echo "=== DONE: $OUT_SO ==="
'@ -replace "`r`n", "`n"

$scriptPath = Join-Path $Root "build\fbneo_xtreme_docker_build.sh"
[System.IO.File]::WriteAllText($scriptPath, $dockerScript + "`n", (New-Object System.Text.UTF8Encoding $false))
docker run --rm -e "SRC_NAME=$SrcName" -e "OUT_NAME=$OutName" -e "USE_CYCLONE=$UseCyclone" -v "${Root}:/root/workspace" rg35xx-toolchain:latest bash /root/workspace/build/fbneo_xtreme_docker_build.sh
if ($LASTEXITCODE -ne 0) { throw "FBNeo build ($OutName) failed" }
