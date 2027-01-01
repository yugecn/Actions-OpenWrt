# ZTE ZXHN F7005MV3 自用固件

基于 [`vhu231/ZWRT-Mod`](https://github.com/vhu231/ZWRT-Mod)（衍生自 `fxfall/ZWRT` 的 OpenWrt 25.12 / Linux 7.3.11 / NNP 架构）构建，面向中国移动 **ZTE ZXHN F7005MV3（HW V3.0，`vid=5`，双核 `ZX279133` + 8 核 NPU、512 MiB RAM、256 MiB SPI-NAND、1×2.5G `RTL8221B` + 3×1G、无 Wi-Fi）**。

## 核心特点与已知问题应对

1. **已合入上游近期关键修复（`vhu231/ZWRT-Mod` `75059393`）**：
   - 含 OpenSSL 3.5 与 musl 1.2.5 最新安全更新；
   - 修复 10G-EPON LLID 0 硬件流卸载停滞（`#905`）与 `O5` 稳态 PLOAM 误刷 PON 桥表（`#975`）；
   - 合入 XMAC PAUSE 协商与 NNP RX DMA 优化（`#963`，改善 `RTL8221B` 2.5G 口吞吐表现 `#824`）及 `zte-ponctl` 状态修复（`#964`）。
2. **贴近原版 OpenWrt 精简**：仅保留 `luci-theme-bootstrap` 主题，移除 `luci-theme-design` / `argon` 与无用无线/FTTR/Mesh 组件；233 MiB 动态 UBI 空间充裕，内置原版完整 `sing-box 1.14.13`。
3. **已知限制说明**：
   - **PON 制式**：硬件为单颗 10G 光头（`GN28L96/97`），仅支持 **XG-PON / Combo PON / 10G-EPON**，不支持纯 1490 nm GPON（也可当 2.5G 纯有线主路由使用）。
   - **模式建议**：当前 NNP 架构下推荐**路由模式（光猫拨号，L3 硬件卸载满速）**；纯二层 PPPoE 透明桥接上游仍在补齐 NNP 硬件卸载（`#884`/`#839`，目前走 CPU 软中断约 510 Mbps）。
   - **2.5G 交换机兼容（`#824`）**：若 2.5G `lan1` 接某些 Realtek 2.5G 交换机出现限速，可排查流控或将对端端口强制 1000M 对照测试。

## 预装插件与安全加固

- **板级硬件**：`kmod-nnp`、`zte-core`、`zte-client-limits`、`zte-wan-ports`、`kmod-leds-gpio`、`kmod-gpio-button-hotplug`、`zte-pon-tools` + `luci-app-zte-pon`、`npu-qos` + `luci-app-zte-sqm`、`luci-app-cpufreq`、双 USB 存储与 `ext4`/`vfat`/`exfat`。
- **PassWall（`yugecn/openwrt-passwall` `r419`）**：`nftables` 透明代理（内置 `fw4_flow_bypass` 与 NPU 硬件流卸载共存）+ 原版完整 `sing-box 1.14.13` + `chinadns-ng` + `tcping`；默认 `dns_redirect=0`，经 `/usr/bin/sing-box-mem` 启动默认 `GOMEMLIMIT=64MiB`。
- **`luci-app-adblock-fast`**：默认关闭，`force_dns=0` 与 PassWall 共存；压缩缓存 + `15s/30s` 超时 + 开机 755 目录权限；自带 `anti-AD` 三级自动回落源（GitHub 原源优先 → jsDelivr CDN → `anti-ad.net`）。
- **`luci-app-wol` / `luci-app-watchcat` / `zram-swap`**：`watchcat` 预配两层断网自愈（10m 重启 WAN / 6h 重启设备，国内 DNS 探测）且**默认禁用自启**；`zram` 192MB（锁定 `lzo-rle`）+ `/tmp/mem.log` 内存盘记录。
- **全套光猫安全加固**：`luci-ssl-openssl` 自签名 HTTPS（仅监听 `192.168.1.1:80/443`，80 自动跳 443）、`ttylogin=1`、SSH 仅监听 LAN、清除 IPv6 ULA 私有前缀、`20-lan-multicast-notrack.nft`（跳过 `br-lan` SSDP/WSD/mDNS 追踪）、WAN `DROP` + `mtu_fix=1` + 双栈禁 Ping + 关闭 `IPSec`/`ISAKMP`/`IGMP`/`MLD` + 出站封 SMB(`135-139,445`)/SMTP(`25`) + 预置 `iot` 隔离区与单端口 IPv6 限速模板。

## 首次免拆刷机步骤（借助 [`vhu231/ZWRT-F7005MV3`](https://github.com/vhu231/ZWRT-F7005MV3)）

1. 下载 [`vhu231/ZWRT-F7005MV3`](https://github.com/vhu231/ZWRT-F7005MV3) 一键工具包，**保留其自带的 15 MiB 过渡 `firmware\zwrt-zte-zx279133-zte_f7005mv3-initramfs.itb`**（本仓库含完整 `sing-box` 的 `initramfs.itb` 体积偏大，仅留作 TTL/TFTP 备用）。
2. 将 `firmware\zwrt-zte-zx279133-zte_f7005mv3-squashfs-sysupgrade.bin` 替换为本仓库发布的 `zwrt-zte-zx279133-zte_f7005mv3-squashfs-sysupgrade.bin`。
3. 拔掉光纤，电脑网线插光猫 **LAN2 / LAN3 / LAN4 千兆口**，将直连网卡 MAC 改为 `000729553557` 并设静态 IP `192.168.1.100/24`。
4. **防 TFTP 超时必做**：在 Windows 防火墙放行 `python.exe` 入站 UDP（或临时关闭 Windows 防火墙 / 第三方杀软防火墙，并关闭电脑 VPN/代理软件与其他冲突网卡）。
5. 双击 `一键刷机_F7005MV3.bat` 自动完成 256 MiB 全分区备份与刷写（若 U-Boot 匹配 N19/N22 会顺带写入 `bootweb` 网页救砖），刷完后访问 `https://192.168.1.1` 即可。

> **排查 `tftp: timeout` 常见原因**：
> - Windows 将直连网卡识别为“公用网络”拦截了 UDP 入站（需放行 `python.exe` 全部入站 UDP 或临时关闭公用/专用防火墙）；
> - 电脑同时连接了 Wi-Fi/另一张网卡也处于 `192.168.1.0/24` 网段或开了代理/VPN 虚拟网卡导致回包路由错乱（刷机时建议先断开 Wi-Fi 与 VPN）；
> - 极少数原厂批次开启了原厂防火墙拦截 LAN 出站 UDP 6969，可尝试在备份命令加 `--tftp-port 69` 或通过原厂 Telnet 临时放行 `iptables -I OUTPUT -p udp --dport 6969 -j ACCEPT; iptables -I INPUT -p udp -j ACCEPT`。
