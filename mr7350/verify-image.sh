#!/bin/bash
# 从生成的 sysupgrade 包里取出 FIT 内核，确认里面的设备树已是 55MB q6_region 且校验值一致
set -euo pipefail
SU=$1
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
tar -xf "$SU" -C "$T"
K=$(find "$T" -name kernel | head -1)
[ -n "$K" ] || { echo "sysupgrade 包里找不到 kernel"; exit 1; }
INFO=$(dumpimage -l "$K")
echo "$INFO" | grep -E 'Image|Type|Description' | head -20
IDX=$(echo "$INFO" | awk '/^ Image [0-9]+/{i=$2+0} /Type: *Flat Device Tree/{print i; exit}' | tr -d '()')
[ -n "$IDX" ] || { echo "FIT 里找不到 Flat Device Tree"; exit 1; }
dumpimage -T flat_dt -p "$IDX" -o "$T/fit.dtb" "$K"

# 根据 FIT 内该设备树实际声明的算法动态校验（兼容 crc32/sha1/sha256）
FDT_INFO=$(echo "$INFO" | awk -v idx="$IDX" '
  /^ Image [0-9]+/{in_img=($2+0==idx)}
  in_img {print}
')
CHECKED=0
for algo in $(echo "$FDT_INFO" | awk '/Hash algo:/{print $3}'); do
  case "$algo" in
    crc32)  v=$(python3 -c "import zlib,sys;print('%08x'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$T/fit.dtb") ;;
    sha1)   v=$(sha1sum "$T/fit.dtb" | cut -d' ' -f1) ;;
    sha256) v=$(sha256sum "$T/fit.dtb" | cut -d' ' -f1) ;;
    *) echo "未知校验算法: $algo"; exit 1 ;;
  esac
  echo "$FDT_INFO" | grep -qi "$v" && echo "$algo 校验一致 $v" || { echo "$algo 不一致（期望 $v）"; exit 1; }
  CHECKED=$((CHECKED + 1))
done
[ "$CHECKED" -gt 0 ] || { echo "未在 FIT 设备树镜像中找到任何 Hash 校验"; exit 1; }

for n in $(fdtget -l "$T/fit.dtb" /reserved-memory); do
  r=$(fdtget -t x "$T/fit.dtb" /reserved-memory/$n reg 2>/dev/null || true)
  case "$r" in "0 4ab00000 0 "*) echo "固件内 q6_region: $r"; [ "$r" = "0 4ab00000 0 3700000" ] && echo OK && exit 0;; esac
done
echo "校验失败"; exit 1
