# K7 Player Pro — Open-Source LGPL Corresponding Source & Relinking Kit

This repository hosts the corresponding source archives, build instructions, and relinking materials for the LGPL-licensed native libraries distributed with **K7 Player Pro (`com.k7player.pro`)**.

> **Note:** K7 Player Pro's proprietary application source code is not included here. This archive covers the LGPL v2.1 and LGPL v3.0 libraries bundled with the app.

## Release: v3.2.1 (versionCode 14)

Download all source archives, patches, relinking scripts, and `SHA256SUMS.txt` from the pinned release:
https://github.com/kesavaraj8-k7/k7-player-pro-lgpl-sources/releases/tag/v3.2.1-build14

### Included LGPL Components
1. **Media3 FFmpeg Audio Decoder (`libffmpegJNI.so`)** — LGPL v2.1
   - Built from AndroidX Media3 `1.7.1` + upstream FFmpeg with `--disable-gpl --disable-nonfree` using Android NDK `29.0.14206865` and 16 KB page alignment.
   - Verified relinking flags: `-Wl,--build-id=sha1 -Wl,--gc-sections -Wl,--no-rosegment -static-libstdc++ -latomic` followed by `llvm-strip --strip-unneeded`.
2. **LibVLC (`libvlc.so` / `libvlcjni.so` / `libc++_shared.so`)** — LGPL v2.1
   - Built from `videolan/libvlcjni` (`94c6e096c3a2af584f2057811b92b2bf68726379`) + VLC `3.0.25` + FFmpeg `8.1.2` in LGPL configuration with GPL modules/contribs and bundled H.264/HEVC software decoders excluded.
3. **Cast FFmpegKit (`ffmpeg-kit-main-min-16kb:6.1.4`)** — LGPL v3.0
   - Packaged from Maven Central (`io.github.jamaismagic.ffmpeg:ffmpeg-kit-main-min-16kb:6.1.4`). Archived upstream sources (`JamaisMagic/ffmpeg-kit-16KB@c7ca2042`, `arthenica/FFmpeg@34277e12`, `arthenica/cpu_features@d3b2440f`) are mirrored in the release assets alongside both `LGPL-3.0.txt` and `GPL-3.0.txt` per GNU LGPL v3.0 Section 4(b).

## Relinking & Verification
Extract `lgpl-relinking-kit.zip` from the Release assets and follow its `README.md` to rebuild/relink modified LGPL shared libraries, replace them uncompressed (`ZIP_STORED`), run `zipalign -P 16 -f -v 4`, and re-sign with your own key.

## Licenses
Full license texts are provided in `LICENSES/` and inside the app under **Settings -> General -> Legal**:
- `LICENSES/LGPL-2.1.txt` (GNU Lesser General Public License v2.1)
- `LICENSES/LGPL-3.0.txt` (GNU Lesser General Public License v3.0)
- `LICENSES/GPL-3.0.txt` (GNU General Public License v3.0 — provided as required by LGPL v3.0 Section 4(b))
