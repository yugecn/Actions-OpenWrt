# 小米 CR660x（CR6606 / CR6608 / CR6609 三合一通刷）OpenWrt 固件

用 GitHub Actions 编译，工作流 `.github/workflows/cr660x.yml`，一次构建同时兼容 **CR6606 / CR6608 / CR6609** 的单个通刷镜像。改 `cr660x/` 下任何文件并推送到 master 会自动编译，也可在 Actions 页手动运行（支持 `prerelease` 标记及覆盖 PassWall commit SHA）。成品发在 Releases（tag 以 `cr660x-` 开头）。

## 硬件与官方支持

- 小米 CR6608（中国移动定制版，与 CR6606 联通版、CR6609 电信版同一硬件）：MT7621AT 双核 880MHz，256MB DDR3，128MB NAND，4 个千兆口，MT7905DAN + MT7975DN（MT7915D）2x2 双频 AX1800，无外置 FEM。
- 官方 OpenWrt 自 22.03 起支持，25.12.7 有官方镜像：target `ramips/mt7621`，profile `xiaomi_mi-router-cr6606` / `cr6608` / `cr6609`，无线驱动 `mt7915e`（开源 mt76）+ `kmod-mt7915-firmware`。
- 分区：kernel 分区 4MB（0x200000 起），ubi 约 121MB；官方 25.12.7 内核约 3.35MB，余量充足。

## 构建方式

- 官方 25.12.7 SDK 只编 PassWall 相关包（`yugecn/openwrt-passwall`、`sing-box`、`chinadns-ng`、`tcping`，固定 commit SHA），合并单次调用并缓存 `sdk/dl` 与 Go 编译缓存；`collectd` 及模块直接用官方源；官方 ImageBuilder 组装。
- 三合一通刷打包（`make-unified.sh`）：以 `xiaomi_mi-router-cr6608` 为基底生成镜像后，往 `fwtool` 元数据注入 `cr6606` / `cr6608` / `cr6609` 三个型号标识，并在 `sysupgrade` tar 内补齐 `cr6606` / `cr6609` 的 `CONTROL` 项（仅增加约 1 KB），三台机型网页升级均可直接通过校验，无需强制刷入。
- 内核、`mt7915e` 驱动和无线固件全部来自官方发布，与官方镜像二进制一致，不打第三方补丁，不用闭源 MTK 驱动和 HNAT。
- 成品校验（`verify-image.sh`）：检查内核不超过 4MB、`firmware.bin` 不超过 `IMAGE_SIZE`，并核验 `fwtool` 元数据与 `tar CONTROL` 均包含三个型号。

## 包清单

见 `packages.txt`：PassWall（`yugecn/openwrt-passwall`）、adblock-fast、statistics、watchcat，全部带官方中文包，加 zram-swap；另装 `kmod-nft-tproxy`、`kmod-nft-socket`（PassWall 透明代理必需）和 `gawk`、`grep`、`sed`、`coreutils-sort`（adblock-fast 推荐）。和 MR7350 相比去掉了 SQM 与 advanced-reboot。

| 插件 | 结论 |
|---|---|
| luci-app-advanced-reboot | 已删除：官方设备列表里没有 CR660x，这台只有一个系统分区 |
| luci-app-passwall (yugecn fork) | 保留。基于 `sjnhnp/openwrt-passwall` 并合入官方最新修复，默认关闭“DNS 重定向”（与 adblock-fast 共存），针对 256MB 内存默认关闭“智能优选”（`failover_enable=0`，单 `sing-box` 进程省约 45MB，需用时可手动开启）。`sing-box` 只编 `utls`/`quic`/`wireguard`，经 `/usr/bin/sing-box-mem` 兜底启动。**不要在界面在线更新 sing-box** |
| luci-app-adblock-fast | 默认关闭，`force_dns=0`；自带 anti-AD 列表（GitHub 原源优先，不通自动切 jsDelivr / `anti-ad.net`），开压缩缓存与 15s/30s 超时，开机预建 755 运行目录 |
| luci-app-sqm | 已删除：MT7621 开 SQM 只有约 150Mbps，且与硬件流量卸载不兼容 |

## 针对 CR660x 历史问题与 256MB 内存的处理

| 问题 | 来源 | 25.12 状态 / 处理 |
|---|---|---|
| MT7905 不支持后台雷达检测，开着会出问题 | openwrt PR #10451、提交 6cbcc34 | 2022 年已在设备树关闭，25.12 已含，不用处理 |
| 内核超过 4MB kernel 分区导致无法刷入 | padavanonly/immortalwrt#4（第三方 5.10 内核 4.01MB 超限） | 官方 25.12.7 内核约 3.35MB，不改内核；构建时校验 |
| 早期用 pb-boot 刷入后 overlay 只有约 64MB | openwrt#11681（2023） | 与刷入方式/坏块有关；按官方方法刷 `firmware.bin` 并且不保留配置升级 |
| 硬件流量卸载与部分场景崩溃 | openwrt#20869、#20393、#24459 | 默认不开；需要可在防火墙里自行开启 |
| 联发科闭源 `mt_wifi` 驱动认证绕过（SAEnguine） | oss-security 2026-12-12 | 本固件用开源 `mt76` + `hostapd`，不含该驱动 |
| 只有 256MB 内存 | 硬件限制 | 默认关闭 PassWall 智能优选（省 ~45MB）；`zram-swap`（121MB）+ `vm.swappiness=80`；conntrack 超时 3600s；`memlog` 写 `/tmp/mem.log` |

MR7350 专用的修改（设备树保留区、`ath11k memguard`、关闭数据包引导）不适用于本机。

## 安全加固

- SSH 只在 LAN 监听，空闲 10 分钟断开，每次连接最多 3 次密码尝试
- LuCI 只接受私网来源（防 DNS 重绑定）
- 防火墙：WAN 入站/转发静默丢弃，丢弃无效包，SYN 洪水保护，关闭 WAN 回 ping
- dnsmasq：DNS 重绑定保护、不转发私有地址反查与无域名查询
- sysctl：SYN cookies，拒收 ICMP 重定向和 IPv4/IPv6 源路由，宽松反向路径校验，隐藏内核地址（`kptr_restrict`），`dmesg` 仅 root，`tcp_rfc1337`
- 无线：首次生成无线配置时把国家码设为 `CN`（`/etc/hotplug.d/ieee80211/20-cr660x-country`），已有设置不动；`wpad-basic-mbedtls` 不含 WPS。建议加密选 WPA2/WPA3 混合（`sae-mixed`）

## 刷机与恢复

- 默认管理地址 **192.168.2.1**，root 无密码，首次登录后设置密码。默认 WiFi 关闭；主机名按硬件自动设为 `CR6606` / `CR6608` / `CR6609`。
- 从小米原厂固件刷入（三型号通用 `squashfs-firmware.bin`）：先用公开漏洞拿到 SSH（固件版本需 1.0.103 及以下，高版本先降级），备份关键分区后：
  ```sh
  nvram set boot_wait=on
  nvram set bootdelay=3
  nvram set flag_try_sys1_failed=0
  nvram set flag_try_sys2_failed=1
  nvram commit
  mtd -r write /tmp/xxx-squashfs-firmware.bin firmware
  ```
- 已是 OpenWrt：用 `squashfs-sysupgrade.bin` 直接网页升级（CR6606/CR6608/CR6609 均可直接通过校验）。
- 内存记录：`/tmp/mem.log` 每 10 分钟一行（写入内存盘避免磨损闪存），保留最近 1000 行。

## 更新记录

- 2026-12-26：升级到 OpenWrt **25.12.7**；合并为 **CR660x 三合一通刷包**（CR6606/CR6608/CR6609 通用）；PassWall 切换至 [`yugecn/openwrt-passwall`](https://github.com/yugecn/openwrt-passwall)（`32ffc351`）+ `sing-box 1.14.11`（`2aa6a1db`），`collectd` 改用官方源；针对 256MB 内存默认关闭智能优选（`failover_enable=0`）、启用 `vm.swappiness=80`、`memlog` 改写 `/tmp/mem.log`。CR6608 实机开机可用内存约 146.7 MB、`zram0` 121 MB。
- 2026-12-19：第四版，watchcat 改为两层（10 分钟断网重启 WAN，6 小时断网重启路由），探测改用 `223.5.5.5`、`119.29.29.29`。
- 2026-12-19：第三版，补 `kmod-nft-tproxy`/`kmod-nft-socket`、PassWall 关闭 DNS 重定向、adblock-fast 预建 755 目录与抗广告列表、删除 SmartDNS、sing-box 精简并用 `sing-box-mem` 启动。
- 2026-12-18：首版及第二版（25.12.6）。
