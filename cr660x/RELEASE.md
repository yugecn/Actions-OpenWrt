小米 CR660x 三合一通刷版（同时兼容 CR6606 联通版 / CR6608 移动版 / CR6609 电信版，`ramips/mt7621`），基于 OpenWrt 25.12.7 官方 SDK + ImageBuilder。

- 25.12.7 修复 uhttpd（LuCI）无需登录即可以 root 执行命令的严重漏洞，以及 dnsmasq、odhcpd、busybox、hostapd 等安全问题，建议升级。
- 内核、`mt7915e` 无线驱动与官方 25.12.7 完全一致，不用闭源驱动和 HNAT。
- PassWall：`yugecn/openwrt-passwall`（`32ffc351`，含官方最新修复）+ `openwrt-passwall-packages`（`2aa6a1db`，`sing-box 1.14.11` 内核，nftables 透明代理），已固定 commit SHA。
- 256MB 内存优化：默认关闭 PassWall 智能优选（单 `sing-box` 进程，省下约 45MB 内存；需要时可手动开启），`zram-swap` + `vm.swappiness=80`，conntrack 超时 3600s，`sing-box` 经包装脚本限软上限；`collectd` 改用官方源。
- 界面默认中文，时区 Asia/Shanghai，管理地址 192.168.2.1，root 无密码，WiFi 默认关闭，主机名按硬件自动识别为 `CR6606`/`CR6608`/`CR6609`。
- 插件：PassWall、adblock-fast、statistics、watchcat。adblock-fast 默认关闭，自带 anti-AD 列表；PassWall 已关闭“DNS 重定向”，两者可共存。
- 安全加固：SSH 仅 LAN（空闲 10 分钟断开、最多 3 次密码）、WAN 入站静默丢弃、关闭 WAN ping、拒收 ICMP 重定向与源路由、隐藏内核地址；无线国家码默认 CN。
- watchcat 两层：WAN 10 分钟 ping 不通（223.5.5.5、119.29.29.29）先重启 WAN 接口，6 小时仍不通再重启路由器。
- `/tmp/mem.log` 每 10 分钟记录一次内存（写内存盘避免磨损 NAND 闪存）。

从小米原厂固件刷入用 `squashfs-firmware.bin`（见 README），已是 OpenWrt 用 `squashfs-sysupgrade.bin`（三型号均可直接网页升级，无需强制刷入）。
