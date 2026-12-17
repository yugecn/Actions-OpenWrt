#!/bin/bash
# 把 MR7350 设备树的 q6_region（ath11k 固件保留内存）从 85MB 改为 512MB 机型用的 55MB。
# 依据：openwrt/openwrt PR #25952（2026-10-22 并入 main，25.12 分支未回合）。
# MR7350 已设置 qcom,ath11k-fw-memory-mode = <1>（512MB 固件内存模式），与 MR7500 等同平台机型布局一致。
# 只改这一处保留内存，内核与驱动仍是官方二进制。
set -euo pipefail
IB=$1
DTB=$(find "$IB/build_dir" -name 'image-ipq6000-mr7350.dtb' | head -1)
[ -n "$DTB" ] || { echo "找不到 MR7350 dtb"; find "$IB/build_dir" -name '*.dtb' | head; exit 1; }
echo "dtb: $DTB"
NODE=""
for n in $(fdtget -l "$DTB" /reserved-memory); do
  r=$(fdtget -t x "$DTB" /reserved-memory/$n reg 2>/dev/null || true)
  echo "  $n: $r"
  case "$r" in "0 4ab00000 0 "*) NODE=$n; OLD=$r;; esac
done
[ -n "$NODE" ] || { echo "没找到 0x4ab00000 保留区"; exit 1; }
case "$OLD" in
  "0 4ab00000 0 5500000") fdtput -t x "$DTB" /reserved-memory/$NODE reg 0 0x4ab00000 0 0x3700000 ;;
  "0 4ab00000 0 3700000") echo "已是 55MB，无需修改" ;;
  *) echo "意外的保留区大小: $OLD，停止"; exit 1 ;;
esac
NEW=$(fdtget -t x "$DTB" /reserved-memory/$NODE reg)
echo "q6_region: $OLD -> $NEW"
[ "$NEW" = "0 4ab00000 0 3700000" ]
dtc -I dtb -O dts "$DTB" 2>/dev/null | grep "qcom,ath11k-fw-memory-mode = <0x01>" >/dev/null && echo "ath11k fw-memory-mode = 1 确认" || { echo "fw-memory-mode 不是 1，55MB 布局不安全，停止"; exit 1; }
