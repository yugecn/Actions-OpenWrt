#!/bin/bash
# 校验成品：内核不超过 CR660x 的 4MB kernel 分区，firmware.bin 不超过 IMAGE_SIZE
set -euo pipefail
D=$1; T=$(mktemp -d)
SU=$(ls "$D"/*cr6608*sysupgrade.bin); FW=$(ls "$D"/*cr6608*firmware.bin)
tar -xf "$SU" -C "$T"
K=$(find "$T" -name kernel | head -1)
ks=$(stat -c %s "$K"); fs=$(stat -c %s "$FW")
echo "kernel ${ks} 字节（上限 4194304）；firmware.bin ${fs} 字节（上限 131596288）"
[ "$ks" -le 4194304 ] || { echo "内核超过 4MB"; exit 1; }
[ "$fs" -le 131596288 ] || { echo "firmware.bin 超过 IMAGE_SIZE"; exit 1; }
echo OK
