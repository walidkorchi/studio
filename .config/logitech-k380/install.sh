#!/bin/sh
# Install K380 Fn-swap auto-disable service.
# Source: ~/.config/logitech-k380/
set -e

SRC="$(dirname "$0")"

install_pkg() {
    if command -v pacman >/dev/null 2>&1; then
        sudo pacman -Sy --noconfirm python-pyudev
    elif command -v apt >/dev/null 2>&1; then
        sudo apt update && sudo apt install -y python3-pyudev
    else
        echo "WARNING: unknown package manager. Ensure python-pyudev is installed."
    fi
}

echo "==> Checking python-pyudev dependency ..."
python3 -c "import pyudev" 2>/dev/null || install_pkg

echo "==> Installing script to /usr/local/bin/ ..."
sudo cp "$SRC/k380-fn-swap.py" /usr/local/bin/k380-fn-swap.py
sudo chmod 755 /usr/local/bin/k380-fn-swap.py

echo "==> Installing udev rule ..."
sudo cp "$SRC/99-k380-fn-swap.rules" /etc/udev/rules.d/99-k380-fn-swap.rules
sudo chmod 644 /etc/udev/rules.d/99-k380-fn-swap.rules

echo "==> Installing systemd service ..."
sudo cp "$SRC/k380-fn-swap-off.service" /etc/systemd/system/k380-fn-swap-off.service
sudo chmod 644 /etc/systemd/system/k380-fn-swap-off.service

echo "==> Reloading udev and systemd ..."
sudo udevadm control --reload-rules
sudo systemctl daemon-reload

echo ""
echo "Done. Fn swap will be disabled automatically when K380 connects."
echo "Manual commands:"
echo "  sudo k380-fn-swap.py --status"
echo "  sudo k380-fn-swap.py --off"
echo "  sudo k380-fn-swap.py --on"
