#!/bin/bash
# 将 ImageBuilder 生成的 xiaomi_mi-router-cr6608 镜像打包为 CR6606 / CR6608 / CR6609 三合一通刷版（cr660x）
# 用法: make-unified.sh <产物目录> <fwtool 路径>
set -euo pipefail

DIR=$1
FWTOOL=$2
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

SU_IN=$(ls "$DIR"/*xiaomi_mi-router-cr6608-squashfs-sysupgrade.bin)
FW_IN=$(ls "$DIR"/*xiaomi_mi-router-cr6608-squashfs-firmware.bin)
SU_OUT=${SU_IN/xiaomi_mi-router-cr6608/xiaomi_mi-router-cr660x}
FW_OUT=${FW_IN/xiaomi_mi-router-cr6608/xiaomi_mi-router-cr660x}

# 1. 提取 fwtool metadata 并写入三型号 supported_devices
"$FWTOOL" -q -i "$TMP/meta.json" "$SU_IN"
jq '.supported_devices = ["xiaomi,mi-router-cr6606","xiaomi,mi-router-cr6608","xiaomi,mi-router-cr6609"]' \
  "$TMP/meta.json" > "$TMP/meta_new.json"

# 2. 剥离旧 trailer，保留完整的 sysupgrade-xiaomi_mi-router-cr6608/ 在前，
#    在尾部追加 cr6606/CONTROL 与 cr6609/CONTROL（兼顾 nand_do_platform_check 校验与几乎零体积增加）
cp "$SU_IN" "$TMP/sys.tar"
"$FWTOOL" -q -t -i "$TMP/meta_stripped.json" "$TMP/sys.tar"

python3 - "$TMP/sys.tar" "$TMP/sys_new.tar" <<'PY'
import io, sys, tarfile

src_path, dst_path = sys.argv[1], sys.argv[2]
ctrl_data = None
ctrl_info = None

with tarfile.open(src_path, "r:*") as src, tarfile.open(dst_path, "w") as dst:
    for m in src.getmembers():
        f = src.extractfile(m) if m.isfile() else None
        data = f.read() if f is not None else None
        if m.name == "sysupgrade-xiaomi_mi-router-cr6608/CONTROL":
            ctrl_data = data
            ctrl_info = m
        if data is not None:
            dst.addfile(m, io.BytesIO(data))
        else:
            dst.addfile(m)

    if ctrl_data is None:
        raise SystemExit("ERROR: sysupgrade-xiaomi_mi-router-cr6608/CONTROL not found")

    for model in ("cr6606", "cr6609"):
        d = tarfile.TarInfo(f"sysupgrade-xiaomi_mi-router-{model}/")
        d.type = tarfile.DIRTYPE
        d.mode = 0o755
        d.mtime = ctrl_info.mtime
        dst.addfile(d)

        c = tarfile.TarInfo(f"sysupgrade-xiaomi_mi-router-{model}/CONTROL")
        c.size = len(ctrl_data)
        c.mode = ctrl_info.mode
        c.mtime = ctrl_info.mtime
        dst.addfile(c, io.BytesIO(ctrl_data))
PY

# 3. 写回新的 fwtool metadata 并重命名为 cr660x
"$FWTOOL" -q -I "$TMP/meta_new.json" "$TMP/sys_new.tar"
mv -f "$TMP/sys_new.tar" "$SU_OUT"
mv -f "$FW_IN" "$FW_OUT"
rm -f "$SU_IN"

for ext in manifest bom.cdx.json; do
  for f in "$DIR"/*xiaomi_mi-router-cr6608*."$ext"; do
    [ -e "$f" ] && mv -f "$f" "${f/xiaomi_mi-router-cr6608/xiaomi_mi-router-cr660x}"
  done
done
rm -f "$DIR"/*xiaomi_mi-router-cr6608*

echo "Unified image created: $SU_OUT / $FW_OUT"
