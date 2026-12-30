# Nokia XG-040G-MD (UBI) PonWrt 固件

基于 [`pbs05/ponwrt`](https://github.com/pbs05/ponwrt)（ImmortalWrt + Linux 6.18 LTS + Airoha AN7581 xPON 栈）通过 GitHub Actions 编译，工作流 `.github/workflows/xg040g-md.yml`（仅手动触发 `workflow_dispatch`，支持 `prerelease` 标记及覆盖上游 commit SHA）。成品发布在 Releases（tag 以 `xg040g-md-` 开头）。

## 硬件说明

- **Nokia Bell XG-040G-MD**：Airoha AN7581DT 四核 Cortex-A53（1.2 GHz，带 8 核 NPU/PPE 硬件转发），512MB RAM，256MB SPI NAND，1×2.5G（EN8811H PHY，`lan1`）+ 3×1G（`lan2`–`lan4`），USB 3.0 + USB 2.0，EN7572 XG-PON 光口（`pon0`），**无 Wi-Fi**。
- **闪存批次注意**：存在 SkyHigh `S35ML02G300` 与复旦微 `FM25G02B` 两种 SPI NAND，首次转 UBI 布局需配合支持复旦微的 U-Boot（[`pbs05/uboot-an758x`](https://github.com/pbs05/uboot-an758x)）。

## 构建方式与 CI 优化

- 固定 `pbs05/ponwrt`、`pbs05/openwrt-pon-drivers`、`pbs05/openwrt-pon-userspace`、`immortalwrt/packages`（固定在移除 `lang/rust` 前的 `54a8cd9f`）、`yugecn/openwrt-passwall`、`openwrt-passwall-packages` 与 `Enceka/luci-app-airoha-npu` 的 commit SHA 构建，可复现。
- 仅编译单机型 `nokia_xg-040g-md-ubi`，并在合并配置前移除多机型 `an7581.config` 中的 `=m` 项、在 `extra.config` 中显式启用全部板级驱动为 `=y`；发布前对 `.config` 与最终 `*.manifest` 做双重强校验，防止核心硬件驱动漏编。
- 拆分缓存 `ponwrt/dl`、`ponwrt/.ccache` 与 `~/.cache/go-build`，并裁剪 host Rust LLVM 后端仅保留 `AArch64;X86` 以大幅缩短冷编译耗时。

## 主题与插件清单

- **主题**：仅保留 `luci-theme-bootstrap`（已移除 `luci-theme-argon`）。
- **PON 核心**：`kmod-airoha-xpon`、`kmod-airoha-en7572`、`airoha-pond`、`airoha-ponctl`、`luci-app-pon` + 中文包。
- **板级硬件驱动**：`kmod-phy-airoha-en8811h` + `airoha-en8811h-firmware`（2.5G `lan1`）、`kmod-regulator-userspace-consumer`（防止开机 ~34s USB 断电）、`kmod-usb3`、`block-mount`、`kmod-usb-storage*`、`kmod-fs-{ext4,vfat,exfat}`、`fitblk`、`kmod-leds-gpio`。
- **预装插件（全带中文包）**：
  - **`luci-app-passwall`**（`yugecn/openwrt-passwall` + 原版完整 `sing-box` 不精简 + `chinadns-ng` + `tcping`，默认 `dns_redirect=0`、经 `/usr/bin/sing-box-mem` 启动默认 `GOMEMLIMIT=64MiB`）
  - **`luci-app-adblock-fast`**（默认关闭，自带 `anti-AD` 三级自动回落源：GitHub 原源优先 → jsDelivr CDN → `anti-ad.net`、关闭强制 DNS 劫持与 PassWall 共存、开启压缩缓存与 15s/30s 下载超时、内置开机 755 目录权限脚本及 `gawk`/`grep`/`sed`/`coreutils-sort`）
  - **`luci-app-wol`**（网络唤醒）
  - **`luci-app-airoha-npu`**（`Enceka/luci-app-airoha-npu`，零后台轮询的 NPU / CPU / Frame Engine / PPE 硬件卸载状态看板与安全 PLL 超频）
  - **`luci-app-watchcat`**（预配两层断网自愈：10m 重启 WAN、6h 重启路由，国内 DNS IPv4 探测；**默认关闭开机自启**，避免首次配网或桥接模式误重启）
  - **`zram-swap`**（192MB 兜底）
- **已精简移除**：`luci-theme-argon`、`luci-app-upnp` / `miniupnpd-nftables`、`kmod-ovpn-backports`、`kmod-crypto-hw-eip93` 及无线驱动。

## 针对移动宽带与 AN7581 的稳定性与性能修补

| 问题 | 来源 | 本固件处理 |
|---|---|---|
| 百兆口跑满突发流量拖卡 2.5G 口（`lan1` 丢包） | `pbs05/ponwrt#159`（移动 XG-PON + XG-040G-MD 实测） | 修改 `an7581.dtsi` 交换机 `port@6` `pause` → `asym-pause`（关闭 TX 流控） |
| 华为 Combo PON OLT O5 后被踢下线 | `pbs05/openwrt-pon-userspace#21` | 本地固化合入 PR #21（ME 332 双向认证 / ANI-G Test / PM MEs / ONU-G Reboot） |
| XG-040G-MD 空 A0 校准区切 10G-EPON 激光过驱 | `pbs05/openwrt-pon-drivers#7`（XG-040G-MD 实测） | 本地固化合入 PR #7，单槽校准板跨模式自动借用已校准 A2 槽位 |
| AN7581 无硬件 AES-CE 指令，默认纯 `aes-generic` 软算偏慢 | 芯片架构与社区实测 | 内核启用 `CRYPTO_AES_ARM64` / `BS` / `NEON_BLK`（NEON 位切片加速），显式禁用 `eip93` 防 DMA 优先级倒挂 |
| PPPoE IPv6 偶发停滞 | 社区实测 | 新增开机脚本 `pon0-gro-off` 与热插拔 `40-xg040g-md-pon-gro`，自动关闭 `pon0` GRO |
| 首次配网或桥接模式下 `watchcat` 误重启 | 光猫实际场景 | `98-watchcat-wan` 预配规则但默认 `disable`，拨号稳定后再按需开启 |
| 闪存磨损与低内存保护 | 参考 MR7350 | `memlog` 每 10 分钟写 `/tmp/mem.log`；`zram` 192MB、`vm.swappiness=80`、`conntrack` 3600s、`sing-box-mem` 64MiB |

## 安全加固与默认参数

- 默认管理地址固定为 **`https://192.168.1.1`**（内置 `luci-ssl-openssl` 自签名证书，仅监听 `192.168.1.1:80/443` 且 HTTP 自动跳转 HTTPS；若后续手动修改 LAN IP 请同步修改 `uhttpd` 监听地址），主机名 `XG-040G-MD`，中文界面、`Asia/Shanghai` 时区、国内优先 NTP。
- SSH 仅监听 LAN，空闲 10 分钟断开，每次连接最多 3 次密码重试；开启串口 TTY 登录密码鉴权（`ttylogin=1`）；LuCI 启用 `rfc1918_filter`；`dnsmasq` 开启重绑定保护；`sysctl` 加固并保留 `rp_filter=2`（兼容 PassWall 透明代理）与 PonWrt 原生 QDMA/NPU 调优。
- **光猫专项防火墙加固（`fw4`）**：
  - WAN 区域 `input=DROP`、`forward=DROP`、`mtu_fix=1`、`drop_invalid=1`、`synflood_protect=1`；
  - 禁用非必需默认入站规则（`Allow-Ping`、`Allow-IPSec-ESP`、`Allow-ISAKMP`、`Allow-IGMP`、`Allow-MLD`，若用 IPTV 组播可按需重开 `IGMP/MLD`）；
  - 从 `Allow-ICMPv6-Input` 与 `Allow-ICMPv6-Forward` 移除 `echo-request` 实现 IPv4+IPv6 双栈禁 Ping（保留 ND/RA/PMTUD）；
  - 出站封堵 SMB/NetBIOS（`LAN → WAN` 丢弃 `135-139, 445`）与明文 SMTP（`TCP 25`）；
  - 预置 `iot` 隔离区域（仅放行至 WAN 及本机 DHCP/DNS，拒绝访问 LAN 与光猫 `22/80/443`，封堵外网 `53/853` DNS 绕过，未绑接口前零影响）与 `Template-IPv6-SinglePort-RateLimit` 单端口 IPv6 入站限速模板（默认禁用）。

## 刷机与使用注意事项（固件无法代劳的事项）

1. **务必先备份原厂 `bosa` 与 `ri` 分区**：刷机前先通过 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份校准与身份分区并转为 UBI 布局；刷入固件后通过 U-Boot Web 或 LuCI `网络 → PON → 配置 → PON board data` 恢复。
2. **备好 USB-TTL**：操作 UBI 布局与 U-Boot 前确认闪存型号（SkyHigh / 复旦微）并准备 USB-TTL 救砖。
3. **2.5G `lan1` 冷启动偶发无收包（`pbs05/ponwrt#131`）**：少数批次断电冷启后 EN8811H 可能出现 2.5G link up 但无收包，执行 `ip link set lan1 down && ip link set lan1 up` 即可恢复。
4. **不同片区 OLT 兼容**：已提前合入华为 Combo OLT 补丁；若遇中兴/烽火特定 OLT 掉线，可收集 `ponctl status` 与 `logread | grep -iE 'pon|omci'` 针对性排查。
5. **硬件看门狗 28s 上限**：AN7581 WDT 最大 28s，`dmesg` 里 `procd` 出现超时调整提示属正常现象。
6. **PassWall 与卸载/FullCone**：开启 PassWall 时不建议同时叠加 FullCone NAT 与硬件流卸载；可在 `luci-app-airoha-npu` 面板查看 PPE 硬件流状态。
7. **网页/SSH 升级命令**（保留配置，勿加 `-n`）：
   ```sh
   scp -O ponwrt-airoha-an7581-nokia_xg-040g-md-ubi-squashfs-sysupgrade.itb root@192.168.1.1:/tmp/sysupgrade.itb
   ssh root@192.168.1.1 "sysupgrade -T /tmp/sysupgrade.itb && /sbin/sysupgrade /tmp/sysupgrade.itb"
   ```

## 更新记录

- 2026-12-29：补全光猫专项安全加固：内置 `luci-ssl-openssl` 开启自签名 HTTPS 并仅绑定管理 IP `192.168.1.1:80/443`（HTTP 自动跳转 HTTPS）；开启串口密码鉴权（`ttylogin=1`）；防火墙移除 ICMPv6 `echo-request`（双栈禁 Ping）、确认 `wan.mtu_fix=1`、关闭默认 `Allow-IPSec-ESP`/`ISAKMP`/`IGMP`/`MLD`、出站封堵 SMB(`135-139, 445`) 与明文 SMTP(`25`)、预置 `iot` 隔离区域及默认禁用的单端口 IPv6 限速模板。
- 2026-12-28：新增开机脚本 `pon0-gro-off` 确保重启后自动关闭 `pon0` GRO；移除 `luci-app-timecontrol`（改用原生 `fw4` 防火墙通信规则）；加入 MR7350 同款 `luci-app-adblock-fast` 去广告预配置（默认关闭，自带 `anti-AD` 官方源 `https://anti-ad.net/domains.txt`、压缩缓存、30s 下载超时与开机 755 目录权限脚本）；`sing-box` 改为原版完整构建不精简；合入 `openwrt-pon-drivers#7`（EN7572 空 A0 校准区保护）与 Linux 6.18 ARM64 NEON 位切片 AES 加速（并禁用 `eip93`）；同步 PassWall `r417` 与 `openwrt-passwall-packages`。
- 2026-12-27：新增 **Nokia XG-040G-MD (UBI)** 构建配置与工作流；修复单机型配置漏编板级驱动问题并加入 `.config (=y)` + `manifest` 双重断言；加入 `Enceka/luci-app-airoha-npu`、`sirpdboy/luci-app-timecontrol`、`luci-app-wol`、PassWall（`r416`）；合入 `#159` 交换机 `port@6` `asym-pause`、`pon-userspace#21` 华为 Combo OLT 补丁与 `pon0 gro off`；移植 MR7350 通用调优与安全加固；优化 Rust LLVM 裁剪与 Go 缓存。
