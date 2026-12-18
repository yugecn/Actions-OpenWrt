# Linksys MR7350 OpenWrt 固件

用 GitHub Actions 编译，工作流 `.github/workflows/mr7350.yml`。改 `mr7350/` 下任何文件并推送到 master 会自动编译，也可在 Actions 页手动运行。成品发在 Releases（预发布）。

## 构建方式

- 源码：OpenWrt 官方 25.12.6（`git.openwrt.org/openwrt/openwrt.git`，GitHub 镜像 `openwrt/openwrt`）。MR7350 只在 25.12 起受官方支持，24.10 没有这个机型。
- 官方 SDK 只编 PassWall 相关包；官方 ImageBuilder 组装固件。内核和全部 kmod/无线固件来自官方发布，与官方镜像二进制一致，网络驱动不做任何改动。
- PassWall 界面：`kiddin9/openwrt-passwall`（优先）。依赖 chinadns-ng、tcping、sing-box 1.14 来自 `Openwrt-Passwall/openwrt-passwall-packages`，其余依赖用官方源。

## 包清单

见 `packages.txt`。全部插件都带官方 zh_Hans 中文包。banIP、irqbalance、nlbwmon、mwan3 按要求删除（2026-12-18）。

| 插件 | 中文 | 结论 |
|---|---|---|
| luci-app-passwall (kiddin9) | 有 | 保留。注意：这是个人重构版，更新极频繁，比 xiaorouji 原版风险高 |
| luci-app-advanced-reboot | 有 | 保留，官方设备列表含 MR7350（双分区切换） |
| luci-app-statistics | 有 | 保留；官方 25.12.6 aarch64 源没有 collectd 包，固件内自编，以后在线装 collectd 插件装不上 |
| luci-app-watchcat | 有 | 保留 |
| luci-app-sqm | 有 | 保留，开 SQM 时关掉流量卸载 |
| luci-app-adblock-fast | 有 | 去广告，无常驻进程，规则交给 dnsmasq；默认关闭，已关掉强制 DNS 劫持以免和 PassWall 冲突 |
| luci-app-smartdns | 有 | 保留，默认关闭；和 PassWall 的 chinadns-ng 抢 53 端口，二者只开一个 DNS 分流 |

## 针对 MR7350 / IPQ60xx 硬伤的优化

| 问题 | 来源 | 处理 |
|---|---|---|
| 25.12 的 MR7350 设备树没带上 512MB 内存布局，ath11k 固件保留区 85MB（应为 55MB），白白少 30MB 内存 | openwrt PR #25952（2026-10-22 并入 main，25.12 分支未回合） | ImageBuilder 用的是预编译 FIT，构建时在 FIT 里原地只改设备树这一个保留区为 55MB 并重算 crc32/sha1；MR7350 本就是 fw-memory-mode 1，与 MR7500 等同平台机型一致。内核和驱动仍是官方二进制。构建后从成品里解出设备树再校验一次 |
| ath11k 在 ipq60xx 上 RX 内存缓慢增长，wifi down 释放不了，最终 OOM | openwrt #24154、#19702（未修，候选补丁 #24713/#24254 未合并） | 不打未合并补丁；加 memguard：可用内存低于 40MB 时重载 ath11k 回收，仍不够才重启（每 5 分钟检查，日志 tag memguard） |
| qca-nss-dp 只是占位驱动，叠加“数据包引导”在 25.12 上死机/重启 | 论坛 247333、247592 | 默认关闭数据包引导 |
| 无线客户端多时内存吃紧 | 论坛 240379、247131 | zram 192MB，vm.swappiness=90 |
| 大流量多连接时内存上涨直到重启 | 论坛 250844 | TCP 已建立连接 conntrack 超时 7440s→3600s |
| 快照版软件流量卸载压测崩溃 | openwrt #24971（快照问题，稳定版正常，已关闭） | 默认不开，需要可自行开启 |
| 802.11r/k/v + usteer + 完整版 wpad 在 25.12 上软砖 | 论坛 247333 | 只用 wpad-basic-mbedtls，不装 usteer |

## 已知稳定性问题（MR7350 + 25.12）

- 只有 512MB 内存，ath11k/hostapd 内存占用偏高，无线客户端多时会掉内存，已内置 zram-swap。
- 快照版有“软件流量卸载下压测崩溃”的报告（openwrt/openwrt#24971），25.12.5 稳定版正常；默认不开卸载。
- 第三方 NSS 版在 IPQ60xx 上不稳定，本固件不用。

## 刷机与恢复

- 默认管理地址 **192.168.2.1**（不是 192.168.1.1，避免和光猫撞网段），root 无密码，首次登录后设置密码。
- MR7350 是双分区。启动连续失败或反复断电会自动切到另一个分区，那边是上一次刷的固件；“高级重启”插件里可以手动切换。
  确认当前分区：`fw_printenv | grep boot_part`。
- 故障安全模式：断电重启，灯开始闪时连续短按复位键，电脑有线接 LAN 口、手动设 192.168.1.2/24，`ssh root@192.168.1.1`，先 `mount_root` 再改配置。故障安全模式固定用 192.168.1.1，进之前先拔掉光猫的线。
- 内存记录：`/root/mem.log` 每 10 分钟一行（MemFree/MemAvailable/SwapFree/连接数），保留最近 2000 行。

## 更新记录

- 2026-12-18：修复第三版上机发现的问题——默认 LAN 改为 192.168.2.1/24（光猫是 192.168.1.1 时同网段导致客户端无网、dnsmasq 回 REFUSED、NTP 不同步；只在仍是出厂默认地址时改）；内置 memlog 每 10 分钟记录内存到 /root/mem.log（保留 2000 行）；crond 日志级别调到 9，不再把每次任务启动记成 cron.err；补充双分区与故障安全模式说明。
- 2026-12-18：删除 luci-app-nlbwmon、luci-app-mwan3；新增 luci-app-adblock-fast（默认关闭，force_dns=0）；默认 NTP 改为 ntp.aliyun.com、ntp.tencent.com、cn.pool.ntp.org、time.cloudflare.com、time.google.com、time.apple.com、pool.ntp.org。
- 2026-12-18：网络安全加固——SSH 只在 LAN 监听；LuCI 开 rfc1918 过滤；防火墙丢弃无效包、SYN 洪水保护、WAN 入站/转发 DROP、关闭 WAN 回 ping；dnsmasq 重绑定保护；内核拒收 ICMP 重定向和源路由、SYN cookies、宽松 rp_filter（严格模式会误伤 PassWall）。

- 2026-12-18：删除 luci-app-banip、luci-app-irqbalance。

- 2026-12-18：按 MR7350/IPQ60xx 已知硬伤优化：设备树保留内存 85MB→55MB（PR #25952）、memguard 内存守护、关闭数据包引导、zram 192MB、swappiness 90、conntrack 超时下调。

- 2026-12-18：collectd 只编 7 个所需模块（默认全模块会拖进 nut，25.12 上编译失败）。
- 2026-12-18：修复首次构建失败：官方 25.12.6 aarch64 源缺 collectd，改由 SDK 自编（statistics 需要）；补开 zh_Hans 生成 PassWall 中文包。
- 2026-12-18：首版。OpenWrt 25.12.6 + kiddin9 PassWall + 9 个插件，全中文，zram-swap。
