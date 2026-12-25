#!/usr/bin/env bash
# Godot 4.3 Linux editor and optional arm64-v8a export, Rust 1.90.
set -eu
cd "$(dirname "$0")"
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$PWD/target}"
mkdir -p "$CARGO_TARGET_DIR" bin/linux
touch "$CARGO_TARGET_DIR/.gdignore"
cargo build --release --locked
cp "$CARGO_TARGET_DIR/release/librodri_crowd.so" bin/linux/
if [ "${1:-}" = android ]; then
    : "${ANDROID_NDK_HOME:?Android NDK root required}"
    rustup target add aarch64-linux-android
    export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android21-clang"
    export CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS="-C link-arg=-Wl,-z,max-page-size=16384"
    cargo build --locked --release --target aarch64-linux-android
    mkdir -p bin/android
    cp "$CARGO_TARGET_DIR/aarch64-linux-android/release/librodri_crowd.so" bin/android/
fi
cp crowd.gdextension.in crowd.gdextension
