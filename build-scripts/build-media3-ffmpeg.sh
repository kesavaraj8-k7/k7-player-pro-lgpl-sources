#!/usr/bin/env bash
set -euo pipefail

NATIVE_BUILD_ROOT=/mnt/0CD8B175D8B15DA0/k7player-stage2-native
export TMPDIR="$NATIVE_BUILD_ROOT/tmp"
export PATH="$NATIVE_BUILD_ROOT/host-tools/bin:$PATH"

NDK_PATH=/home/k7/Android/Sdk/ndk/29.0.14206865
HOST_PLATFORM=linux-x86_64
ANDROID_API=24
JOBS=2

TOOLCHAIN_PREFIX="${NDK_PATH}/toolchains/llvm/prebuilt/${HOST_PLATFORM}/bin"
FFMPEG_SRC="${NATIVE_BUILD_ROOT}/sources/ffmpeg-media3"
MEDIA3_JNI_SRC="${NATIVE_BUILD_ROOT}/sources/androidx-media/libraries/decoder_ffmpeg/src/main/jni"
BUILD_ROOT="${NATIVE_BUILD_ROOT}/builds/media3-ffmpeg"
KIT_DIR="${NATIVE_BUILD_ROOT}/lgpl-relinking-kit/media3-ffmpeg"
mkdir -p "$BUILD_ROOT" "$KIT_DIR"/{ffmpeg-libs,jni-build,logs,manifests}

ENABLED_DECODERS=(
  vorbis
  opus
  flac
  alac
  mp3
  pcm_mulaw
  pcm_alaw
  aac
  ac3
  eac3
  dca
  mlp
  truehd
)

COMMON_OPTIONS=(
  --target-os=android
  --enable-cross-compile
  --enable-pic
  --enable-static
  --disable-shared
  --disable-gpl
  --disable-nonfree
  --disable-doc
  --disable-programs
  --disable-everything
  --disable-encoders
  --disable-muxers
  --disable-avdevice
  --disable-avformat
  --disable-swscale
  --disable-postproc
  --disable-avfilter
  --disable-symver
  --enable-swresample
  --extra-ldexeflags=-pie
  --disable-v4l2-m2m
  --disable-vulkan
)

for decoder in "${ENABLED_DECODERS[@]}"; do
  COMMON_OPTIONS+=("--enable-decoder=${decoder}")
done

build_abi() {
  local abi="$1" arch="$2" cpu="$3" target_triple="$4" extra_cflags="$5" extra_ldflags="$6" extra_asm="$7"
  local bdir="${BUILD_ROOT}/ffmpeg-${abi}"
  local out_libdir="${KIT_DIR}/ffmpeg-libs/${abi}"
  local log_file="${KIT_DIR}/logs/ffmpeg-${abi}.log"

  echo "=== Building FFmpeg n6.0.1 for ${abi} (API ${ANDROID_API}, NDK 29) ==="
  rm -rf "$bdir" "$out_libdir"
  mkdir -p "$bdir" "$out_libdir"

  local cc="${TOOLCHAIN_PREFIX}/${target_triple}${ANDROID_API}-clang"
  local cxx="${TOOLCHAIN_PREFIX}/${target_triple}${ANDROID_API}-clang++"
  if [[ ! -x "$cc" ]]; then
    echo "ERROR: missing compiler $cc"
    exit 1
  fi

  local cfg_args=(
    --prefix="${out_libdir}/install"
    --libdir="${out_libdir}"
    --incdir="${out_libdir}/include"
    --arch="${arch}"
    --cpu="${cpu}"
    --cc="${cc}"
    --cxx="${cxx}"
    --nm="${TOOLCHAIN_PREFIX}/llvm-nm"
    --ar="${TOOLCHAIN_PREFIX}/llvm-ar"
    --ranlib="${TOOLCHAIN_PREFIX}/llvm-ranlib"
    --strip="${TOOLCHAIN_PREFIX}/llvm-strip"
    "${COMMON_OPTIONS[@]}"
  )
  if [[ -n "$extra_cflags" ]]; then
    cfg_args+=(--extra-cflags="$extra_cflags")
  fi
  if [[ -n "$extra_ldflags" ]]; then
    cfg_args+=(--extra-ldflags="$extra_ldflags")
  fi
  if [[ -n "$extra_asm" ]]; then
    cfg_args+=($extra_asm)
  fi

  (
    cd "$bdir"
    "$FFMPEG_SRC/configure" "${cfg_args[@]}" >"$log_file" 2>&1
    make -j"${JOBS}" >>"$log_file" 2>&1
    make install-libs install-headers >>"$log_file" 2>&1
  )

  # Fail-closed GPL/nonfree header check
  local gpl_val nonfree_val
  gpl_val=$(awk '$1 == "#define" && $2 == "CONFIG_GPL" {print $3}' "${bdir}/config.h")
  nonfree_val=$(awk '$1 == "#define" && $2 == "CONFIG_NONFREE" {print $3}' "${bdir}/config.h")
  echo "  [${abi}] CONFIG_GPL=${gpl_val} CONFIG_NONFREE=${nonfree_val}"
  if [[ "$gpl_val" != "0" || "$nonfree_val" != "0" ]]; then
    echo "ERROR: GPL or nonfree enabled for ${abi}!"
    exit 1
  fi

  cp "${bdir}/config.h" "${out_libdir}/config.h"
  cp "${bdir}/ffbuild/config.mak" "${out_libdir}/config.mak"
  cp "${bdir}/ffbuild/config.log" "${out_libdir}/config.log"
  find "$bdir" -name '*.o' | sort > "${KIT_DIR}/manifests/objects-${abi}.txt"
  find "$bdir" -name '*.d' -exec cat {} + > "${KIT_DIR}/manifests/deps-${abi}.txt"
}

build_abi "armeabi-v7a" "arm" "armv7-a" "armv7a-linux-androideabi" "-march=armv7-a -mfloat-abi=softfp" "-Wl,--fix-cortex-a8" ""
build_abi "arm64-v8a" "aarch64" "armv8-a" "aarch64-linux-android" "" "" ""
build_abi "x86" "x86" "i686" "i686-linux-android" "" "" "--disable-asm"
build_abi "x86_64" "x86_64" "x86-64" "x86_64-linux-android" "" "" "--disable-asm"

echo "=== All 4 ABIs FFmpeg static libraries built successfully ==="
