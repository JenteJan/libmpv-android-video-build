# libmpv 0.42 for media_kit on Android

The recipe of the `libmpv-android-0.42.0-chudder.3` release on
[JenteJan/media-kit](https://github.com/JenteJan/media-kit/releases): libmpv.so for
arm64-v8a, armeabi-v7a, x86_64 and x86, packed in media-kit's own v1.1.11 jars (their
`libmediakitandroidhelper.so` is kept as it is).

It uses the build scripts of [mpv-android](https://github.com/mpv-android/mpv-android)
instead of the ones in this repository.

- `mpv-android.patch`, on mpv-android `1d3d90ab7c4f`: NDK r27d, FFmpeg static inside
  libmpv.so with media-kit's "full" set (LGPL) plus the spdif muxer, mbedTLS with
  threading, libass without fontconfig, no Lua, curl or Vulkan.
- `mpv.patch`, on mpv `v0.42.0`:
  - `--android-surface-colorspace=<auto|bt.2020-pq|bt.2020-hlg>`: vo=gpu and vo=gpu-next
    tag their EGL window surface, so Android shows it as HDR. Use it with
    `--egl-output-format=rgb10_a2` and matching `--target-prim`, `--target-trc` and
    `--target-peak`.
  - `--vo-mediacodec-embed-timed`: frames released on the display's vsync grid.
  - `--demuxer-cache-unselected-audio`: switching audio tracks continues from the cache.
  - A hardware decoder's padded buffer is sized as the picture it holds.
  - All three options are off by default.
- `build.sh` builds the given architectures and packs the jars; its first lines say what
  it needs.

Sources: FFmpeg n9.1, dav1d `c23f09ce29ad`, FreeType 2.15.0, HarfBuzz 15.2.0,
FriBidi 1.0.18, libunibreak 8.0.1, libass `841c52561c39`, libplacebo `518223241a45`,
libxml2 2.15.4, mbedTLS 3.6.8.
