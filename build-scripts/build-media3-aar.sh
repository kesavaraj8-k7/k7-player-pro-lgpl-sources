#!/usr/bin/env bash
set -euo pipefail

NATIVE_BUILD_ROOT=/mnt/0CD8B175D8B15DA0/k7player-stage2-native
export TMPDIR="$NATIVE_BUILD_ROOT/tmp"
export PATH="$NATIVE_BUILD_ROOT/host-tools/bin:$PATH"

NDK_PATH=/home/k7/Android/Sdk/ndk/29.0.14206865
NDK_BIN="${NDK_PATH}/toolchains/llvm/prebuilt/linux-x86_64/bin"
TOOLCHAIN_FILE="${NDK_PATH}/build/cmake/android.toolchain.cmake"

SOURCES="${NATIVE_BUILD_ROOT}/sources"
MEDIA3_MOD="${SOURCES}/androidx-media/libraries/decoder_ffmpeg"
FFMPEG_SRC="${SOURCES}/ffmpeg-media3"
BUILD_ROOT="${NATIVE_BUILD_ROOT}/builds/media3-ffmpeg"
KIT_DIR="${NATIVE_BUILD_ROOT}/lgpl-relinking-kit/media3-ffmpeg"

# Prepare clean CMake source staging directory matching Media3 CMakeLists.txt layout
JNI_STAGE="${BUILD_ROOT}/jni-src"
rm -rf "$JNI_STAGE"
mkdir -p "$JNI_STAGE/ffmpeg/android-libs"
cp "$MEDIA3_MOD/src/main/jni/CMakeLists.txt" "$JNI_STAGE/CMakeLists.txt"
cp "$MEDIA3_MOD/src/main/jni/ffmpeg_jni.cc" "$JNI_STAGE/ffmpeg_jni.cc"

for abi in armeabi-v7a arm64-v8a x86 x86_64; do
  ln -s "${KIT_DIR}/ffmpeg-libs/${abi}" "$JNI_STAGE/ffmpeg/android-libs/${abi}"
done

# 1. Build libffmpegJNI.so for all 4 ABIs
AAR_STAGE="${BUILD_ROOT}/aar-stage"
rm -rf "$AAR_STAGE"
mkdir -p "$AAR_STAGE/jni"

for abi in armeabi-v7a arm64-v8a x86 x86_64; do
  echo "=== Building libffmpegJNI.so for $abi ==="
  cmake_bdir="${BUILD_ROOT}/cmake-${abi}"
  rm -rf "$cmake_bdir"
  cmake -S "$JNI_STAGE" -B "$cmake_bdir" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$TOOLCHAIN_FILE" \
    -DANDROID_ABI="$abi" \
    -DANDROID_PLATFORM=android-24 \
    -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_CXX_FLAGS="-I${KIT_DIR}/ffmpeg-libs/${abi}/include" \
    -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384" \
    > "${KIT_DIR}/logs/cmake-${abi}.log" 2>&1

  cmake --build "$cmake_bdir" -j 2 >> "${KIT_DIR}/logs/cmake-${abi}.log" 2>&1

  mkdir -p "${AAR_STAGE}/jni/${abi}" "${KIT_DIR}/jni-build/${abi}"
  cp "${cmake_bdir}/libffmpegJNI.so" "${KIT_DIR}/jni-build/${abi}/libffmpegJNI.unstripped.so"
  find "$cmake_bdir" -name "ffmpeg_jni.cc.o" -exec cp {} "${KIT_DIR}/jni-build/${abi}/ffmpeg_jni.cc.o" \;

  # Strip debug symbols cleanly for shipping while retaining unstripped in relinking kit
  cp "${cmake_bdir}/libffmpegJNI.so" "${AAR_STAGE}/jni/${abi}/libffmpegJNI.so"
  "${NDK_BIN}/llvm-strip" --strip-unneeded "${AAR_STAGE}/jni/${abi}/libffmpegJNI.so"
  cp "${AAR_STAGE}/jni/${abi}/libffmpegJNI.so" "${KIT_DIR}/jni-build/${abi}/libffmpegJNI.so"
done

# 2. Compile Media3 decoder_ffmpeg Java sources (1.7.1) into classes.jar
JAVA_STAGE="${BUILD_ROOT}/java-compile"
rm -rf "$JAVA_STAGE"
mkdir -p "$JAVA_STAGE/classes" "$JAVA_STAGE/deps"

MEDIA3_COMMON_AAR="/home/k7/.gradle/caches/modules-2/files-2.1/androidx.media3/media3-common/1.7.1/3f201031aaf3c4ce553f9f126f911c6d5e91cb43/media3-common-1.7.1.aar"
MEDIA3_DECODER_AAR="/home/k7/.gradle/caches/modules-2/files-2.1/androidx.media3/media3-decoder/1.7.1/a3ada16a945c9810d75f9f126f9595f4c152b1ff2/media3-decoder-1.7.1.aar"
# Wait: resolve exact paths dynamically in case hash differs
MEDIA3_DECODER_AAR=$(find /home/k7/.gradle/caches/modules-2/files-2.1/androidx.media3/media3-decoder/1.7.1 -name "media3-decoder-1.7.1.aar" | head -n 1)
MEDIA3_EXO_AAR=$(find /home/k7/.gradle/caches/modules-2/files-2.1/androidx.media3/media3-exoplayer/1.7.1 -name "media3-exoplayer-1.7.1.aar" | head -n 1)
ANNOTATION_JAR=$(find /home/k7/.gradle/caches/modules-2/files-2.1/androidx.annotation/annotation-jvm -name "annotation-jvm-*.jar" ! -name "*-sources.jar" ! -name "*-javadoc.jar" | sort | tail -n 1)
CHECKER_JAR=$(find /home/k7/.gradle/caches/modules-2/files-2.1/org.checkerframework/checker-qual -name "checker-qual-*.jar" ! -name "*-sources.jar" ! -name "*-javadoc.jar" | sort | tail -n 1)
ANDROID_JAR="/home/k7/Android/Sdk/platforms/android-36/android.jar"

unzip -p "$MEDIA3_COMMON_AAR" classes.jar > "$JAVA_STAGE/deps/media3-common.jar"
unzip -p "$MEDIA3_DECODER_AAR" classes.jar > "$JAVA_STAGE/deps/media3-decoder.jar"
unzip -p "$MEDIA3_EXO_AAR" classes.jar > "$JAVA_STAGE/deps/media3-exoplayer.jar"

CP="$ANDROID_JAR:$JAVA_STAGE/deps/media3-common.jar:$JAVA_STAGE/deps/media3-decoder.jar:$JAVA_STAGE/deps/media3-exoplayer.jar:$ANNOTATION_JAR:$CHECKER_JAR"

find "$MEDIA3_MOD/src/main/java" -name "*.java" > "$JAVA_STAGE/sources.txt"
javac --release 8 -Xlint:-options -cp "$CP" -d "$JAVA_STAGE/classes" @"$JAVA_STAGE/sources.txt"
jar cf "$AAR_STAGE/classes.jar" -C "$JAVA_STAGE/classes" .

# 3. Assemble AAR metadata, manifest, proguard rules, and notices
cp "$MEDIA3_MOD/src/main/AndroidManifest.xml" "$AAR_STAGE/AndroidManifest.xml"
cp "$MEDIA3_MOD/proguard-rules.txt" "$AAR_STAGE/proguard.txt"
mkdir -p "$AAR_STAGE/META-INF"
cp "$SOURCES/androidx-media/LICENSE" "$AAR_STAGE/META-INF/LICENSE-androidx-media.txt"
cp "$FFMPEG_SRC/COPYING.LGPLv2.1" "$AAR_STAGE/META-INF/COPYING.LGPLv2.1"

OUT_AAR="${KIT_DIR}/media3-decoder-ffmpeg-1.7.1-lgpl.aar"
rm -f "$OUT_AAR"
(cd "$AAR_STAGE" && zip -q -r "$OUT_AAR" .)
sha256sum "$OUT_AAR" "${AAR_STAGE}/jni/"*/libffmpegJNI.so > "${KIT_DIR}/SHA256SUMS.txt"
cat "${KIT_DIR}/SHA256SUMS.txt"
