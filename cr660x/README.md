# 小米 CR660x（CR6606 / CR6608 / CR6609）OpenWrt 固件

用 GitHub Actions 编译，工作流 `.github/workflows/cr660x.yml`，一次出 CR6606、CR6608、CR6609 三个型号的镜像。改 `cr660x/` 下任何文件并推送到 master 会自动编译，也可在 Actions 页手动运行。成品发在 Releases（预发布，tag 以 `cr660x-` 开头；2026-12-18 首版 tag 为 `cr6608-` 开头）。

## 硬件与官方支持

- 小米 CR6608（中国移动定制版，与 CR6606 联通版、CR6609 电信版同一硬件）：MT7621AT 双核 880MHz，256MB DDR3，128MB NAND，4 个千兆口，MT7905DAN + MT7975DN（MT7915D）2x2 双频 AX1800，无外置 FEM。
- 官方 OpenWrt 自 22.03 起支持，25.12.6 有官方镜像：target `ramips/mt7621`，profile `xiaomi_mi-router-cr6606` / `cr6608` / `cr6609`，无线驱动 `mt7915e`（开源 mt76）+ `kmod-mt7915-firmware`。
- 分区：kernel 分区 4MB（0x200000 起），ubi 约 121MB；官方 25.12.6 内核 3.33MB，余量约 0.84MB。

## 构建方式

- 官方 25.12.6 SDK 只编 PassWall 相关包（kiddin9 版 PassWall、sing-box、chinadns-ng、tcping）和 collectd 7 个模块；官方 ImageBuilder 组装。
- 内核、mt7915e 驱动和无线固件全部来自官方发布，与官方镜像二进制一致，不打第三方补丁，不用闭源 MTK 驱动和 HNAT。
- 成品校验：`verify-image.sh` 检查内核不超过 4MB、firmware.bin 不超过 IMAGE_SIZE。

## 包清单

见 `packages.txt`：PassWall（kiddin9）、adblock-fast、statistics、watchcat，全部带官方中文包，加 zram-swap；另装 kmod-nft-tproxy、kmod-nft-socket（PassWall 透明代理必需）和 gawk、grep、sed、coreutils-sort（adblock-fast 推荐）。和 MR7350 相比去掉了 SQM 与 advanced-reboot（第二版起）；SmartDNS 第三版起删除。

| 插件 | 结论 |
|---|---|
| luci-app-advanced-reboot | 已删除：官方设备列表里没有 CR660x，这台只有一个系统分区 |
| luci-app-passwall | 默认关闭“DNS 重定向”，分流规则写进系统 dnsmasq，与 adblock-fast 共存；sing-box 只编 utls/quic/wireguard，经 `/usr/bin/sing-box-mem` 启动（GOMEMLIMIT=48MiB 软上限）；不要在界面在线更新 sing-box |
| luci-app-adblock-fast | 默认关闭，force_dns=0；自带 anti-AD 列表，开压缩缓存，开机预建 755 运行目录 |
| luci-app-sqm | 已删除：MT7621 开 SQM 只有约 150Mbps，且与硬件流量卸载不兼容 |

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
| 硬件流量卸载与部分场景崩溃 | openwrt#20869、#20393（filogic）、#24459（MT7621 + PPPoE 抓包） | 默认不开；需要可在防火墙里自行开启 |
| 双频同开时重载无线，两个频段都失效 | openwrt/mt76#1083（Netis N6，25.12.2，仍开放） | 无线设置一次改完再保存；出现就重启 |
| 动态 VLAN / 一个 SSID 多个密码时锁死 | openwrt/mt76#1122（仍开放） | 不用该功能，访客网络用独立 SSID |
| 开无线后 /proc/interrupts 的 ERR 持续增长 | openwrt#27499（RT-AX53U，25.12.6，仍开放） | 未见功能影响，挂机时记录 |
| 联发科闭源 mt_wifi 驱动认证绕过（SAEnguine） | oss-security 2026-12-12 | 本固件用开源 mt76 + hostapd，不含该驱动 |
| 只有 256MB 内存 | 硬件 | zram-swap；conntrack 已建立连接超时 3600s；memlog 记录内存 |

MR7350 专用的修改（设备树保留区、ath11k memguard、关闭数据包引导、swappiness 90）不适用于这台，没有带过来。

## 安全加固

- SSH 只在 LAN 监听，空闲 10 分钟断开，每次连接最多 3 次密码尝试
- LuCI 只接受私网来源（防 DNS 重绑定）
- 防火墙：WAN 入站/转发静默丢弃，丢弃无效包，SYN 洪水保护，关闭 WAN 回 ping
- dnsmasq：DNS 重绑定保护、不转发私有地址反查与无域名查询
- sysctl：SYN cookies，拒收 ICMP 重定向和源路由，宽松反向路径校验，隐藏内核地址（kptr_restrict），dmesg 仅 root，RFC1337
- 无线：首次生成无线配置时把国家码设为 CN（`/etc/hotplug.d/ieee80211/20-cr660x-country`），已有设置不动；wpad-basic-mbedtls 不含 WPS。建议加密选 WPA2/WPA3 混合（sae-mixed）
- 未改：LuCI 不强制 HTTPS（自签证书，收益小，证书生成失败会导致界面打不开）

## 刷机与恢复

- 默认管理地址 **192.168.2.1**，root 无密码，首次登录后设置密码。默认 WiFi 关闭。
- 从小米原厂固件刷入（三个型号相同，选对应型号的镜像）：先用公开漏洞拿到 SSH（固件版本需 1.0.103 及以下，高版本先降级），备份 Bootloader、Nvram、Bdata、crash、crash_log、firmware、firmware1、overlay、obr 分区；然后：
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

- 2026-12-19：第四版，watchcat 改为两层——10 分钟 ping 不通先重启 WAN 接口（restart_iface，每 30 秒探测一次），6 小时仍不通再重启路由器（ping_reboot，每 60 秒探测，强制延迟 60 秒）；探测地址从默认的 8.8.8.8 改为 223.5.5.5、119.29.29.29，只走 IPv4（默认 8.8.8.8 在国内常丢包，日志反复出现 Could not reach 8.8.8.8）。由首启脚本写入，替换原有 watchcat 配置（保留配置升级也会替换）。
- 2026-12-19 第三版：同步 MR7350 第五版实机验证过的修复——补 kmod-nft-tproxy、kmod-nft-socket（否则 LuCI 报“缺少透明代理组件”、UDP 透明代理不可用）；PassWall 默认关闭“DNS 重定向”（开着时另起 dnsmasq 劫持全部 53 端口，adblock-fast 完全不生效）；adblock-fast 开机预建 755 运行目录（原 700 导致 dnsmasq 读不到规则）、开压缩缓存、默认带 anti-AD 列表（仍默认关闭）、补 gawk/grep/sed/coreutils-sort；删除 SmartDNS；sing-box 只编 utls/quic/wireguard（去掉 acme、clash_api、gvisor、tailscale），经包装脚本带 GOMEMLIMIT=48MiB、经 /tmp/etc/passwall/bin 下软链接执行（PassWall 故障切换据此找进程）。
- 2026-12-18 第二版：目录与工作流改名 cr660x，一次出 CR6606/CR6608/CR6609 三个镜像；删除 SQM、advanced-reboot；主机名按型号设置；SSH 空闲超时与最多 3 次密码尝试；无线国家码默认 CN；sysctl 增加 kptr_restrict、dmesg_restrict、tcp_rfc1337；问题表补充同平台未关闭的问题。
- 2026-12-18：首版（cr6608-25.12.6-202612181233）。OpenWrt 25.12.6 官方 SDK + ImageBuilder，插件与 MR7350 一致，全中文；默认 LAN 192.168.2.1/24、国内外 NTP、网络加固、memlog、crond 日志降噪、zram-swap、conntrack 超时下调。
