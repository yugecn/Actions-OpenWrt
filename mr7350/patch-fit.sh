#!/bin/bash
# ImageBuilder 不重新打包内核，而是直接用预编译的 FIT（内核+设备树）。
# 这里在预编译 FIT 里原地替换设备树：只改 q6_region 的 reg，长度不变，并重算 crc32/sha1 校验值。
set -euo pipefail
IB=$1
KDIR=$(dirname "$(find "$IB/build_dir" -name 'image-ipq6000-mr7350.dtb' | head -1)")
FIT=""
for f in $(find "$KDIR" -maxdepth 1 -type f -iname '*mr7350*' ! -name '*.dtb'); do
  fdtget -l "$f" /images >/dev/null 2>&1 && { FIT=$f; break; }
done
[ -n "$FIT" ] || { echo "找不到预编译 FIT"; ls -la "$KDIR" | grep -i mr7350; exit 1; }
echo "FIT: $FIT"
IMG=""
for n in $(fdtget -l "$FIT" /images); do
  [ "$(fdtget "$FIT" /images/$n type)" = "flat_dt" ] && IMG=$n
done
[ -n "$IMG" ] || { echo "FIT 里没有设备树"; exit 1; }
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
fdtget -t bx "$FIT" /images/$IMG data | tr ' ' '\n' | sed 's/^\(.\)$/0\1/' | tr -d '\n' | xxd -r -p > "$T/fdt.dtb"
OLDSZ=$(stat -c %s "$T/fdt.dtb"); echo "设备树 $IMG: $OLDSZ 字节"
NODE=""
for n in $(fdtget -l "$T/fdt.dtb" /reserved-memory); do
  case "$(fdtget -t x "$T/fdt.dtb" /reserved-memory/$n reg 2>/dev/null)" in "0 4ab00000 0 "*) NODE=$n;; esac
done
OLD=$(fdtget -t x "$T/fdt.dtb" /reserved-memory/$NODE reg)
[ "$OLD" = "0 4ab00000 0 5500000" ] || [ "$OLD" = "0 4ab00000 0 3700000" ] || { echo "意外: $OLD"; exit 1; }
fdtput -t x "$T/fdt.dtb" /reserved-memory/$NODE reg 0 0x4ab00000 0 0x3700000
NEWSZ=$(stat -c %s "$T/fdt.dtb")
[ "$OLDSZ" = "$NEWSZ" ] || { echo "设备树长度变了 $OLDSZ -> $NEWSZ，停止"; exit 1; }
fdtput -t bx "$FIT" /images/$IMG data $(xxd -p -c1 "$T/fdt.dtb" | tr '\n' ' ')
for h in $(fdtget -l "$FIT" /images/$IMG); do
  algo=$(fdtget "$FIT" /images/$IMG/$h algo 2>/dev/null || true)
  case "$algo" in
    crc32) v=$(python3 -c "import zlib,sys;print('%08x'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$T/fdt.dtb") ;;
    sha1) v=$(sha1sum "$T/fdt.dtb" | cut -d' ' -f1) ;;
    sha256) v=$(sha256sum "$T/fdt.dtb" | cut -d' ' -f1) ;;
    "") continue ;;
    *) echo "未知校验 $algo"; exit 1 ;;
  esac
  fdtput -t bx "$FIT" /images/$IMG/$h value $(echo "$v" | sed 's/../& /g')
  echo "  $h ($algo) = $v"
done
dumpimage -l "$FIT" >/dev/null
echo "FIT 已更新: $OLD -> $(fdtget -t x "$T/fdt.dtb" /reserved-memory/$NODE reg)"
