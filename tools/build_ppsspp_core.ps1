param(
    [string]$Tag = "v2.0"
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$SrcDir = Join-Path $Root "build\ppsspp-src"
$OutDir = Join-Path $Root "build\cores"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if (-not (Test-Path (Join-Path $SrcDir ".git"))) {
    Write-Host "Cloning hrydgard/ppsspp ($Tag) into $SrcDir..."
    git clone --depth 1 --branch $Tag --recurse-submodules --shallow-submodules https://github.com/hrydgard/ppsspp.git $SrcDir
    if ($LASTEXITCODE -ne 0) { throw "git clone ppsspp failed" }
} else {
    Write-Host "Using existing $SrcDir"
}

Write-Host "=== Building ppsspp_libretro.so ($Tag) in Docker ==="
$dockerScript = @'
set -e
if git -c safe.directory=/root/workspace/build/ppsspp-src -C /root/workspace/build/ppsspp-src apply --ignore-whitespace --reverse --check /root/workspace/patches/ppsspp-v2-2-powervr-oom.patch 2>/dev/null; then
  echo "Patches already applied (v2.2)"
else
  git -c safe.directory=/root/workspace/build/ppsspp-src -C /root/workspace/build/ppsspp-src checkout -- .
  for PATCH_NAME in ppsspp-v2-lowram.patch ppsspp-v2-1-stutter.patch ppsspp-v2-2-powervr-oom.patch; do
    PATCH="/root/workspace/patches/$PATCH_NAME"
    [ -f "$PATCH" ] || continue
    git -c safe.directory=/root/workspace/build/ppsspp-src -C /root/workspace/build/ppsspp-src apply --ignore-whitespace "$PATCH"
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

ARCH_FLAGS="-marm -mcpu=cortex-a9 -mfpu=neon-fp16 -mfloat-abi=hard -O3 -DNDEBUG -DHWCAP2_CRC32=0 -DHWCAP2_SHA1=0 -DHWCAP2_SHA2=0 -DHWCAP2_AES=0 -DGL_MAX_CLIP_DISTANCES_EXT=0x0D32 -DGL_MAX_CULL_DISTANCES_EXT=0x82F9"
cmake -S /root/workspace/build/ppsspp-src -B "$BUILD/out" \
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
cp -f "$SO" /root/workspace/build/cores/ppsspp_libretro.so
ls -lh /root/workspace/build/cores/ppsspp_libretro.so
readelf -h /root/workspace/build/cores/ppsspp_libretro.so | grep -E 'Machine:|Class:'
readelf -d /root/workspace/build/cores/ppsspp_libretro.so | grep NEEDED
if readelf -d /root/workspace/build/cores/ppsspp_libretro.so | grep -qE 'libX11|libXext|libSM|libICE'; then
  echo "ERROR: X11 library unexpectedly linked into ppsspp_libretro.so!"
  exit 1
fi
'@ -replace "`r`n", "`n"

$scriptPath = Join-Path $Root "build\ppsspp_docker_build.sh"
[System.IO.File]::WriteAllText($scriptPath, $dockerScript + "`n", (New-Object System.Text.UTF8Encoding $false))
docker run --rm -v "${Root}:/root/workspace" rg35xx-toolchain:latest bash /root/workspace/build/ppsspp_docker_build.sh
if ($LASTEXITCODE -ne 0) { throw "PPSSPP v2.0 build failed" }
