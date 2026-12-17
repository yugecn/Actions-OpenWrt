#!/bin/bash
# 从生成的 sysupgrade 包里取出 FIT 内核，确认里面的设备树已是 55MB q6_region
set -euo pipefail
SU=$1; T=$(mktemp -d)
tar -xf "$SU" -C "$T" 2>/dev/null || true
K=$(find "$T" -name kernel | head -1)
dumpimage -l "$K" | grep -E 'Image|Type|Description' | head -20
IDX=$(dumpimage -l "$K" | awk '/^ Image [0-9]+/{i=$2+0} /Type: *Flat Device Tree/{print i; exit}' | tr -d '()')
dumpimage -T flat_dt -p "$IDX" -o "$T/fit.dtb" "$K"
for n in $(fdtget -l "$T/fit.dtb" /reserved-memory); do
  r=$(fdtget -t x "$T/fit.dtb" /reserved-memory/$n reg 2>/dev/null || true)
  case "$r" in "0 4ab00000 0 "*) echo "固件内 q6_region: $r"; [ "$r" = "0 4ab00000 0 3700000" ] && echo OK && exit 0;; esac
done
echo "校验失败"; exit 1
