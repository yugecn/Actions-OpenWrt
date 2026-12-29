## Nokia XG-040G-MD (UBI) — 基于 `pbs05/ponwrt`

- **底包**：`pbs05/ponwrt`（ImmortalWrt + Linux 6.18，含 Airoha AN7581 xPON 驱动、`luci-app-pon` 与中文包）
- **目标 Profile**：`nokia_xg-040g-md-ubi`（完整内置 EN8811H 2.5G PHY + 固件、EN7572 光前端、USB 3.0 + 供电控制器与常用文件系统）
- **主题**：仅保留 `luci-theme-bootstrap`（已移除 `luci-theme-argon`）
- **预装插件**：PassWall（`yugecn/openwrt-passwall`，搭配原版完整 `sing-box` 不精简）、`luci-app-adblock-fast`（默认关闭，自带 `anti-AD` 官方源与压缩缓存，与 PassWall 共存）、`luci-app-wol`、`luci-app-airoha-npu`（NPU / CPU / PPE 监控与调频）、`luci-app-watchcat`（默认禁用自启，路由拨号正常后按需开启）、`zram-swap`
- **针对移动宽带与 AN7581 稳定性/性能修补**：
  - 修复 `an7581.dtsi` 交换机 `port@6` TX 流控问题（`pause` → `asym-pause`，解决百兆口跑满拖卡 2.5G 口，`pbs05/ponwrt#159`）
  - 合入华为 Combo PON OLT 兼容补丁（`pbs05/openwrt-pon-userspace#21`，ME 332 双向认证 / ANI-G Test / PM MEs / ONU-G Reboot）
  - 合入 EN7572 空 A0 校准区保护补丁（`pbs05/openwrt-pon-drivers#7`，单槽校准板跨模式自动借用已校准槽位，防止激光器过驱）
  - 内核开启 ARM64 NEON 位切片 AES 加速（`CRYPTO_AES_ARM64_BS` / `NEON_BLK`）并禁用 `eip93`，提升无 AES-CE 指令的 AN7581 加解密效率
  - 开机脚本 + 热插拔自动关闭 `pon0` GRO（`ethtool -K pon0 gro off`），避免 PPPoE IPv6 卡顿
- **默认调优与光猫专项安全加固（参考 MR7350）**：默认中文 / `Asia/Shanghai` / 国内优先 NTP、192MB `zram`、`vm.swappiness=80`、`conntrack` 超时 3600s、`/tmp/mem.log` 内存监控（不写闪存）、`sing-box-mem` 包装（默认 `GOMEMLIMIT=64MiB`）、PassWall `dns_redirect=0`、SSH 仅监听 LAN、`ttylogin=1` 串口鉴权；**LuCI 启用 `luci-ssl-openssl` 自签名 HTTPS 且仅绑定管理 IP `192.168.1.1`（80 自动跳 443）**；防火墙 WAN `DROP` + `mtu_fix=1` + IPv4/IPv6 双栈禁 Ping + 关闭 `IPSec`/`ISAKMP`/`IGMP`/`MLD` + 出站封堵 SMB(`135-139,445`)/SMTP(`25`) + 预置 `iot` 隔离区域与单端口 IPv6 限速模板（默认禁用）

> **刷机与使用提醒**：
> 1. 刷机前务必使用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份原厂 **`bosa` 与 `ri` 分区**（光猫校准与身份数据），并在刷入后通过 U-Boot Web 或 LuCI `网络 → PON → 配置 → PON board data` 恢复。
> 2. 注意 XG-040G-MD 存在 SkyHigh `S35ML02G300` 与复旦微 `FM25G02B` 两种 SPI NAND，操作前请备好 USB-TTL。
> 3. 若断电冷启动偶发 2.5G `lan1` 有链路但无收包（EN8811H 已知现象），执行 `ip link set lan1 down && ip link set lan1 up` 即可恢复。
> 4. 开启 PassWall 时不建议同时叠加 FullCone NAT 与硬件流卸载；可在 `luci-app-airoha-npu` 面板查看 PPE 卸载状态。
