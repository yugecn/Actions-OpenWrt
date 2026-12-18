Linksys MR7350（qualcommax/ipq60xx）测试版固件，基于 OpenWrt 25.12.6 官方 SDK + ImageBuilder。

- 内核、驱动（ath11k、nss-dp、交换芯片）与官方 25.12.6 完全一致，未打 NSS 补丁。
- PassWall：kiddin9/openwrt-passwall（sing-box 内核，nftables 透明代理）。
- 界面默认中文，时区 Asia/Shanghai，LAN 192.168.1.1，root 无密码。
- SmartDNS、adblock-fast 默认关闭，按需开启。
- 默认 NTP：阿里云、腾讯云优先，Cloudflare、Google、Apple、pool.ntp.org 兜底。
- 安全加固：SSH 仅 LAN、WAN 入站静默丢弃、关闭 WAN ping、拒收 ICMP 重定向与源路由。
- 已针对 MR7350 优化：设备树保留内存 85MB→55MB（上游 PR #25952）、memguard 内存守护、关闭数据包引导、zram 192MB。

首刷用 factory.bin（原厂界面），已是 OpenWrt 用 sysupgrade.bin，不要保留旧配置。
