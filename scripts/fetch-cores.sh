#!/usr/bin/env bash
set -euo pipefail

# Download Mihomo (Clash.Meta) x86_64 compatible core and GeoData files
# into files/etc/openclash/ so OpenClash works out of the box.

TARGET_DIR="${1:-files/etc/openclash}"
CORE_DIR="${TARGET_DIR}/core"
CONFIG_DIR="${TARGET_DIR}/config"

mkdir -p "${CORE_DIR}" "${CONFIG_DIR}"

AUTH_ARGS=()
if [ -n "${GH_TOKEN:-}" ]; then
    AUTH_ARGS=(-H "Authorization: Bearer ${GH_TOKEN}")
fi

echo "==> Querying latest MetaCubeX/mihomo release..."
MIHOMO_TAG="$(curl -fsSL --retry 3 "${AUTH_ARGS[@]}" \
    "https://api.github.com/repos/MetaCubeX/mihomo/releases/latest" \
    | python3 -c "import sys, json; print(json.load(sys.stdin)['tag_name'])")"

if [ -z "${MIHOMO_TAG}" ]; then
    echo "ERROR: Could not determine latest mihomo tag"
    exit 1
fi
echo "==> Latest mihomo tag: ${MIHOMO_TAG}"

MIHOMO_ASSET="mihomo-linux-amd64-compatible-${MIHOMO_TAG}.gz"
MIHOMO_URL="https://github.com/MetaCubeX/mihomo/releases/download/${MIHOMO_TAG}/${MIHOMO_ASSET}"
TMP_GZ="$(mktemp /tmp/mihomo-XXXXXX.gz)"
trap 'rm -f "${TMP_GZ}"' EXIT

echo "==> Downloading ${MIHOMO_URL}"
curl -fSL --retry 5 --retry-delay 3 -o "${TMP_GZ}" "${MIHOMO_URL}"
gunzip -c "${TMP_GZ}" > "${CORE_DIR}/clash_meta"
chmod 0755 "${CORE_DIR}/clash_meta"
file "${CORE_DIR}/clash_meta" | grep -q 'ELF 64-bit.*x86-64' || {
    echo "ERROR: Downloaded clash_meta is not a valid x86-64 ELF binary"
    exit 1
}
ls -lh "${CORE_DIR}/clash_meta"

echo "==> Downloading OpenClash GeoData files (Country.mmdb, GeoIP.dat, GeoSite.dat)..."
RULES_BASE="https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest"
curl -fSL --retry 5 --retry-delay 3 -o "${TARGET_DIR}/Country.mmdb" "${RULES_BASE}/country.mmdb"
curl -fSL --retry 5 --retry-delay 3 -o "${TARGET_DIR}/GeoIP.dat" "${RULES_BASE}/geoip.dat"
curl -fSL --retry 5 --retry-delay 3 -o "${TARGET_DIR}/GeoSite.dat" "${RULES_BASE}/geosite.dat"

ls -lh "${TARGET_DIR}/Country.mmdb" "${TARGET_DIR}/GeoIP.dat" "${TARGET_DIR}/GeoSite.dat"
echo "==> Core & GeoData fetch complete!"
