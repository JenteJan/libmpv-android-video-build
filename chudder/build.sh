#!/bin/bash
# build.sh <arm64|armv7l|x86_64|x86>...
#
# Builds libmpv.so for media_kit on Android and packs it as media-kit's jar.
#
#   BUILDSCRIPTS  mpv-android's buildscripts with mpv-android.patch applied, the
#                 sdk and deps downloaded (./download.sh)
#   MPV           mpv 0.42.0 with mpv.patch applied
#   STOCK         folder with media-kit's own v1.1.11 full-<abi>.jar files; only
#                 their libmpv.so is replaced
#   OUT           where the jars go
set -euo pipefail
: "${BUILDSCRIPTS:?}" "${MPV:?}" "${STOCK:?}" "${OUT:?}"
[ $# -gt 0 ] || { echo "which architecture?" >&2; exit 1; }
unset CC CXX CPATH LIBRARY_PATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH CFLAGS CXXFLAGS CPPFLAGS PKG_CONFIG_PATH
base_path=$PATH

for arch in "$@"; do
	case $arch in
		arm64) triple=aarch64-linux-android abi=arm64-v8a ;;
		armv7l) triple=arm-linux-androideabi abi=armeabi-v7a ;;
		x86_64) triple=x86_64-linux-android abi=x86_64 ;;
		x86) triple=i686-linux-android abi=x86 ;;
		*) echo "unknown architecture $arch" >&2; exit 1 ;;
	esac
	prefix=$BUILDSCRIPTS/prefix/$arch
	if [ ! -f "$prefix/lib/pkgconfig/libplacebo.pc" ]; then
		(cd "$BUILDSCRIPTS" && ./buildall.sh --arch $arch --only-deps mpv)
	fi

	ndk=$BUILDSCRIPTS/sdk/android-ndk-$(. "$BUILDSCRIPTS/include/depinfo.sh"; echo $v_ndk)
	toolchain=$(echo "$ndk"/toolchains/llvm/prebuilt/*)
	export ANDROID_NDK_ROOT=$ndk PATH=$toolchain/bin:$base_path ndk_triple=$triple
	export AR=llvm-ar RANLIB=llvm-ranlib
	export LDFLAGS="-Wl,-O1,--icf=safe -Wl,-z,max-page-size=16384"
	export PKG_CONFIG_SYSROOT_DIR=$prefix PKG_CONFIG_LIBDIR=$prefix/lib/pkgconfig

	cd "$MPV"
	build=_build_$arch
	[ -f $build/build.ninja ] || meson setup $build --cross-file "$prefix/crossfile.txt" \
		--prefer-static --default-library shared \
		-Dgpl=false -Dlibmpv=true -Dcplayer=false \
		-Dlua=disabled -Dlibcurl=disabled -Diconv=disabled -Dvulkan=disabled \
		-Dmanpage-build=disabled
	ninja -C $build

	work=$(mktemp -d)
	mkdir -p "$work/lib/$abi" "$OUT"
	llvm-strip --strip-all -o "$work/lib/$abi/libmpv.so" $build/libmpv.so
	# FFmpeg and mpv keep their configure lines and source paths, and with them
	# the builder's home folder: replaced by a name as long.
	python3 - "$work/lib/$abi/libmpv.so" "$HOME" <<'PY'
import sys
path, home = sys.argv[1], sys.argv[2].encode()
with open(path, 'rb') as file:
    data = file.read()
with open(path, 'wb') as file:
    file.write(data.replace(home, b'/build'.ljust(len(home), b'_')[:len(home)]))
PY
	cp "$STOCK/full-$abi.jar" "$work/"
	(cd "$work" && zip -q -X "full-$abi.jar" "lib/$abi/libmpv.so")
	cp "$work/full-$abi.jar" "$OUT/"
	echo "$abi libmpv.so $(md5sum < "$work/lib/$abi/libmpv.so" | cut -d' ' -f1)"
	rm -rf "$work"
done
