## ZTE ZXHN G7615AV5 (NoWiFi) — 基于 `vhu231/ZWRT-Mod`（OpenWrt 25.12 底座）

- **底包**：`vhu231/ZWRT-Mod`（衍生自 `fxfall/ZWRT` 的 OpenWrt 25.12 / Linux 7.3，含中兴 `ZX279133` 8 核 NPU 硬件转发、BTTL SEC 硬件加密、Combo 双光头驱动与 `luci-app-zte-pon`）
- **目标 Profile**：`zte_g7615av5-nowifi`（硬件级关闭 PCIe / MT7916 / WOE，回收 32 MiB 内存至 ~480 MiB 可用、降 3~4W 功耗、规避无线硬件卸载问题；保留 **Combo PON 真双光芯片 `GN28L95 + GN25L95`，原生支持纯 GPON / XG-PON / 10G-EPON**、1×2.5G `RTL8226B` + 3×1G、双 USB 与 16 位前面板灯）
- **贴近原版 OpenWrt 精简**：仅保留 `luci-theme-bootstrap` 主题（已移除 `luci-theme-design`、`zte-fttrd`、`luci-app-zte-fttr` 与无线/ZMesh 冗余包）
- **预装插件**：PassWall（`yugecn/openwrt-passwall` `r419` 含 `fw4_flow_bypass`，搭配原版完整 `sing-box 1.14.12`）、`luci-app-adblock-fast`（默认关闭，自带 `anti-AD` 三级自动回落：GitHub 原源优先 → jsDelivr → `anti-ad.net`）、`luci-app-zte-pon`、`luci-app-zte-sqm`、`luci-app-cpufreq`、`luci-app-wol`、`luci-app-watchcat`（默认禁用自启）、`zram-swap`
- **默认调优与光猫专项安全加固**：默认中文 / `Asia/Shanghai` / 国内优先 NTP、清除 IPv6 ULA 私有前缀（防假 IPv6 转圈，保留公网 IPv6 PD）、192MB `zram`（`lzo-rle`）、`vm.swappiness=80`、`conntrack` 超时 3600s、`br-lan` 发现组播（SSDP/WSD/mDNS）`notrack`、`/tmp/mem.log` 内存监控（不写闪存）、`sing-box-mem`（默认 `GOMEMLIMIT=64MiB`）、PassWall `dns_redirect=0`、SSH 仅监听 LAN、`ttylogin=1` 串口鉴权；**LuCI 启用 `luci-ssl-openssl` 自签名 HTTPS 且仅绑定管理 IP `192.168.1.1`（80 自动跳 443）**；防火墙 WAN `DROP` + `mtu_fix=1` + IPv4/IPv6 双栈禁 Ping + 关闭 `IPSec`/`ISAKMP`/`IGMP`/`MLD` + 出站封堵 SMB(`135-139,445`)/SMTP(`25`) + 预置 `iot` 隔离区与单端口 IPv6 限速模板

> **首次刷机提醒（必读）**：
> 1. **免拆机推荐**：可借助 [`vhu231/ZWRT-G7615AV5`](https://github.com/vhu231/ZWRT-G7615AV5) 工具包默认模式 **`[3]`**（保留其 ≤ 20 MiB 过渡 `transit-initramfs`，将阶段 2 的 `sysupgrade.bin` 替换为本发布的 `*-nowifi-squashfs-sysupgrade.bin`，插 LAN2~4 千兆口全自动备份并直刷）。
> 2. **TTL 备用**：若采用拆机 **3.3V TTL（禁接 VCC，115200 8N1）** + TFTP 引导 `*-initramfs.itb`，**务必先备份前 6 个只读原厂分区 `mtd0`..`mtd5`（共 23 MiB，含双光校准与出厂参数）**，再格式化 `mtd7` 并刷入 `*-squashfs-sysupgrade.bin`。
> 3. **严禁套用 F7005MV3 的 `0x00700000` 偏移！** `G7615AV5` 的内核起点必须是 **`0x01700000`**（`kernel 16M @0x01700000` + `ubi 217M @0x02700000`），否则会覆写损毁原厂 `wlan`/光校准分区。
> 4. 详细免拆与 TTL 刷机命令见仓库 [`g7615av5/README.md`](https://github.com/yugecn/Actions-OpenWrt/blob/master/g7615av5/README.md)。
