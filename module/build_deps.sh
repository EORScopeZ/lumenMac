#!/bin/bash
# Build all static dependency libraries for the Lumen dylib.
# Run from the module/ directory on macOS arm64.
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
DEPS="$ROOT/dependencies"
JOBS=$(sysctl -n hw.logicalcpu)

echo "==> Building dependencies in $DEPS"

# Patch Luau lstate.h to use ExtraSpace* for userdata (idempotent)
LSTATE="$DEPS/luau/VM/src/lstate.h"
if [ -f "$LSTATE" ] && ! grep -q "struct ExtraSpace;" "$LSTATE"; then
    echo "→ Patching Luau lstate.h for ExtraSpace"
    sed -i '' 's|void\* userdata;|ExtraSpace\* userdata;|' "$LSTATE"
    sed -i '' 's|#include "ltm.h"|#include "ltm.h"\nstruct ExtraSpace;|' "$LSTATE"
fi

# ── IXWebSocket ──────────────────────────────────────────────────────────────
echo "→ IXWebSocket"
cd "$DEPS/IXWebSocket"
cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64 \
      -DUSE_TLS=0 -DUSE_OPEN_SSL=0 -DUSE_MBEDTLS=0 \
      -DIX_NO_INTERNAL_TLS=1 -DBUILD_SHARED_LIBS=OFF \
      -DCMAKE_CXX_FLAGS="-stdlib=libc++" \
      -Wno-dev -S . 2>&1
cmake --build build --config Release -j"$JOBS" 2>&1
cp build/libixwebsocket.a libixwebsocket.a 2>/dev/null || true
mkdir -p build && cp libixwebsocket.a build/libixwebsocket.a 2>/dev/null || true
cd "$ROOT"

# ── lz4 ──────────────────────────────────────────────────────────────────────
echo "→ lz4"
cd "$DEPS/lz4/lib"
make clean 2>/dev/null || true
make -j"$JOBS" CC=clang "CFLAGS=-arch arm64 -O2" liblz4.a 2>&1
cd "$ROOT"

# ── OpenSSL ───────────────────────────────────────────────────────────────────
echo "→ OpenSSL"
if [ ! -f "$DEPS/openssl/libssl.a" ]; then
  BREW_SSL="$(brew --prefix openssl 2>/dev/null)"
  if [ -d "$BREW_SSL" ]; then
    echo "   Using Homebrew OpenSSL at $BREW_SSL"
    mkdir -p "$DEPS/openssl"
    cp "$BREW_SSL/lib/libssl.a"   "$DEPS/openssl/libssl.a"
    cp "$BREW_SSL/lib/libcrypto.a" "$DEPS/openssl/libcrypto.a"
    cp -r "$BREW_SSL/include/"*   "$DEPS/openssl/" 2>/dev/null || true
  else
    echo "ERROR: OpenSSL not found. Run: brew install openssl"
    exit 1
  fi
fi

# ── xxhash ───────────────────────────────────────────────────────────────────
echo "→ xxhash"
cd "$DEPS/xxhash"
make clean 2>/dev/null || true
make -j"$JOBS" CC=clang "CFLAGS=-arch arm64 -O2" libxxhash.a 2>&1
cd "$ROOT"

# ── tinyhook ─────────────────────────────────────────────────────────────────
echo "→ tinyhook"
cd "$DEPS/tinyhook"
if [ -f "CMakeLists.txt" ]; then
  cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DBUILD_SHARED_LIBS=OFF -Wno-dev 2>&1
  cmake --build build --config Release -j"$JOBS" 2>&1
  find build -name "*.a" -exec cp {} libtinyhook.a \; 2>/dev/null || true
elif [ -f "Makefile" ]; then
  make clean 2>/dev/null || true
  make -j"$JOBS" CC=clang CXX=clang++ "CFLAGS=-arch arm64 -O2" 2>&1
fi
cd "$ROOT"

# ── zstd ─────────────────────────────────────────────────────────────────────
echo "→ zstd"
cd "$DEPS/zstd/lib"
make clean 2>/dev/null || true
make -j"$JOBS" CC=clang "CFLAGS=-arch arm64 -O2" libzstd.a 2>&1
cd "$ROOT"

# ── imgui ─────────────────────────────────────────────────────────────────────
echo "→ imgui"
cd "$DEPS/imgui"
if [ ! -f "libimgui.a" ]; then
  SOURCES="imgui.cpp imgui_draw.cpp imgui_tables.cpp imgui_widgets.cpp backends/imgui_impl_osx.mm backends/imgui_impl_metal.mm"
  OBJECTS=""
  for src in $SOURCES; do
    obj="${src//\//_}.o"
    if [[ "$src" == *.mm ]]; then
      clang++ -std=c++17 -arch arm64 -O2 -I. -c "$src" -o "$obj" \
        -fobjc-arc 2>&1
    else
      clang++ -std=c++17 -arch arm64 -O2 -I. -c "$src" -o "$obj" 2>&1
    fi
    OBJECTS="$OBJECTS $obj"
  done
  ar rcs libimgui.a $OBJECTS
fi
cd "$ROOT"

echo "==> All dependencies built successfully."
