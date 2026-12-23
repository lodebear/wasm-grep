#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${WASI_SDK_PATH:?Set WASI_SDK_PATH to wasi-sdk 35}"
SYSROOT="${WASI_SYSROOT:-$ROOT/../wasi-libc/sysroot-wasip2}"
BUILD_DIR="${GREP_BUILD_DIR:-$ROOT/build-wasip2}"

cd "$ROOT"
if [[ ! -f configure ]]; then
  ./bootstrap --no-git --gnulib-srcdir=gnulib --skip-po
fi

export CC="$WASI_SDK_PATH/bin/clang --target=wasm32-wasip2 --sysroot=$SYSROOT"
export AR="$WASI_SDK_PATH/bin/llvm-ar" RANLIB="$WASI_SDK_PATH/bin/llvm-ranlib"
export CFLAGS="${CFLAGS:--O2} -ffile-prefix-map=$ROOT=/src/grep -ffile-prefix-map=$SYSROOT=/sysroot"
export CPPFLAGS="${CPPFLAGS:-} -D_WASI_EMULATED_SIGNAL -D_WASI_EMULATED_PROCESS_CLOCKS -D_WASI_EMULATED_GETPID -D_WASI_EMULATED_MMAN"
export LIBS="-lwasi-emulated-signal -lwasi-emulated-process-clocks -lwasi-emulated-getpid -lwasi-emulated-mman"
export PKG_CONFIG_LIBDIR=/nonexistent PKG_CONFIG_PATH=

mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"
"$ROOT/configure" --host=wasm32-wasip2 --build="$("$ROOT/build-aux/config.guess")" \
  --disable-nls --disable-perl-regexp --disable-gcc-warnings
make -C lib -j"${JOBS:-8}"
make -C src -j"${JOBS:-8}" grep
echo "Built $BUILD_DIR/src/grep"
