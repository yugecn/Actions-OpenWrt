## ZTE ZXHN F7005MV3 — 基于 `vhu231/ZWRT-Mod`（OpenWrt 25.12 底座 / Linux 7.3.11）

- **底包**：`vhu231/ZWRT-Mod`（`master` NNP 架构，同步 `fxfall/ZWRT` 至 `88db977a`，含 OpenSSL 3.5 / musl 1.2.5 安全更新、EPON LLID 0 硬件卸载修复 `#905`、PON L2B 防误刷 `#975`、XMAC PAUSE 与 NNP RX DMA 优化 `#963`、`zte-ponctl` 状态修复 `#964`）
- **目标 Profile**：`zte_f7005mv3`（中国移动 `vid=5`，双核 `ZX279133` + 8 核 NPU、512 MiB RAM、256 MiB SPI-NAND `16M kernel @ 0x00700000 + 233M UBI @ 0x01700000`、1×2.5G `RTL8221B` + 3×1G、10G XG-PON / 10G-EPON 单 BoB `GN28L96/97`、双 USB、纯有线无 Wi-Fi）
- **贴近原版 OpenWrt 精简**：仅保留 `luci-theme-bootstrap` 主题（已移除 `luci-theme-design` / `argon` 及无用无线/FTTR/Mesh 组件）
- **预装插件**：PassWall（`yugecn/openwrt-passwall` `r419` 含 `fw4_flow_bypass`，搭配原版完整 **`sing-box 1.14.13`**）、`luci-app-adblock-fast`（默认关闭，自带 `anti-AD` 三级自动回落：GitHub 原源优先 → jsDelivr → `anti-ad.net`）、`luci-app-zte-pon`、`luci-app-zte-sqm`、`luci-app-cpufreq`、`luci-app-wol`、`luci-app-watchcat`（默认禁用自启）、`zram-swap`
- **默认调优与光猫专项安全加固**：默认中文 / `Asia/Shanghai` / 国内优先 NTP、清除 IPv6 ULA 私有前缀（防假 IPv6 转圈，保留公网 IPv6 PD）、192MB `zram`（`lzo-rle`）、`vm.swappiness=80`、`conntrack` 超时 3600s、`br-lan` 发现组播（SSDP/WSD/mDNS）`notrack`、`/tmp/mem.log` 内存监控（不写闪存）、`sing-box-mem`（默认 `GOMEMLIMIT=64MiB`）、PassWall `dns_redirect=0`、SSH 仅监听 LAN、`ttylogin=1` 串口鉴权；**LuCI 启用 `luci-ssl-openssl` 自签名 HTTPS 且仅绑定管理 IP `192.168.1.1`（80 自动跳 443）**；防火墙 WAN `DROP` + `mtu_fix=1` + IPv4/IPv6 双栈禁 Ping + 关闭 `IPSec`/`ISAKMP`/`IGMP`/`MLD` + 出站封堵 SMB(`135-139,445`)/SMTP(`25`) + 预置 `iot` 隔离区与单端口 IPv6 限速模板

> **刷机与已知限制提醒（必读）**：
> 1. **免拆机刷入推荐**：使用 [`vhu231/ZWRT-F7005MV3`](https://github.com/vhu231/ZWRT-F7005MV3) 工具包，**保留其自带的 15 MiB 阶段 1 过渡 `initramfs.itb`**，将 `firmware\zwrt-zte-zx279133-zte_f7005mv3-squashfs-sysupgrade.bin` 替换为本仓库发布的 `squashfs-sysupgrade.bin`（插千兆 **LAN2~LAN4** 口，并放行本机 Python UDP 防火墙防 TFTP 超时）。
> 2. **光口制式限制**：F7005MV3 硬件为单光头 **10G XG-PON / 10G-EPON**，不支持纯 1490 nm 老 GPON 线路（可作为纯有线 2.5G 主路由或用于 XG-PON / Combo PON 线路）。
> 3. **路由拨号优先**：当前 `master` NNP 架构下，光猫**路由拨号（L3 NAT + 硬件卸载）**可满速跑千兆/2.5G；纯二层 PPPoE 透明桥接目前走 CPU 软中断（`#884`/`#839`，约 510 Mbps）。
> 4. **分区红线**：F7005MV3 内核起点为 **`0x00700000`**（前 7 MiB 只读：`u-boot`/`others`/`parameter tags`），**严禁与 G7615AV5（`0x01700000`）混刷**。
