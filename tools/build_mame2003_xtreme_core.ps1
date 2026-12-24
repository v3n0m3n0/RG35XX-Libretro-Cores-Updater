param(
    [string]$RepoUrl = "https://github.com/KMFDManic/mame2003-xtreme.git",
    [string]$SrcName = "mame2003-xtreme-src",
    [string]$OutName = "km_mame2003_xtreme_amped_libretro.so",
    [int]$UseDrZ80 = 0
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

Write-Host "=== Building $OutName in Docker (RG35XX Cortex-A9 NEON) ==="
$dockerScript = @'
set -e
SRC_DIR="/root/workspace/build/${SRC_NAME:-mame2003-xtreme-src}"
OUT_SO="/root/workspace/build/cores/${OUT_NAME:-km_mame2003_xtreme_amped_libretro.so}"
TOOLCHAIN="/opt/rg35xx/bin/arm-buildroot-linux-gnueabihf-"
CC="${TOOLCHAIN}gcc"
AR="${TOOLCHAIN}ar"
STRIP="${TOOLCHAIN}strip"
READELF="${TOOLCHAIN}readelf"
NM="${TOOLCHAIN}nm"

BUILD=/tmp/mame2003_xtreme_build
rm -rf "$BUILD"
mkdir -p "$BUILD"
echo "Copying sources to $BUILD for fast native-FS compilation..."
cp -a "$SRC_DIR/." "$BUILD/"
cd "$BUILD"

# Normalize CRLF -> LF on patched files before git apply
for f in src/libretro/video.c src/libretro/libretro.c; do
    [ -f "$f" ] && sed -i 's/\r$//' "$f"
done

for PATCH in /root/workspace/patches/mame2003-xtreme-*.patch; do
    [ -f "$PATCH" ] || continue
    echo "Applying patch: $(basename "$PATCH")"
    git -c safe.directory="$BUILD" -C "$BUILD" apply --ignore-whitespace "$PATCH"
done

GIT_VER=" $(git -c safe.directory="$BUILD" rev-parse --short HEAD 2>/dev/null || echo unknown)"

# Check DrZ80 section placement in build copy before compiling
run_build() {
    local dr_z80="$1"
    echo "=== Compiling with USE_CYCLONE=1 USE_DRZ80=${dr_z80} ==="
    make clean >/dev/null 2>&1 || true

    # Inject clean rg35xx flags after Makefile defaults via a tiny wrapper
    # so CFLAGS += $(INCFLAGS) and %.o: %.s both receive our exact Cortex-A9 flags.
    cat > Makefile.rg35xx <<EOF
CC := ${CC}
AR := ${AR}
platform := armv7
CPU_ARCH := arm
ARM := 1
USE_CYCLONE := 1
USE_DRZ80 := ${dr_z80}
DEBUG := 0
GIT_VERSION := "${GIT_VER}"
include Makefile
CFLAGS += -marm -march=armv7-a -mcpu=cortex-a9 -mfpu=neon -mfloat-abi=hard -fno-strict-aliasing -fomit-frame-pointer -ffast-math -fsigned-char -fdata-sections -ffunction-sections
LDFLAGS += -Wl,--gc-sections -Wl,-z,noexecstack
EOF

    make -f Makefile.rg35xx -j"$(nproc)" HIDE=
}

check_binary() {
    local so="$1"
    local check_drz80="$2"
    echo "=== ELF Verification: $so ==="
    ls -lh "$so"
    "$READELF" -h "$so" | grep -E 'Machine:|Class:'
    "$READELF" -A "$so" | grep -E 'Tag_CPU_arch|Tag_FP_arch|Tag_NEON|Tag_DIV_use' || true
    echo "--- NEEDED ---"
    "$READELF" -d "$so" | grep -E 'NEEDED|TEXTREL' || true

    if "$READELF" -d "$so" | grep -q 'libstdc++'; then
        echo "ERROR: unexpected libstdc++ dependency!"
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

    if [ "$check_drz80" = "1" ]; then
        echo "--- GNU_STACK & LOAD segments ---"
        "$READELF" -l "$so" | grep -E 'Type|LOAD|GNU_STACK'
        DR_SEC_INFO=$("$READELF" -sW "$so" | awk '$8 == "DrZ80Run" {print $7}')
        if [ -n "$DR_SEC_INFO" ] && [ "$DR_SEC_INFO" != "UND" ]; then
            DR_SEC_FLAGS=$("$READELF" -SW "$so" | awk -v idx="[${DR_SEC_INFO}]" '$1==idx || $1=="[" && $2==idx"]" {print $0}')
            echo "DrZ80Run section index=${DR_SEC_INFO}: ${DR_SEC_FLAGS}"
            DR_SEC_NAME=$("$READELF" -SW "$so" | awk -v n="$DR_SEC_INFO" 'index($0, "[ "n"]") || index($0, "["n"]") {for(i=1;i<=NF;i++) if($i ~ /^\./){print $i; exit}}')
            if [ "$DR_SEC_NAME" = ".data" ]; then
                echo "WARN: DrZ80Run is placed in .data (non-executable RW segment)!"
                return 2
            fi
        fi
    fi
    return 0
}

REQUESTED_DRZ80="${USE_DRZ80:-1}"
run_build "$REQUESTED_DRZ80"
SO="$BUILD/km_mame2003_xtreme_amped_libretro.so"
[ -f "$SO" ] || { echo "ERROR: $SO not produced"; exit 1; }

# Gate check (before stripping symbols so DrZ80Run section info is visible)
set +e
check_binary "$SO" "$REQUESTED_DRZ80"
RC=$?
set -e

if [ "$RC" = "2" ] && [ "$REQUESTED_DRZ80" = "1" ]; then
    echo "=== Fallback: DrZ80 failed ELF gate (TEXTREL or .data RW). Rebuilding with USE_CYCLONE=1 USE_DRZ80=0 ==="
    run_build 0
    [ -f "$SO" ] || { echo "ERROR: fallback $SO not produced"; exit 1; }
    check_binary "$SO" 0
elif [ "$RC" != "0" ]; then
    exit "$RC"
fi

"$STRIP" --strip-unneeded "$SO"
cp -f "$SO" "$OUT_SO"
ls -lh "$OUT_SO"
echo "=== DONE: $OUT_SO ==="
'@ -replace "`r`n", "`n"

$scriptPath = Join-Path $Root "build\mame2003_xtreme_docker_build.sh"
[System.IO.File]::WriteAllText($scriptPath, $dockerScript + "`n", (New-Object System.Text.UTF8Encoding $false))
docker run --rm -e "SRC_NAME=$SrcName" -e "OUT_NAME=$OutName" -e "USE_DRZ80=$UseDrZ80" -v "${Root}:/root/workspace" rg35xx-toolchain:latest bash /root/workspace/build/mame2003_xtreme_docker_build.sh
if ($LASTEXITCODE -ne 0) { throw "mame2003-xtreme build ($OutName) failed" }
