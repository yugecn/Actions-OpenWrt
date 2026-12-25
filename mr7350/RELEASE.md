Linksys MR7350（qualcommax/ipq60xx）优化版固件，基于 OpenWrt 25.12.7 官方 SDK + ImageBuilder。

- 25.12.7 修复 uhttpd（LuCI）无需登录即可以 root 执行命令的严重漏洞，以及 dnsmasq、odhcpd、busybox、hostapd 等安全问题，建议升级。
- 内核、驱动（ath11k、nss-dp、交换芯片）与官方 25.12.7 完全一致，未打 NSS 补丁。
- PassWall：`yugecn/openwrt-passwall`（`a19ed3c5`，fork 自 `sjnhnp/openwrt-passwall`，含 `fw4/nftables` 修复与 512MB 内存分级优化）+ `openwrt-passwall-packages`（`2aa6a1db`，`sing-box 1.14.11` 内核，nftables 透明代理），已固定 commit SHA。
- `collectd` 及其 7 个模块改回使用 OpenWrt 25.12.7 官方源，避免自编包与官方源后续在线装包冲突。
- 界面默认中文，时区 Asia/Shanghai，管理地址 192.168.2.1（避开光猫的 192.168.1.1），root 无密码（首次登录请立即设置密码）。
- adblock-fast 默认关闭，自带 anti-AD 列表，开启即用；PassWall 已关闭“DNS 重定向”，两者可共存。SQM 默认关闭（PPPoE 拨号启用时请改绑 `pppoe-wan`）。
- sing-box 只编 utls/quic/wireguard，经 `/usr/bin/sing-box-mem` 带 GOMEMLIMIT=48MiB 启动；不要在 PassWall 界面在线更新 sing-box（overlay 空间不够）。
- 默认 NTP：阿里云、腾讯云优先，Cloudflare、Google、Apple、pool.ntp.org 兜底。
- 安全加固：SSH 仅 LAN（空闲 10 分钟断开、最多试 3 次）、WAN 入站静默丢弃、关闭 WAN ping、拒收 ICMP 重定向与源路由（含 IPv6 default），无线国家码 CN。
- watchcat 两层：WAN 10 分钟 ping 不通（223.5.5.5、119.29.29.29）先重启 WAN 接口，6 小时仍不通再重启路由器。
- `/tmp/mem.log`（内存盘）每 10 分钟记录一次内存与连接数，避免持续写 NAND 闪存。
- 已针对 MR7350 优化：设备树保留内存 85MB→55MB（上游 PR #25952）、加固版 `memguard`（防重入锁、开机 5 分钟宽限、30 秒去抖、`rmmod` 检查、Top RSS 日志、兼顾 SwapFree 判断重启）、关闭数据包引导、zram 192MB。

首刷用 factory.bin（原厂界面），已是 OpenWrt 用 sysupgrade.bin，不要保留旧配置。

MR7350 为双分区，反复断电或启动失败会切回另一分区的旧固件，可用 `fw_printenv | grep boot_part` 确认。
