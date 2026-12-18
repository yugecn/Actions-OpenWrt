# 小米 CR6608 OpenWrt 固件

用 GitHub Actions 编译，工作流 `.github/workflows/cr6608.yml`。改 `cr6608/` 下任何文件并推送到 master 会自动编译，也可在 Actions 页手动运行。成品发在 Releases（预发布，tag 以 `cr6608-` 开头）。

## 硬件与官方支持

- 小米 CR6608（中国移动定制版，与 CR6606 联通版、CR6609 电信版同一硬件）：MT7621AT 双核 880MHz，256MB DDR3，128MB NAND，4 个千兆口，MT7905DAN + MT7975DN（MT7915D）2x2 双频 AX1800，无外置 FEM。
- 官方 OpenWrt 自 22.03 起支持，25.12.6 有官方镜像：target `ramips/mt7621`，profile `xiaomi_mi-router-cr6608`，无线驱动 `mt7915e`（开源 mt76）+ `kmod-mt7915-firmware`。
- 分区：kernel 分区 4MB（0x200000 起），ubi 约 121MB；官方 25.12.6 内核 3.33MB，余量约 0.84MB。

## 构建方式

- 官方 25.12.6 SDK 只编 PassWall 相关包（kiddin9 版 PassWall、sing-box、chinadns-ng、tcping）和 collectd 7 个模块；官方 ImageBuilder 组装。
- 内核、mt7915e 驱动和无线固件全部来自官方发布，与官方镜像二进制一致，不打第三方补丁，不用闭源 MTK 驱动和 HNAT。
- 成品校验：`verify-image.sh` 检查内核不超过 4MB、firmware.bin 不超过 IMAGE_SIZE。

## 包清单

见 `packages.txt`，与 MR7350 一致：PassWall（kiddin9）、adblock-fast、SmartDNS、SQM、statistics、watchcat、advanced-reboot，全部带官方中文包，加 zram-swap。

| 插件 | 结论 |
|---|---|
| luci-app-advanced-reboot | 保留以和 MR7350 一致。官方设备列表里没有 CR660x（OpenWrt 布局下只有一个系统分区），在这台机器上不能切分区，只剩重启/关机 |
| luci-app-smartdns | 默认关闭，和 PassWall 的 chinadns-ng 只开一个 |
| luci-app-adblock-fast | 默认关闭，force_dns=0 |
| luci-app-sqm | 开 SQM 时不要开流量卸载 |

## 针对 CR660x 历史问题的处理

| 问题 | 来源 | 25.12 状态 / 处理 |
|---|---|---|
| MT7905 不支持后台雷达检测，开着会出问题 | openwrt PR #10451、提交 6cbcc34 | 2022 年已在设备树关闭，25.12 已含，不用处理 |
| 内核超过 4MB kernel 分区导致无法刷入 | padavanonly/immortalwrt#4（第三方 5.10 内核 4.01MB 超限） | 官方 25.12.6 内核 3.33MB，不改内核；构建时校验 |
| 早期用 pb-boot 刷入后 overlay 只有约 64MB | openwrt#11681（2023） | 与刷入方式/坏块有关；按官方方法刷 firmware.bin 并且不保留配置升级 |
| mt7915e “Message … timeout”后 WiFi 失效、要重启 | coolsnowwolf/lede#11691（LEDE 5.10，已关闭） | 第三方源码的问题，官方 25.12 未见同型号报告；挂机测试时重点看 logread |
| mt7915e 随机 Oops（多客户端） | openwrt/mt76#972（JDCloud MT7986，仍开放） | 非本机型；挂机观察 |
| MT7621 + mt7915e 热重启后 WiFi 不工作 | openwrt#17895（定制板，仍开放） | 未在 CR660x 上证实，内核不改；挂机测试里做一次 reboot 验证 |
| 25.12.1 的 mt7915 收包延迟回归 | OpenWrt 论坛 25.12.1 发布帖 | 已在后续版本修复，25.12.6 已含 |
| 硬件流量卸载与部分场景崩溃 | openwrt#20869、#20393（filogic 平台） | 默认不开流量卸载；需要可在防火墙里自行开启，开 SQM 时别开 |
| 只有 256MB 内存 | 硬件 | zram-swap；conntrack 已建立连接超时 3600s；memlog 记录内存 |

MR7350 专用的修改（设备树保留区、ath11k memguard、关闭数据包引导、swappiness 90）不适用于这台，没有带过来。

## 刷机与恢复

- 默认管理地址 **192.168.2.1**，root 无密码，首次登录后设置密码。默认 WiFi 关闭。
- 从小米原厂固件刷入：先用公开漏洞拿到 SSH（固件版本需 1.0.103 及以下，高版本先降级），备份 Bootloader、Nvram、Bdata、crash、crash_log、firmware、firmware1、overlay、obr 分区；然后：
  ```
  nvram set boot_wait=on
  nvram set bootdelay=3
  nvram set flag_try_sys1_failed=0
  nvram set flag_try_sys2_failed=1
  nvram commit
  mtd -r write /tmp/xxx-squashfs-firmware.bin firmware
  ```
  这是官方支持提交（3343ca7）里写的方法，用的是原厂 U-Boot，不需要 pb-boot/breed。
- 已是 OpenWrt：用 sysupgrade.bin 升级。
- 内存记录：`/root/mem.log` 每 10 分钟一行，保留最近 2000 行。

## 更新记录

- 2026-12-18：首版。OpenWrt 25.12.6 官方 SDK + ImageBuilder，插件与 MR7350 一致，全中文；默认 LAN 192.168.2.1/24、国内外 NTP、网络加固、memlog、crond 日志降噪、zram-swap、conntrack 超时下调。
