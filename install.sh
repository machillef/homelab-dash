#!/bin/sh
# Builds the release and installs it for this user: program, icon and app menu entry. No autostart
# unless --with-service is passed.
set -eu
with_service=0
for arg in "$@"; do
    case "$arg" in
        --with-service) with_service=1 ;;
        *) echo "Usage: $0 [--with-service]" >&2; exit 2 ;;
    esac
done
cd "$(dirname "$0")"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
config="${XDG_CONFIG_HOME:-$HOME/.config}"
app="$data/homelab-dash"
if [ -n "${BLOOD_BIN:-}" ]; then
    bl="$BLOOD_BIN"
elif [ -x "$HOME/.local/opt/blood-ui/bin/bl" ]; then
    bl="$HOME/.local/opt/blood-ui/bin/bl"
elif command -v blood >/dev/null 2>&1; then
    bl="$(command -v blood)"
else
    echo "Error: Blood compiler not found (install blood or set BLOOD_BIN)" >&2
    exit 1
fi
"$bl" build homelab.main --release --opt z -o homelab-dash
"$bl" build homelab_collector.main --release --opt z -o homelab-collector
mkdir -p "$app" "$HOME/.local/bin" "$data/icons/hicolor/256x256/apps" "$data/icons/hicolor/scalable/apps" "$data/applications"
install -m755 homelab-dash homelab-collector "$app/"
# Optional: bundle libwgpu_native.so beside the binary when provided or installed locally.
wgpu_lib="${WGPU_LIB:-$HOME/.local/opt/wgpu29/lib/libwgpu_native.so}"
if [ -f "$wgpu_lib" ]; then
    install -m755 "$wgpu_lib" "$app/"
fi
ln -sf "$app/homelab-dash" "$HOME/.local/bin/homelab-dash"
ln -sf "$app/homelab-collector" "$HOME/.local/bin/homelab-collector"
if command -v rsvg-convert >/dev/null 2>&1; then
    rsvg-convert -w 256 tools/icon.svg -o "$data/icons/hicolor/256x256/apps/home-lab.png"
fi
install -m644 tools/icon.svg "$data/icons/hicolor/scalable/apps/home-lab.svg"
# The window's app id is its title in lower case: home-lab.
cat > "$data/applications/home-lab.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Home Lab
Comment=Compare CPU, memory, disks, worktrees and issues across three Linux machines
Exec="$app/homelab-dash"
Icon=home-lab
Categories=System;Monitor;
Keywords=server;k3s;hermes;t3;disk;dashboard;grove;worktrees;
StartupWMClass=home-lab
EOF
if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "$data/applications/home-lab.desktop"
fi
if [ "$with_service" -eq 1 ]; then
    unit_dir="$config/systemd/user"
    mkdir -p "$unit_dir"
    cat > "$unit_dir/homelab-dash-collector.service" <<EOF
[Unit]
Description=Home Lab Dashboard background telemetry collector
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart="$app/homelab-collector" --daemon
Restart=on-failure
RestartSec=10
Nice=10

[Install]
WantedBy=default.target
EOF
    chmod 644 "$unit_dir/homelab-dash-collector.service"
    systemctl --user daemon-reload
    echo "Service installed. Enable with: systemctl --user enable --now homelab-dash-collector.service"
fi
echo "Installed. Open Home Lab from the app menu."
