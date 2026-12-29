#!/bin/bash
# build_src.sh <lua_version> <build_version>
#
# Creates the lua5.5 source package of one release, Debian's packaging in
# debian/ over upstream's lua-<ver>.tar.gz from lua.org (checked against the
# SHA-256 lua.org/ftp publishes):
#   lua5.5_<ver>-<build>~griffo.dsc / .debian.tar.xz / lua5.5_<ver>.orig.tar.gz
set -euo pipefail

lua_VERSION=${1:-}
BUILD_VERSION=${2:-}

if [ -z "$lua_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <lua_version> <build_version>"
    echo "Example: $0 5.5.1 1"
    exit 1
fi
if ! [[ "$lua_VERSION" =~ ^5\.5\.[0-9]+$ ]]; then
    echo "❌ This repo packages Lua 5.5 (Debian's lua5.5) only, got '$lua_VERSION'"
    exit 1
fi

PKG=lua5.5
FULL_VERSION="${lua_VERSION}-${BUILD_VERSION}~griffo"
ORIG="${PKG}_${lua_VERSION}.orig.tar.gz"
TARBALL="lua-${lua_VERSION}.tar.gz"
REPO_URL="https://github.com/dariogriffo/lua-debian/releases/download"

# Reuse the orig tarball of an earlier <ver>+<N> release on a build bump: the
# pool holds one per upstream version and reprepro refuses a different one.
reuse_orig() {
    local b
    [ -f "$ORIG" ] && return 0
    for ((b = BUILD_VERSION - 1; b >= 1; b--)); do
        if wget -q "${REPO_URL}/${lua_VERSION}%2B${b}/${ORIG}" -O "$ORIG"; then
            echo "  Reusing $ORIG from release ${lua_VERSION}+${b}"
            return 0
        fi
        rm -f "$ORIG"
    done
    return 1
}

# lua.org/ftp lists each tarball with its SHA-256 in the next table cell.
SHA=$(wget -q -O - https://www.lua.org/ftp/ \
      | grep -A4 -F "HREF=\"${TARBALL}\"" | grep -oE '[0-9a-f]{64}' | head -1 || true)
[ -n "$SHA" ] || { echo "❌ lua.org/ftp lists no SHA-256 for ${TARBALL}"; exit 1; }

if ! reuse_orig; then
    echo "Downloading ${TARBALL}..."
    wget -q "https://www.lua.org/ftp/${TARBALL}" -O "$ORIG"
fi
echo "${SHA}  ${ORIG}" | sha256sum -c -

BUILD_DIR="${PKG}-${lua_VERSION}"
rm -rf "$BUILD_DIR" "lua-${lua_VERSION}"
tar -xf "$ORIG"
[ -f "lua-${lua_VERSION}/src/lua.h" ] || { echo "❌ Unexpected orig layout: lua-${lua_VERSION}/src/lua.h not found"; exit 1; }
release=$(sed -n 's/^#define LUA_VERSION_RELEASE_N[[:space:]]*\([0-9]*\).*/\1/p' "lua-${lua_VERSION}/src/lua.h")
[ "5.5.${release}" = "$lua_VERSION" ] || { echo "❌ orig is Lua 5.5.${release}, not ${lua_VERSION}"; exit 1; }
mv "lua-${lua_VERSION}" "$BUILD_DIR"
cp -r debian "$BUILD_DIR/"
cat > "$BUILD_DIR/debian/changelog" << EOF2
${PKG} (${FULL_VERSION}) stable; urgency=medium

  * New upstream release ${lua_VERSION}, from lua.org, in Debian's ${PKG}
    package layout.

 -- Dario Griffo <dariogriffo@gmail.com>  $(date -R)
EOF2
dpkg-source -b "$BUILD_DIR"
rm -rf "$BUILD_DIR"

echo ""
echo "Source package created:"
ls -la "${PKG}_${lua_VERSION}"*
