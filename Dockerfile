# syntax=docker/dockerfile:1
FROM lscr.io/linuxserver/webtop:ubuntu-xfce

USER root
ARG MANGAYOMI_DEB_URL=""

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates python3

RUN python3 - <<'PY'
import json
import os
import platform
import shutil
import urllib.request

if platform.machine() != "x86_64":
    raise SystemExit("This image requires amd64.")
url = os.environ.get("MANGAYOMI_DEB_URL", "").strip()
headers = {"User-Agent": "mangayomi-dokploy-builder"}
if not url:
    req = urllib.request.Request(
        "https://api.github.com/repos/kodjodevf/mangayomi/releases/latest",
        headers=headers,
    )
    with urllib.request.urlopen(req, timeout=60) as response:
        release = json.load(response)
    assets = [
        a for a in release.get("assets", [])
        if "linux" in a["name"].lower() and a["name"].lower().endswith(".deb")
        and not any(s in a["name"].lower() for s in ("arm", "aarch"))
    ]
    preferred = [a for a in assets if any(
        s in a["name"].lower() for s in ("amd64", "x86_64", "x64")
    )]
    assets = preferred or assets
    if len(assets) != 1:
        raise SystemExit("Set MANGAYOMI_DEB_URL to the Linux amd64 .deb URL.")
    url = assets[0]["browser_download_url"]
    print("Selected release:", release["tag_name"], assets[0]["name"], flush=True)
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req, timeout=300) as response, open("/tmp/mangayomi.deb", "wb") as target:
    shutil.copyfileobj(response, target)
PY

RUN apt-get install -y /tmp/mangayomi.deb \
    && desktop_file="$(find /usr/share/applications -maxdepth 1 -iname '*mangayomi*.desktop' -print -quit)" \
    && test -n "$desktop_file" \
    && mkdir -p /etc/xdg/autostart \
    && cp "$desktop_file" /etc/xdg/autostart/mangayomi.desktop \
    && rm -f /tmp/mangayomi.deb \
    && rm -rf /var/lib/apt/lists/

# Webtop HTTP listener
ENV CUSTOM_PORT=3013
EXPOSE 3013
