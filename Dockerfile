# syntax=docker/dockerfile:1
FROM lscr.io/linuxserver/webtop:ubuntu-xfce AS build
USER root
ENV DEBIAN_FRONTEND=noninteractive
ENV PATH="/root/.cargo/bin:/opt/flutter/bin:${PATH}"
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git unzip xz-utils build-essential clang cmake ninja-build \
    pkg-config libgtk-3-dev libwebkit2gtk-4.1-dev libmpv-dev libsecret-1-dev \
    liblzma-dev libstdc++-dev
RUN git clone --depth 1 --branch 3.27.4 https://github.com/flutter/flutter.git /opt/flutter \
    && git config --global --add safe.directory /opt/flutter \
    && flutter config --no-analytics --enable-linux-desktop \
    && flutter precache --linux
RUN curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal
WORKDIR /src
COPY . .
RUN flutter pub get && flutter build linux --release

FROM lscr.io/linuxserver/webtop:ubuntu-xfce
USER root
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgtk-3-0 libwebkit2gtk-4.1-0 libmpv2 libsecret-1-0 liblzma5 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/build/linux/x64/release/bundle/ /opt/mangayomi/
RUN mkdir -p /etc/xdg/autostart \
    && printf '%s\\n' '#!/bin/sh' 'export LD_LIBRARY_PATH="/opt/mangayomi/lib:${LD_LIBRARY_PATH:-}"' 'exec /opt/mangayomi/mangayomi "$@"' > /usr/local/bin/start-mangayomi \
    && chmod +x /usr/local/bin/start-mangayomi \
    && printf '%s\\n' '[Desktop Entry]' 'Type=Application' 'Name=Mangayomi' 'Exec=/usr/local/bin/start-mangayomi' 'Terminal=false' > /etc/xdg/autostart/mangayomi.desktop
ENV CUSTOM_PORT=3013
EXPOSE 3013
