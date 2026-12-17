# Linksys MR7350 OpenWrt 固件

用 GitHub Actions 编译，工作流 `.github/workflows/mr7350.yml`。改 `mr7350/` 下任何文件并推送到 master 会自动编译，也可在 Actions 页手动运行。成品发在 Releases（预发布）。

## 构建方式

- 源码：OpenWrt 官方 25.12.6（`git.openwrt.org/openwrt/openwrt.git`，GitHub 镜像 `openwrt/openwrt`）。MR7350 只在 25.12 起受官方支持，24.10 没有这个机型。
- 官方 SDK 只编 PassWall 相关包；官方 ImageBuilder 组装固件。内核和全部 kmod/无线固件来自官方发布，与官方镜像二进制一致，网络驱动不做任何改动。
- PassWall 界面：`kiddin9/openwrt-passwall`（优先）。依赖 chinadns-ng、tcping、sing-box 1.14 来自 `Openwrt-Passwall/openwrt-passwall-packages`，其余依赖用官方源。

## 包清单

见 `packages.txt`。全部插件都带官方 zh_Hans 中文包，没有需要删掉的。

| 插件 | 中文 | 结论 |
|---|---|---|
| luci-app-passwall (kiddin9) | 有 | 保留。注意：这是个人重构版，更新极频繁，比 xiaorouji 原版风险高 |
| luci-app-advanced-reboot | 有 | 保留，官方设备列表含 MR7350（双分区切换） |
| luci-app-statistics | 有 | 保留；官方 25.12.6 aarch64 源没有 collectd 包，固件内自编，以后在线装 collectd 插件装不上 |
| luci-app-nlbwmon | 有 | 保留，开流量卸载后统计会不全 |
| luci-app-watchcat | 有 | 保留 |
| luci-app-banip | 有 | 保留，默认关闭；大黑名单很吃内存，512MB 机器只开少量列表 |
| luci-app-sqm | 有 | 保留，开 SQM 时关掉流量卸载 |
| luci-app-mwan3 | 有 | 保留，默认关闭；与 PassWall 透明代理同时用可能冲突（防火墙标记），单 WAN 不要开 |
| luci-app-irqbalance | 有 | 保留，默认关闭；与“数据包引导”二选一 |
| luci-app-smartdns | 有 | 保留，默认关闭；和 PassWall 的 chinadns-ng 抢 53 端口，二者只开一个 DNS 分流 |

## 已知稳定性问题（MR7350 + 25.12）

- 只有 512MB 内存，ath11k/hostapd 内存占用偏高，无线客户端多时会掉内存，已内置 zram-swap。
- 快照版有“软件流量卸载下压测崩溃”的报告（openwrt/openwrt#24971），25.12.5 稳定版正常；默认不开卸载。
- 第三方 NSS 版在 IPQ60xx 上不稳定，本固件不用。

## 更新记录

- 2026-12-18：collectd 只编 7 个所需模块（默认全模块会拖进 nut，25.12 上编译失败）。
- 2026-12-18：修复首次构建失败：官方 25.12.6 aarch64 源缺 collectd，改由 SDK 自编（statistics 需要）；补开 zh_Hans 生成 PassWall 中文包。
- 2026-12-18：首版。OpenWrt 25.12.6 + kiddin9 PassWall + 9 个插件，全中文，zram-swap。
