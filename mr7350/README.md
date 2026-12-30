# Linksys MR7350 OpenWrt 固件

用 GitHub Actions 编译，工作流 `.github/workflows/mr7350.yml`。改 `mr7350/` 下任何文件并推送到 master 会自动编译，也可在 Actions 页手动运行（可选标记 `prerelease` 测试版及覆盖 PassWall commit SHA）。已配置 `concurrency` 避免重复并发构建。成品发在 Releases。

## 构建方式

- 源码：OpenWrt 官方 25.12.7（`git.openwrt.org/openwrt/openwrt.git`，GitHub 镜像 `openwrt/openwrt`）。MR7350 只在 25.12 起受官方支持，24.10 没有这个机型。
- 官方 SDK 只编 PassWall 相关包（`chinadns-ng`、`tcping`、`sing-box`、`luci-app-passwall`），合并单次调用编译并缓存 `sdk/dl` 与 Go 编译缓存；官方 ImageBuilder 组装固件。内核和全部 kmod/无线固件来自官方发布，与官方镜像二进制一致，网络驱动不做任何改动。
- PassWall 界面：`yugecn/openwrt-passwall`（fork 自 `sjnhnp/openwrt-passwall`，含 `fw4/nftables` 修复与 512MB 分级内存限制；已在工作流中固定 commit SHA，可手动覆盖）。依赖 chinadns-ng、tcping、sing-box 1.14 来自 `Openwrt-Passwall/openwrt-passwall-packages`（同样固定 commit SHA），其余依赖用官方源。

## 包清单

见 `packages.txt`。全部插件都带官方 zh_Hans 中文包。banIP、irqbalance、nlbwmon、mwan3、SmartDNS 按要求删除。另装 kmod-nft-tproxy、kmod-nft-socket（PassWall 透明代理必需，ImageBuilder 不会自动带上）和 gawk、grep、sed、coreutils-sort（adblock-fast 推荐）。

| 插件 | 中文 | 结论 |
|---|---|---|
| luci-app-passwall (yugecn fork) | 有 | 保留。基于 `sjnhnp/openwrt-passwall` 并保留 `luci-app-passwall` 包名，合入 `fw4_compatible`、`nftables` 顺序/`oifname`、`shellquote` 等修复，以及 512MB 分级 GOMEMLIMIT（开启智能优选时主进程 64MiB / 优选进程 48MiB，单进程 80MiB）。默认关闭“DNS 重定向”，让分流规则写进系统 dnsmasq，与 adblock-fast 共存。sing-box 只编 utls/quic/wireguard，经 `/usr/bin/sing-box-mem` 兜底启动。**不要在 PassWall 界面在线更新 sing-box**：overlay 只有约 34MB，会写满并损坏二进制，还会覆盖包装脚本 |
| luci-app-advanced-reboot | 有 | 保留，官方设备列表含 MR7350（双分区切换） |
| luci-app-statistics | 有 | 保留；`collectd` 及所需模块改回直接使用 OpenWrt 25.12.7 官方源，方便以后在线安装其他插件 |
| luci-app-watchcat | 有 | 保留 |
| luci-app-sqm | 有 | 保留，默认关闭；默认配置已改绑实际 WAN 设备（原来是不存在的 eth1；PPPoE 拨号需手动改成 `pppoe-wan`）。开 SQM 时关掉流量卸载 |
| luci-app-adblock-fast | 有 | 去广告，无常驻进程，规则交给 dnsmasq；默认关闭，自带 anti-AD 列表（GitHub 原源优先，不通自动切 jsDelivr / `anti-ad.net`），已关掉强制 DNS 劫持；开压缩缓存与 15s/30s 超时；开机预建 755 运行目录，修复 dnsmasq 读不到规则 |

## 针对 MR7350 / IPQ60xx 硬伤的优化

| 问题 | 来源 | 处理 |
|---|---|---|
| 25.12 的 MR7350 设备树没带上 512MB 内存布局，ath11k 固件保留区 85MB（应为 55MB），白白少 30MB 内存 | openwrt PR #25952（2026-10-22 并入 main，25.12 分支未回合） | ImageBuilder 用的是预编译 FIT，构建时在 FIT 里原地只改设备树这一个保留区为 55MB 并重算 crc32/sha1；MR7350 本就是 fw-memory-mode 1，与 MR7500 等同平台机型一致。内核和驱动仍是官方二进制。构建后从成品里解出设备树再校验一次 |
| ath11k 在 ipq60xx 上 RX 内存缓慢增长，wifi down 释放不了，最终 OOM | openwrt #24154、#19702（未修，候选补丁 #24713/#24254 未合并） | 不打未合并补丁；加 memguard（带防重入锁、开机 5 分钟宽限、30 秒去抖、`rmmod` 返回值检查、Top RSS 日志、兼顾 SwapFree 判断是否重启）：连续两次低于 40MB 时重载 ath11k 回收，仅在确认仍紧缺时才重启（每 5 分钟检查，日志 tag memguard） |
| qca-nss-dp 只是占位驱动，叠加“数据包引导”在 25.12 上死机/重启 | 论坛 247333、247592 | 默认关闭数据包引导 |
| 无线客户端多时内存吃紧 | 论坛 240379、247131 | zram 192MB，vm.swappiness=90 |
| 大流量多连接时内存上涨直到重启 | 论坛 250844 | TCP 已建立连接 conntrack 超时 7440s→3600s |
| 快照版软件流量卸载压测崩溃 | openwrt #24971（快照问题，稳定版正常，已关闭） | 默认不开，需要可自行开启 |
| 802.11r/k/v + usteer + 完整版 wpad 在 25.12 上软砖 | 论坛 247333 | 只用 wpad-basic-mbedtls，不装 usteer |

## 已知稳定性问题（MR7350 + 25.12）

- 只有 512MB 内存，ath11k/hostapd 内存占用偏高，无线客户端多时会掉内存，已内置 zram-swap。
- 快照版有“软件流量卸载下压测崩溃”的报告（openwrt/openwrt#24971），25.12.7 稳定版默认不开卸载。
- 第三方 NSS 版在 IPQ60xx 上不稳定，本固件不用。

## 刷机与恢复

- 默认管理地址 **192.168.2.1**（不是 192.168.1.1，避免和光猫撞网段），root 无密码，首次登录后设置密码。
- MR7350 是双分区。启动连续失败或反复断电会自动切到另一个分区，那边是上一次刷的固件；“高级重启”插件里可以手动切换。
  确认当前分区：`fw_printenv | grep boot_part`。
- 故障安全模式：断电重启，灯开始闪时连续短按复位键，电脑有线接 LAN 口、手动设 192.168.1.2/24，`ssh root@192.168.1.1`，先 `mount_root` 再改配置。故障安全模式固定用 192.168.1.1，进之前先拔掉光猫的线。
- 内存记录：`/tmp/mem.log`（内存盘，避免持续写 NAND）每 10 分钟一行（MemFree/MemAvailable/SwapFree/连接数），保留最近 1000 行；如需跨重启持久记录，可给 cron 传参 `/usr/sbin/memlog /root/mem.log`。

## 更新记录

- 2026-12-26：`passwall_luci` 切换至自维护 fork [`yugecn/openwrt-passwall`](https://github.com/yugecn/openwrt-passwall)（`32ffc351`），合入原版 4 项关键修复（nftables 基础链补建、停止服务时测速修复、`apk --no-network` 离线版本查询、日志截断保留 500 行）并优化 512MB 分级 `GOMEMLIMIT`（双进程主 64MiB / 副 48MiB，单进程 80MiB）与 `sing-box-mem` 兜底不覆盖策略；14 小时实机压测验证 `memguard` 成功拦截回收 `ath11k` 驱动内存（一次释放约 121MB），整机负载 0.01–0.08、无重启。
- 2026-12-25：`openwrt-passwall-packages` 更新到 `2aa6a1db`（`sing-box 1.14.11`）；`passwall_luci` 因 `kiddin9/openwrt-passwall` 重构改名为 `KWall`（删除了 `luci-app-passwall`），改为使用 `sjnhnp/openwrt-passwall`（`4a254070`，`26.12.13-r414` + 18 项 `fw4/nftables`/安全修复）。
- 2026-12-23：优化版（测试）：`memguard` 加防重入锁/开机 5 分钟宽限/30 秒去抖/`rmmod` 检查/Top RSS 日志/zram 余量判断；`memlog` 默认改写 `/tmp/mem.log` 避免持续写 NAND；`sing-box-mem` 避免重复重建软链接；补 `net.ipv6.conf.default.accept_source_route=0`；`patch-fit.sh`/`verify-image.sh` 清理临时目录且动态校验 crc32/sha1/sha256；工作流增加 `concurrency`、`xxd` 依赖、`sdk/dl` 与 Go 缓存、固定 PassWall commit SHA（支持手动覆盖及 `prerelease` 选项）、改回使用 OpenWrt 25.12.7 官方源 `collectd`、合并单次 SDK 编译并改用临时 `FILES` 目录注入公钥。
- 2026-12-23：最终版，升级到 OpenWrt 25.12.7。修复 uhttpd（LuCI 网页服务）未登录即可 root 执行命令的严重漏洞（CVSS 9.8）及 LuCI 拒绝服务，dnsmasq、odhcpd、busybox（含 WAN 口 udhcpc 崩溃）、hostapd、procd 等多项安全问题；内核 6.12.122、mac80211 6.18.67。第六版的全部配置与优化原样保留；上游 PR #25952 仍未回合 25.12，设备树保留区继续由构建脚本修正。Release 不再标记为预发布。
- 2026-12-19：第六版，watchcat 改为两层——10 分钟 ping 不通先重启 WAN 接口（restart_iface，每 30 秒探测一次），6 小时仍不通再重启路由器（ping_reboot，每 60 秒探测，强制延迟 60 秒）；探测地址从默认的 8.8.8.8 改为 223.5.5.5、119.29.29.29，只走 IPv4（默认 8.8.8.8 在国内常丢包，日志反复出现 Could not reach 8.8.8.8）。由首启脚本写入，替换原有 watchcat 配置（保留配置升级也会替换）。
- 2026-12-19：第五版，修复第四版上机发现的问题——补 kmod-nft-tproxy、kmod-nft-socket（LuCI 报“缺少透明代理组件”、UDP 透明代理不可用）；PassWall 默认关闭“DNS 重定向”（开着时它另起 dnsmasq 劫持全部 53 端口，adblock-fast 规则完全不生效）；adblock-fast 开机预建 755 运行目录（原 700 导致 dnsmasq 报 Permission denied）、开压缩缓存（开机先于代理启动时下载失败）、默认带 anti-AD 列表（仍默认关闭）、补推荐包 gawk/grep/sed/coreutils-sort；删除 SmartDNS；sing-box 只编 utls/quic/wireguard（去掉 acme、clash_api、gvisor、tailscale），经包装脚本带 GOMEMLIMIT=48MiB 启动（经 /tmp/etc/passwall/bin 下的软链接执行，保证 PassWall 故障切换能找到并结束旧进程）；SQM 默认配置改绑实际 WAN 设备（仍默认关闭）；同步加固：SSH 空闲 10 分钟断开、最多试 3 次密码，kptr_restrict、dmesg_restrict、tcp_rfc1337，无线国家码默认 CN（只补空值）。
- 2026-12-18：修复第三版上机发现的问题——默认 LAN 改为 192.168.2.1/24（光猫是 192.168.1.1 时同网段导致客户端无网、dnsmasq 回 REFUSED、NTP 不同步；只在仍是出厂默认地址时改）；内置 memlog 每 10 分钟记录内存到 /root/mem.log（保留 2000 行）；crond 日志级别调到 9，不再把每次任务启动记成 cron.err；补充双分区与故障安全模式说明。
- 2026-12-18：删除 luci-app-nlbwmon、luci-app-mwan3；新增 luci-app-adblock-fast（默认关闭，force_dns=0）；默认 NTP 改为 ntp.aliyun.com、ntp.tencent.com、cn.pool.ntp.org、time.cloudflare.com、time.google.com、time.apple.com、pool.ntp.org。
- 2026-12-18：网络安全加固——SSH 只在 LAN 监听；LuCI 开 rfc1918 过滤；防火墙丢弃无效包、SYN 洪水保护、WAN 入站/转发 DROP、关闭 WAN 回 ping；dnsmasq 重绑定保护；内核拒收 ICMP 重定向和源路由、SYN cookies、宽松 rp_filter（严格模式会误伤 PassWall）。

- 2026-12-18：删除 luci-app-banip、luci-app-irqbalance。

- 2026-12-18：按 MR7350/IPQ60xx 已知硬伤优化：设备树保留内存 85MB→55MB（PR #25952）、memguard 内存守护、关闭数据包引导、zram 192MB、swappiness 90、conntrack 超时下调。

- 2026-12-18：collectd 只编 7 个所需模块（默认全模块会拖进 nut，25.12 上编译失败）。
- 2026-12-18：修复首次构建失败：官方 25.12.6 aarch64 源缺 collectd，改由 SDK 自编（statistics 需要）；补开 zh_Hans 生成 PassWall 中文包。
- 2026-12-18：首版。OpenWrt 25.12.6 + kiddin9 PassWall + 9 个插件，全中文，zram-swap。
