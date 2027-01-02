## Latest Corresponding Source & Relinking Materials

**K7 Player Pro v3.2.1 (Build 14) — Revision 2**

Download the corresponding source archives, patches,
relinking materials and checksum manifests from the
following release:

### [Download v3.2.1-build14-r2](https://github.com/kesavaraj8-k7/k7-player-pro-lgpl-sources/releases/tag/v3.2.1-build14-r2)

### Included Components

| Component | Version |
|---|---|
| AndroidX Media3 | 1.7.1 |
| Media3 FFmpeg | n6.0.1 |
| LibVLC Android | 3.7.8 |
| VLC Core | 3.0.25 |
| LibVLC FFmpeg | 8.1.2 |
| Cast FFmpegKit | 6.1.4 |
| CPU Features | 0.10.1 |

### Revision 2 Changes

- Updated LibVLC build and corresponding source materials.
- Removed HQDN3D, Yadif and legacy GPL MMX i420_rgb_mmx
  components from the LibVLC build.
- Updated relinking instructions and build recipes.
- Included the LibVLC remediation patch.
- Updated source archive and relinking kit packaging.
- Provided SHA-256 and SHA-512 checksum manifests.

### Available Release Assets

- androidx-media-src.tar.gz
- arthenica-cpu-features-v0.10.1-src.tar.gz
- arthenica-ffmpeg-n6.1.4-src.tar.gz
- ffmpeg-kit-16KB-src.tar.gz
- ffmpeg-media3-src.tar.gz
- lgpl-relinking-kit.zip
- libvlcjni-src.tar.gz
- SHA256SUMS.txt
- SHA512SUMS.txt
- github-asset-checksums.json

### Integrity Verification

Download the seven archives and checksum manifests into
the same directory.

Run the following commands on Linux:

    sha256sum --check SHA256SUMS.txt
    sha512sum --check SHA512SUMS.txt

### Relinking Instructions

Extract lgpl-relinking-kit.zip and follow the included
README.md for build, relinking, replacement, alignment
and signing instructions.

### Historical Release

The original Build 14 materials remain available for
recipients of the earlier distribution.

[Original v3.2.1-build14 release](https://github.com/kesavaraj8-k7/k7-player-pro-lgpl-sources/releases/tag/v3.2.1-build14)
