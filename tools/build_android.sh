#!/bin/sh
# Builds libmajorbac.so for Android phones (arm64, 32-bit arm) and the emulator (x86_64),
# into the Flutter app's jniLibs. Needs rustup with the Android targets and the NDK.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
NDK=${ANDROID_NDK_HOME:-$(ls -d "$HOME"/Android/Sdk/ndk/* "$HOME"/Android/ndk/* 2>/dev/null | sort -V | tail -1)}
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
API=24
CARGO="$HOME/.cargo/bin/cargo"
export RUSTUP_TOOLCHAIN=1.100.1
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$BIN/aarch64-linux-android$API-clang"
export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$BIN/armv7a-linux-androideabi$API-clang"
export CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER="$BIN/x86_64-linux-android$API-clang"
cd "$ROOT/core"
for pair in aarch64-linux-android:arm64-v8a armv7-linux-androideabi:armeabi-v7a x86_64-linux-android:x86_64; do
  target=${pair%%:*}
  abi=${pair##*:}
  "$CARGO" build --release -p majorbac --target "$target"
  mkdir -p "$ROOT/app/android/app/src/main/jniLibs/$abi"
  cp "target/$target/release/libmajorbac.so" "$ROOT/app/android/app/src/main/jniLibs/$abi/"
done
ls -la "$ROOT"/app/android/app/src/main/jniLibs/*/libmajorbac.so
