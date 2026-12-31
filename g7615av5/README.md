# ZTE ZXHN G7615AV5 (NoWiFi) 自用固件

基于 [`vhu231/ZWRT-Mod`](https://github.com/vhu231/ZWRT-Mod)（衍生自 `fxfall/ZWRT` 的 OpenWrt 25.12 底座 / Linux 7.3）构建，面向 **中国移动纯 GPON / Combo PON / XG-PON** 纯有线光猫路由场景精简与加固。

## 为什么选 `zte_g7615av5-nowifi` 变体

1. **硬件原生支持纯 GPON + 万兆 PON**：主板物理搭载双光芯片（`GN28L95` 10G XG-PON + `GN25L95` 2.5G/1.25G 纯 GPON），同时兼容老旧纯 GPON（1490/1310 nm）与未来升级 XG-PON / 10G-EPON，无需二次换猫。
2. **硬件级关闭无线更稳更省电**：设备树（`zx279133-zte-g7615av5-nowifi.dts`）直接禁用 PCIe0/1 与 WOE，回收 `32 MiB` WOE 预留内存（系统可用约 **480 MiB**），整机降 3~4W 功耗和发热，同时彻底规避 `mt76`/WED 无线卸载问题（如 `#826` 手机 Fast-PS 断流、`#829` 256 帧 RX BA 双槽冲突），非常适合配合现有路由器（如 MR7350 / CR660x）做独立 AP。
3. **贴近原版 OpenWrt**：仅保留 `luci-theme-bootstrap` 主题，移除 `luci-theme-design`、`zte-fttrd`/`luci-app-zte-fttr` 与无线/ZMesh 冗余组件。

## 预装插件与核心特性

- **板级硬件与加速**：`kmod-nnp`（8 核 NPU ZFP V4.0 硬件转发）、`kmod-zte-zx279201`（2.5G `RTL8226B` 伴随交换）、`kmod-leds-zx279133-sr`（16 位前面板灯）、`zte-pon-tools` + `luci-app-zte-pon`、`npu-qos` + `luci-app-zte-sqm`、`luci-app-cpufreq`、双 USB（USB 3.0 + USB 2.0）存储与 `ext4`/`vfat`/`exfat`。
- **PassWall（`yugecn/openwrt-passwall`）**：`nftables` 透明代理（内置 `fw4_flow_bypass` 与 NPU 硬件流卸载共存）+ 原版完整 `sing-box` + `chinadns-ng` + `tcping`；默认 `dns_redirect=0`，经 `/usr/bin/sing-box-mem` 启动默认 `GOMEMLIMIT=64MiB`。
- **`luci-app-adblock-fast`**：默认关闭，`force_dns=0` 与 PassWall 共存；压缩缓存 + `15s/30s` 超时 + 开机预建 755 目录权限；自带 `anti-AD` 三级自动回落源（GitHub 原源优先 → jsDelivr CDN → `anti-ad.net`）。
- **`luci-app-wol` / `luci-app-watchcat` / `zram-swap`**：`watchcat` 预配两层断网自愈（10m 重启 WAN / 6h 重启设备，国内 DNS 探测）且**默认关闭开机自启**；`zram` 192MB（显式锁定更快更省 CPU 的 `lzo-rle` 压缩算法）+ `/tmp/mem.log` 内存盘记录防闪存磨损。
- **全套光猫安全加固与连接表优化**：
  - `luci-ssl-openssl` 自签名 HTTPS，`uhttpd` 仅监听 `192.168.1.1:80/443` 且 HTTP 自动跳转 HTTPS；
  - 串口密码认证 `ttylogin=1`，SSH 仅监听 LAN（空闲 10 分钟断开，最多试 3 次）；
  - 清除默认 IPv6 ULA 私有前缀（防二级路由/无 IPv6 线路假 IPv6 转圈，保留公网 IPv6 PD）；
  - `20-lan-multicast-notrack.nft` 跳过 `br-lan` 高频 SSDP/WSD/mDNS 发现组播连接追踪（严格限定内网，不影响 WAN/PON IPTV 组播），降低 `nf_conntrack` 与 NPU 流表噪音；
  - `fw4` WAN 入站/转发 `DROP` + `mtu_fix=1` + IPv4/IPv6 双栈禁 Ping + 关闭 `IPSec`/`ISAKMP`/`IGMP`/`MLD` + 出站封堵 SMB(`135-139,445`)/SMTP(`25`) + 预置 `iot` 隔离区与单端口 IPv6 限速模板。

## 首次刷机步骤

### 方式一（推荐）：免拆机一键备份与直刷（借助 [`vhu231/ZWRT-G7615AV5`](https://github.com/vhu231/ZWRT-G7615AV5) 模式 `[3]`）

无需拆壳焊 TTL，自带 `zteOnu.exe` V3 开原厂 Telnet 与 CRC32/SHA-256 双向校验 256MB 全分区备份，且默认模式 `[3]` 的分区布局（`16M kernel @ 0x01700000` + `217M UBI @ 0x02700000`）与本固件完全一致：

1. 下载 [`vhu231/ZWRT-G7615AV5`](https://github.com/vhu231/ZWRT-G7615AV5) 工具包，**保留**它自带的阶段 1 过渡包（≤ 20 MiB 的 `transit-initramfs`，本仓库完整 `sing-box` 版 `initramfs.itb` 超过 20 MiB U-Boot 读取窗口，不可作为该脚本阶段 1 过渡包）。
2. 将工具包 `firmware\zwrt-zte-zx279133-zte_g7615av5-squashfs-sysupgrade.bin` 替换为本仓库发布的 **`zwrt-zte-zx279133-zte_g7615av5-nowifi-squashfs-sysupgrade.bin`**。
3. 拔掉光纤，电脑网线插光猫 **LAN2 / LAN3 / LAN4 千兆口**（刷机全程不要插 2.5G `lan1`），按工具包说明将网卡 MAC 改为 `000729553557` 并设静态 IP `192.168.1.100/24`。
4. 双击运行 `一键刷机_G7615AV5.bat`，回车选择默认模式 **`[3]`**（传统两阶段直刷），等待全自动备份与刷写完成即可访问 `https://192.168.1.1`。（不建议使用实验性 BootWeb 模式 `[1]`/`[2]`。）

### 方式二（备用 / 救砖）：拆机 TTL + TFTP 刷机

> [!CAUTION]
> **严禁套用 F7005MV3 的 `0x00700000` 偏移！** `G7615AV5` 前 `23 MiB`（`mtd0`..`mtd5`）均为只读原厂保护区，`kernel` 起点必须是 **`0x01700000`**。

1. **硬件准备**：`3.3V` USB-TTL（**严禁接 VCC**，`115200 8N1`），电脑网线直连光猫 **LAN2~LAN4**，电脑设静态 IP `192.168.1.100/24`，启动 TFTP 服务端（放行 UDP 69）并放入 `*-zte_g7615av5-nowifi-initramfs.itb`。
2. **中断进入 U-Boot 并留档**（通电连按回车/空格/`Ctrl+C`，此时**不要** `saveenv`）：
   ```text
   printenv
   mtd list
   ```
3. **TFTP 内存启动（无损，不写闪存）**：
   ```text
   setenv ipaddr 192.168.1.1
   setenv serverip 192.168.1.100
   setenv initrd_high 0x8f800000
   ping 192.168.1.100
   tftpboot 0x88000000 <文件名>-zte_g7615av5-nowifi-initramfs.itb
   bootm 0x88000000#config-1
   ```
4. **进内存版系统备份原厂分区（必须做！）**：
   进入 SSH（`192.168.1.1`），先 `cat /proc/mtd` 确认分区表，并将 `mtd0`..`mtd5` 全部 `dd` 备份导出到电脑保存。
5. **写入正式固件**：
   将 `*-zte_g7615av5-nowifi-squashfs-sysupgrade.bin` 传至 `/tmp/`，确认 `ubi` 为 `mtd7` 后执行：
   ```sh
   ubidetach -m 7 2>/dev/null || true
   ubiformat /dev/mtd7 -y
   sysupgrade -n /tmp/<文件名>-zte_g7615av5-nowifi-squashfs-sysupgrade.bin
   ```
6. **重启瞬间中断进 U-Boot 修改引导变量**：
   ```text
   setenv mtdparts 'mtdparts=spi-nand0:256m@0x0(whole flash),3m@0x0(u-boot),2m@0x300000(others),2m@0x500000(parameter tags),2m@0x700000(wlan),8m@0x900000(usercfg),6m@0x1100000(middle),16m@0x1700000(kernel),217m@0x2700000(ubi)'
   setenv bootcmd 'mtd read kernel 0x88000000; bootm 0x88000000#config-1'
   mtd list
   saveenv
   reset
   ```
   之后日常升级直接在 LuCI (`https://192.168.1.1`) 上传 `squashfs-sysupgrade.bin` 即可。

## 移动纯 GPON 首次上网配置提示

1. 打开 `https://192.168.1.1` → **网络 → PON**，选择 **GPON** 模式，填入原移动光猫的 **GPON SN**、**Password（Registration ID）**、**Vendor ID / Equipment ID / 软硬件版本**，保存应用并观察状态变为 **O5**。
2. 新建/修改 `wan` 接口为 PPPoE，设备填 `pon.<互联网VLAN>`（如 `pon.41`），填入宽带账号密码，IPv6 设为自动即可。
