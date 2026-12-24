param(
    [string]$Tag = "v2.0",
    [string]$RepoUrl = "https://github.com/hrydgard/ppsspp.git",
    [string]$SrcName = "ppsspp-src",
    [string]$OutName = "ppsspp_libretro.so"
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$SrcDir = Join-Path $Root "build\$SrcName"
$OutDir = Join-Path $Root "build\cores"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if (-not (Test-Path (Join-Path $SrcDir ".git"))) {
    Write-Host "Cloning $RepoUrl ($Tag) into $SrcDir..."
    if ([string]::IsNullOrEmpty($Tag) -or $Tag -eq "HEAD") {
        git clone --depth 1 --recurse-submodules --shallow-submodules $RepoUrl $SrcDir
    } else {
        git clone --depth 1 --branch $Tag --recurse-submodules --shallow-submodules $RepoUrl $SrcDir
    }
    if ($LASTEXITCODE -ne 0) { throw "git clone $RepoUrl failed" }
} else {
    Write-Host "Using existing $SrcDir"
    git -C $SrcDir submodule update --init --recursive --depth 1
    if ($LASTEXITCODE -ne 0) { throw "git submodule update failed" }
}

Write-Host "=== Building $OutName ($Tag) in Docker ==="
$dockerScript = @'
set -e
SRC_DIR="/root/workspace/build/${SRC_NAME:-ppsspp-src}"
OUT_SO="/root/workspace/build/cores/${OUT_NAME:-ppsspp_libretro.so}"
if git -c safe.directory="$SRC_DIR" -C "$SRC_DIR" apply --ignore-whitespace --reverse --check /root/workspace/patches/ppsspp-v2-3-upstream-perf.patch 2>/dev/null; then
  echo "Patches already applied (v2.3)"
else
  git -c safe.directory="$SRC_DIR" -C "$SRC_DIR" checkout -- .
  for PATCH_NAME in ppsspp-v2-lowram.patch ppsspp-v2-1-stutter.patch ppsspp-v2-2-powervr-oom.patch ppsspp-v2-3-upstream-perf.patch; do
    PATCH="/root/workspace/patches/$PATCH_NAME"
    [ -f "$PATCH" ] || continue
    git -c safe.directory="$SRC_DIR" -C "$SRC_DIR" apply --ignore-whitespace "$PATCH"
    echo "Applied patch: $PATCH_NAME"
  done
fi

BUILD=/tmp/ppsspp_build
rm -rf "$BUILD"
mkdir -p "$BUILD"
cat > "$BUILD/rg35xx-toolchain.cmake" <<'EOF'
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR armv7l)
set(CMAKE_C_COMPILER /opt/rg35xx/bin/arm-buildroot-linux-gnueabihf-gcc)
set(CMAKE_CXX_COMPILER /opt/rg35xx/bin/arm-buildroot-linux-gnueabihf-g++)
set(CMAKE_FIND_ROOT_PATH /opt/rg35xx/arm-buildroot-linux-gnueabihf/sysroot /opt/rg35xx)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
EOF

ARCH_FLAGS="-marm -mcpu=cortex-a9 -mtune=cortex-a9 -mfpu=neon -mfloat-abi=hard -O3 -DNDEBUG -DHWCAP2_CRC32=0 -DHWCAP2_SHA1=0 -DHWCAP2_SHA2=0 -DHWCAP2_AES=0 -DGL_MAX_CLIP_DISTANCES_EXT=0x0D32 -DGL_MAX_CULL_DISTANCES_EXT=0x82F9"
cmake -S "$SRC_DIR" -B "$BUILD/out" \
  -DCMAKE_TOOLCHAIN_FILE="$BUILD/rg35xx-toolchain.cmake" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="$ARCH_FLAGS" \
  -DCMAKE_CXX_FLAGS="$ARCH_FLAGS" \
  -DLIBRETRO=ON \
  -DARMV7=ON \
  -DUSING_GLES2=ON \
  -DUSING_EGL=ON \
  -DUSING_FBDEV=ON \
  -DUSE_FFMPEG=ON \
  -DUSING_X11_VULKAN=OFF \
  -DUSE_WAYLAND_WSI=OFF \
  -DCMAKE_DISABLE_FIND_PACKAGE_X11=ON \
  -DCMAKE_SHARED_LINKER_FLAGS="-Wl,--as-needed" \
  -DUSING_QT_UI=OFF \
  -DUNITTEST=OFF \
  -DHEADLESS=OFF

cmake --build "$BUILD/out" --target ppsspp_libretro -j"$(nproc)"
SO=$(find "$BUILD/out" -name 'ppsspp_libretro.so' | head -n 1)
[ -n "$SO" ] || { echo "ERROR: ppsspp_libretro.so not found"; exit 1; }
/opt/rg35xx/bin/arm-buildroot-linux-gnueabihf-strip --strip-unneeded "$SO"
cp -f "$SO" "$OUT_SO"
ls -lh "$OUT_SO"
readelf -h "$OUT_SO" | grep -E 'Machine:|Class:'
readelf -d "$OUT_SO" | grep NEEDED
if readelf -d "$OUT_SO" | grep -qE 'libX11|libXext|libSM|libICE'; then
  echo "ERROR: X11 library unexpectedly linked into $OUT_SO!"
  exit 1
fi
if readelf -d "$OUT_SO" | grep -q 'TEXTREL'; then
  echo "ERROR: TEXTREL detected in $OUT_SO!"
  exit 1
fi
'@ -replace "`r`n", "`n"

$scriptPath = Join-Path $Root "build\ppsspp_docker_build.sh"
[System.IO.File]::WriteAllText($scriptPath, $dockerScript + "`n", (New-Object System.Text.UTF8Encoding $false))
docker run --rm -e "SRC_NAME=$SrcName" -e "OUT_NAME=$OutName" -v "${Root}:/root/workspace" rg35xx-toolchain:latest bash /root/workspace/build/ppsspp_docker_build.sh
if ($LASTEXITCODE -ne 0) { throw "PPSSPP build ($OutName) failed" }
