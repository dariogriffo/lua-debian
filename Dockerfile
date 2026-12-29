# Build environment only: build_debian.sh runs dpkg-buildpackage on the source
# package from build_src.sh inside it, as the calling user, cross-compiling
# for ARCH. bookworm (the oldest Debian suite) for every arch it has; its
# dpkg-deb -Zxz output is readable everywhere. riscv64 and loong64 come from
# the oldest Debian suite that carries them (see build_debian.sh).
ARG BASE_IMAGE=debian:bookworm
FROM ${BASE_IMAGE}
ARG ARCH=amd64

ENV DEBIAN_FRONTEND=noninteractive
# Multi-Arch: same packages need one version on every arch. bookworm is LTS
# and bookworm-security no longer builds s390x, so the s390x libraries stay at
# the point release while the image has the security updates: when libc6
# shows that skew, drop bookworm-security and move everything to the point
# release so both arches match.
RUN set -eu; \
    native=$(dpkg --print-architecture); \
    if [ "$ARCH" != "$native" ]; then dpkg --add-architecture "$ARCH"; cross="crossbuild-essential-$ARCH"; else cross=""; fi; \
    apt-get update; \
    have=$(dpkg-query -W -f='${Version}' libc6); \
    want=$(apt-cache policy "libc6:$ARCH" | awk '/Candidate:/{print $2}'); \
    if [ "$have" != "$want" ]; then \
      codename=$(. /etc/os-release && echo "$VERSION_CODENAME"); \
      printf 'Package: *\nPin: release n=%s-security\nPin-Priority: -1\n\nPackage: *\nPin: release n=%s\nPin-Priority: 1001\n\nPackage: *\nPin: release n=%s-updates\nPin-Priority: 1001\n' \
        "$codename" "$codename" "$codename" > /etc/apt/preferences.d/no-security; \
      apt-get dist-upgrade -y --allow-downgrades; \
    fi; \
    apt-get install -y --no-install-recommends \
      build-essential debhelper dpkg-dev ca-certificates $cross \
      "libreadline-dev:$ARCH" "libstdc++6:$ARCH"; \
    rm -rf /var/lib/apt/lists/*
