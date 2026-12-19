小米 CR660x（CR6606 联通版 / CR6608 移动版 / CR6609 电信版，ramips/mt7621）测试版固件，三个型号各一套镜像，按型号选文件名，基于 OpenWrt 25.12.6 官方 SDK + ImageBuilder。

- 内核、mt7915e 无线驱动与官方 25.12.6 完全一致，不用闭源驱动和 HNAT。
- PassWall：kiddin9/openwrt-passwall（sing-box 内核，nftables 透明代理）。
- 界面默认中文，时区 Asia/Shanghai，管理地址 192.168.2.1，root 无密码，WiFi 默认关闭。
- 插件：PassWall、adblock-fast、statistics、watchcat（无 SQM、advanced-reboot、SmartDNS）。adblock-fast 默认关闭，自带 anti-AD 列表，开启即用；PassWall 已关闭“DNS 重定向”，两者可共存。
- sing-box 只编 utls/quic/wireguard，GOMEMLIMIT=48MiB；不要在 PassWall 界面在线更新 sing-box。
- 默认 NTP：阿里云、腾讯云优先，Cloudflare、Google、Apple、pool.ntp.org 兜底。
- 安全加固：SSH 仅 LAN（空闲 10 分钟断开、最多 3 次密码）、WAN 入站静默丢弃、关闭 WAN ping、拒收 ICMP 重定向与源路由、隐藏内核地址；无线国家码默认 CN。
- watchcat 两层：WAN 10 分钟 ping 不通（223.5.5.5、119.29.29.29）先重启 WAN 接口，6 小时仍不通再重启路由器。
- /root/mem.log 每 10 分钟记录一次内存。

从小米原厂固件刷入用 squashfs-firmware.bin（见 README），已是 OpenWrt 用 sysupgrade.bin，不要保留旧配置。
