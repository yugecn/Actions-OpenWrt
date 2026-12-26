#!/bin/bash
# 校验 CR660x 合并成品：
# 1. 内核不超过 4MB kernel 分区，firmware.bin 不超过 IMAGE_SIZE
# 2. fwtool metadata 包含 cr6606/cr6608/cr6609，且 tar 内三个型号 CONTROL 均存在
# 用法：verify-image.sh <产物目录> <fwtool 路径>
set -euo pipefail

D=$1
FWTOOL=$2
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

SU=$(ls "$D"/*cr660x*sysupgrade.bin)
FW=$(ls "$D"/*cr660x*firmware.bin)

tar -xf "$SU" -C "$T"
K=$(find "$T" -name kernel | head -1)
ks=$(stat -c %s "$K")
fs=$(stat -c %s "$FW")
echo "cr660x: kernel ${ks} 字节（上限 4194304）；firmware.bin ${fs} 字节（上限 131596288）"
[ "$ks" -le 4194304 ] || { echo "cr660x 内核超过 4MB"; exit 1; }
[ "$fs" -le 131596288 ] || { echo "cr660x firmware.bin 超过 IMAGE_SIZE"; exit 1; }

"$FWTOOL" -q -i "$T/meta.json" "$SU"
for dev in xiaomi,mi-router-cr6606 xiaomi,mi-router-cr6608 xiaomi,mi-router-cr6609; do
  jq -e --arg d "$dev" '.supported_devices | index($d) != null' "$T/meta.json" >/dev/null \
    || { echo "metadata 缺少 $dev"; exit 1; }
  tar -tf "$SU" | grep -q "^sysupgrade-${dev//,/_}/CONTROL$" \
    || { echo "tar 缺少 sysupgrade-${dev//,/_}/CONTROL"; exit 1; }
done
echo "OK (unified cr6606/cr6608/cr6609)"
