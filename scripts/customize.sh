#!/usr/bin/env bash
set -euo pipefail

# Customize ImmortalWrt source tree before building.
# Run from the root of the checked-out ImmortalWrt source tree,
# passing the builder repo root path as $1 (defaults to parent dir).

SRC_DIR="${PWD}"
REPO_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

LAN_IP="${LAN_IP:-192.168.5.1}"
ROOT_PASSWORD="${ROOT_PASSWORD:-root}"

echo "==> Customizing LAN IP to ${LAN_IP}"
CONFIG_GEN="${SRC_DIR}/package/base-files/files/bin/config_generate"
test -f "${CONFIG_GEN}" || { echo "ERROR: ${CONFIG_GEN} not found"; exit 1; }

grep -q '192\.168\.1\.1' "${CONFIG_GEN}" || { echo "ERROR: 192.168.1.1 not found in config_generate"; exit 1; }
sed -i "s/192\.168\.1\.1/${LAN_IP}/g" "${CONFIG_GEN}"
grep -q "${LAN_IP}" "${CONFIG_GEN}" || { echo "ERROR: Failed to update LAN IP in config_generate"; exit 1; }

echo "==> Setting default root password hash in /etc/shadow"
SHADOW_FILE="${SRC_DIR}/package/base-files/files/etc/shadow"
test -f "${SHADOW_FILE}" || { echo "ERROR: ${SHADOW_FILE} not found"; exit 1; }

ROOT_HASH="$(openssl passwd -6 "${ROOT_PASSWORD}")"
export ROOT_HASH SHADOW_FILE
python3 - <<'PY'
import os
path = os.environ["SHADOW_FILE"]
pw_hash = os.environ["ROOT_HASH"]
with open(path, "r", encoding="utf-8") as f:
    lines = f.readlines()
updated = False
new_lines = []
for line in lines:
    if line.startswith("root:"):
        parts = line.rstrip("\n").split(":")
        parts[1] = pw_hash
        new_lines.append(":".join(parts) + "\n")
        updated = True
    else:
        new_lines.append(line)
if not updated:
    raise SystemExit("ERROR: root entry not found in shadow file")
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.writelines(new_lines)
PY

echo "==> Copying custom files overlay (uci-defaults, OpenClash core & geodata)"
if [ -d "${REPO_DIR}/files" ]; then
    cp -a "${REPO_DIR}/files/." "${SRC_DIR}/files/" 2>/dev/null || {
        mkdir -p "${SRC_DIR}/files"
        cp -a "${REPO_DIR}/files/." "${SRC_DIR}/files/"
    }
fi

if [ -d "${SRC_DIR}/files/etc/uci-defaults" ]; then
    if [ -f "${SRC_DIR}/files/etc/uci-defaults/99-custom-settings" ]; then
        sed -i "s/192\.168\.5\.1/${LAN_IP}/g" "${SRC_DIR}/files/etc/uci-defaults/99-custom-settings"
    fi
    chmod 0755 "${SRC_DIR}/files/etc/uci-defaults/"*
fi

if [ -f "${SRC_DIR}/files/etc/openclash/core/clash_meta" ]; then
    chmod 0755 "${SRC_DIR}/files/etc/openclash/core/clash_meta"
fi

echo "==> Customization complete!"
