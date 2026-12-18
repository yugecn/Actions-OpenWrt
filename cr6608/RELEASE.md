小米 CR6608（ramips/mt7621）测试版固件，基于 OpenWrt 25.12.6 官方 SDK + ImageBuilder。

- 内核、mt7915e 无线驱动与官方 25.12.6 完全一致，不用闭源驱动和 HNAT。
- PassWall：kiddin9/openwrt-passwall（sing-box 内核，nftables 透明代理）。
- 界面默认中文，时区 Asia/Shanghai，管理地址 192.168.2.1，root 无密码，WiFi 默认关闭。
- SmartDNS、adblock-fast 默认关闭，按需开启。
- 默认 NTP：阿里云、腾讯云优先，Cloudflare、Google、Apple、pool.ntp.org 兜底。
- 安全加固：SSH 仅 LAN、WAN 入站静默丢弃、关闭 WAN ping、拒收 ICMP 重定向与源路由。
- /root/mem.log 每 10 分钟记录一次内存。

从小米原厂固件刷入用 squashfs-firmware.bin（见 README），已是 OpenWrt 用 sysupgrade.bin，不要保留旧配置。
