# syntax=docker/dockerfile:1
# Cross-compiles Kodi (webOS IPK) plus vfs.libarchive and vfs.rar (zips).
#   docker build --platform linux/amd64 --output type=local,dest=out .

FROM node:20-bullseye-slim AS node

FROM ubuntu:22.04 AS build
SHELL ["/bin/bash", "-eo", "pipefail", "-c"]

# Use a branch or tag. Match it to the Kodi you will run on the TV.
ARG KODI_REF=master
ARG TOOLCHAIN_URL=https://github.com/openlgtv/buildroot-nc4/releases/download/webos-a38c582/arm-webos-linux-gnueabi_sdk-buildroot-x86_64.tar.gz
ARG ADDONS="vfs.libarchive vfs.rar"

ENV DEBIAN_FRONTEND=noninteractive FORCE_UNSAFE_CONFIGURE=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    autoconf automake autopoint autotools-dev bc bison build-essential \
    bzip2 ca-certificates cpio curl default-jre-headless file flex gawk \
    gettext git gperf libssl-dev libtool libtool-bin m4 nasm patch perl \
    pkg-config python3 python3-dev rsync swig texinfo unzip wget xz-utils \
    zip zlib1g-dev libcurl4-openssl-dev \
 && rm -rf /var/lib/apt/lists/*

# Node and LG's ares tools, needed to create the IPK
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && npm install -g @webos-tools/cli

# This is so that the webos build uses the --no-minify option
RUN REAL_ARES_PACKAGE="$(command -v ares-package)" \
 && mv "$REAL_ARES_PACKAGE" "${REAL_ARES_PACKAGE}.real" \
 && printf '#!/bin/bash\nexec "%s.real" --no-minify "$@"\n' \
      "$REAL_ARES_PACKAGE" > "$REAL_ARES_PACKAGE" \
 && chmod +x "$REAL_ARES_PACKAGE"

# webOS cross toolchain (x86_64 Linux host)
WORKDIR /opt
RUN curl -fL --retry 3 -o toolchain.tar.gz "$TOOLCHAIN_URL" \
 && tar xzf toolchain.tar.gz && rm toolchain.tar.gz \
 && ./arm-webos-linux-gnueabi_sdk-buildroot/relocate-sdk.sh

RUN git clone --depth 1 --branch "$KODI_REF" https://github.com/xbmc/xbmc /src/kodi

# Dependencies (the slowest step; cached after the first success)
WORKDIR /src/kodi/tools/depends
RUN ./bootstrap \
 && ./configure --prefix=/opt/kodi-deps --host=arm-webos-linux-gnueabi \
      --with-toolchain=/opt/arm-webos-linux-gnueabi_sdk-buildroot \
      --enable-debug=no \
 && { make -j"${JOBS:-$(nproc)}" || make; }

WORKDIR /src/kodi
RUN make -C tools/depends/target/cmakebuildsys

RUN make -j"${JOBS:-$(nproc)}" -C tools/depends/target/binary-addons \
      PREFIX=/src/kodi/build/tools/webOS/packaging ADDONS="$ADDONS"

# Zip first: this fails early if an add-on silently did not build
COPY package-addons.sh /usr/local/bin/package-addons.sh
RUN bash /usr/local/bin/package-addons.sh \
      /src/kodi/build/tools/webOS/packaging /out $ADDONS

RUN make -C build -j"${JOBS:-$(nproc)}" \
 && make -C build ipk \
 && find build -name '*.ipk' -exec cp {} /out/ \; \
 && ls /out/*.ipk

FROM scratch AS out
COPY --from=build /out/ /
