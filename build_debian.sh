#!/bin/bash
# build_debian.sh <lua_version> <build_version> [architecture|all]
#
# Builds lua5.5, liblua5.5-0 and liblua5.5-dev for each architecture from the
# source package build_src.sh makes (run first if it's missing), with
# debhelper inside the Dockerfile's image, cross-compiling on an amd64 host,
# so the Docker path and the source path are the same build.
set -euo pipefail

lua_VERSION=${1:-}
BUILD_VERSION=${2:-}
ARCH=${3:-amd64}

# The architectures Debian builds lua5.5 for (forky/sid), all of which the
# mirror serves.
ARCHITECTURES=(amd64 arm64 armhf i386 loong64 ppc64el riscv64 s390x)

if [ -z "$lua_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <lua_version> <build_version> [architecture]"
    echo "Example: $0 5.5.1 1 arm64"
    echo "Example: $0 5.5.1 1 all    # Build for all architectures"
    echo "Supported architectures: ${ARCHITECTURES[*]}, all"
    exit 1
fi

if [ "$ARCH" = "all" ]; then
    BUILD_ARCHES="${ARCHITECTURES[*]}"
else
    case " ${ARCHITECTURES[*]} " in
        *" $ARCH "*) BUILD_ARCHES="$ARCH" ;;
        *) echo "❌ Unsupported architecture: $ARCH"; exit 1 ;;
    esac
fi

FULL_VERSION="${lua_VERSION}-${BUILD_VERSION}~griffo"
DSC="lua5.5_${FULL_VERSION}.dsc"

if [ ! -f "$DSC" ]; then
    ./build_src.sh "$lua_VERSION" "$BUILD_VERSION"
fi

# The oldest Debian suite that has the architecture: its glibc is the floor.
# bookworm has no riscv64 or loong64 (the mirror leaves bookworm out for
# those two), and loong64 is only in forky and sid.
base_image() {
    case "$1" in
        riscv64) echo debian:trixie ;;
        loong64) echo debian:forky ;;
        *)       echo debian:bookworm ;;
    esac
}

# Work outside the repo (the container writes there), as the calling user.
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

for a in $BUILD_ARCHES; do
    img="lua-debian-builder-${a}"
    docker build --network host . -t "$img" --build-arg "BASE_IMAGE=$(base_image "$a")" --build-arg "ARCH=$a"
    rm -rf "${WORK:?}"/*
    cp "$DSC" "lua5.5_${FULL_VERSION}.debian.tar.xz" "lua5.5_${lua_VERSION}.orig.tar.gz" "$WORK"/
    echo "🚀 Building lua5.5 ${FULL_VERSION} for ${a} on $(base_image "$a")"
    docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$WORK:/build" -w /build \
        "$img" bash -euo pipefail -c '
            DSC=$1; A=$2
            dpkg-source -x "$DSC" src && cd src
            if [ "$A" = "$(dpkg --print-architecture)" ]; then
                dpkg-buildpackage -B -us -uc
            else
                DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -B -a"$A" -Pcross,nocheck -us -uc
            fi
        ' build "$DSC" "$a"
    for p in lua5.5 liblua5.5-0 liblua5.5-dev; do
        f="${p}_${FULL_VERSION}_${a}.deb"
        [ -f "$WORK/$f" ] || { echo "❌ $f was not built"; ls "$WORK"; exit 1; }
        cp "$WORK/$f" .
    done
done

echo "🎉 Built:"
ls -la *lua5.5*_"${FULL_VERSION}"_*.deb
