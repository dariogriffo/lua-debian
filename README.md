![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/lua-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/lua-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/lua-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/lua-debian)

<h1>
   <p align="center">
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/lua-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104"></a>
     <br>Lua 5.5 for Debian
   </p>
</h1>
<p align="center">
 The latest Lua 5.5 release, packaged exactly like Debian's own lua5.5.
</p>

# Lua 5.5 for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [Lua](https://www.lua.org/) 5.5 hosted at
[deb.griffo.io](https://deb.griffo.io)

It is Debian's own `lua5.5` source package (packaging from
[salsa.debian.org/lua-team/lua-5-5](https://salsa.debian.org/lua-team/lua-5-5),
patches included) built over the latest upstream 5.5 release, so it has the
same package split, names, file layout, sonames and pkg-config files:

| Package | What it is |
|---------|------------|
| `lua5.5` | the `lua5.5` interpreter and `luac5.5` compiler, with their man pages |
| `liblua5.5-0` | the shared libraries `liblua5.5.so.0` and `liblua5.5-c++.so.0` |
| `liblua5.5-dev` | headers in `/usr/include/lua5.5`, static libraries, `lua5.5.pc` (also `lua-5.5.pc`, `lua55.pc`, and the `-c++` variants), the reference manual |

`sudo apt install lua5.5` is all most people need.

It sits next to the distribution's `lua5.1` ... `lua5.4` and replaces none of
them. `/usr/bin/lua` and `/usr/bin/luac` are managed by update-alternatives
(`lua-interpreter`, `lua-compiler`) with Debian's priorities, so whichever
Lua the system already prefers stays the default; pick one with
`sudo update-alternatives --config lua-interpreter`. `liblua5.5-dev` registers
`lua.pc` the same way (`lua-pkgconfig-<multiarch>`).

**Only the latest Lua minor is kept**, like Go on this mirror: when Lua 5.6
comes out it will arrive as new `lua5.6` packages.

Versions are `<lua version>-<build>~griffo`, with no epoch. The `~` keeps a
build below Debian's and Ubuntu's own build of the same Lua release:
Forky, Sid and Stonking already ship lua5.5 5.5.1 (`5.5.1-2`, `5.5.1-1`), so
there apt keeps the archive's package, which is the same Lua release; this
mirror's package takes over there with the next Lua release the archive does
not have yet. Everywhere else (Bookworm, Trixie, Jammy, Noble, Questing have
no lua5.5; Resolute has 5.5.0) it is the newest lua5.5 available.

### Where the files come from

The orig tarball is upstream's `lua-<ver>.tar.gz` from
[lua.org/ftp](https://www.lua.org/ftp/), checked against the SHA-256 published
there (byte-identical to Debian's `lua5.5_<ver>.orig.tar.gz`). The packages are
compiled from it with Debian's `debian/` directory: the only changes are the
maintainer, the Vcs fields and the changelog.

Every architecture is cross-compiled with debhelper in a container of the
oldest Debian suite that has it: Bookworm (glibc 2.36, but the binaries
only need glibc 2.34) for most, Trixie for riscv64 and Forky for loong64
(glibc 2.36).

Currently supported distros:
- Debian: Bookworm (12), Trixie (13), Forky (14), Sid
- Ubuntu: Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures (the ones Debian builds lua5.5 for):
- amd64, arm64, armhf, i386, ppc64el, s390x, riscv64, loong64
- Ubuntu has no i386 or loong64 here; Bookworm has no riscv64 or loong64.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the Lua source code, see
[lua.org](https://www.lua.org/download.html).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-lua-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-lua-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb files from the [Releases](https://github.com/dariogriffo/lua-debian/releases) page
> and install them manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y lua5.5
```

### Manual Installation

1. Download `lua5.5` and `liblua5.5-0` for your architecture (and
   `liblua5.5-dev` to build against Lua) from the
   [Releases](https://github.com/dariogriffo/lua-debian/releases) page.
2. Install them together:

```sh
sudo apt install ./lua5.5_*.deb ./liblua5.5-0_*.deb
```

## Building

```sh
./build.sh <lua_version> <build_version> <architecture|all>
# Example: ./build.sh 5.5.1 1 all
```

`build_src.sh` makes the `lua5.5` source package; `build_debian.sh` builds the
three binary packages from it with debhelper, cross-compiling each
architecture in a Debian container. `all` builds the eight architectures.

## Disclaimer

- This repo is not open for issues related to Lua. This repo is only for _unofficial_ Debian packaging.
