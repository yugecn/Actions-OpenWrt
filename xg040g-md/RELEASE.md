## Nokia XG-040G-MD (UBI) — 基于 `pbs05/ponwrt`

- **底包**：`pbs05/ponwrt`（ImmortalWrt + Linux 6.18，含 Airoha AN7581 xPON 驱动、`luci-app-pon` 与中文包）
- **目标 Profile**：`nokia_xg-040g-md-ubi`
- **主题**：仅保留 `luci-theme-bootstrap`（已移除 `luci-theme-argon`）
- **预装插件**：PassWall（`yugecn/openwrt-passwall`，精简 `sing-box` 仅保留 `utls`/`quic`/`wireguard`）、`luci-app-wol`、`luci-app-timecontrol`（nftables 上网时间控制）、`luci-app-airoha-npu`（NPU / CPU / PPE 监控与调频）、`luci-app-watchcat`、`zram-swap`
- **默认调优与加固（参考 MR7350）**：默认中文 / `Asia/Shanghai` / 国内优先 NTP、192MB `zram`、`vm.swappiness=80`、`conntrack` 超时 3600s、`/tmp/mem.log` 内存监控（不写闪存）、`sing-box-mem` 包装（默认 `GOMEMLIMIT=64MiB`）、PassWall `dns_redirect=0`、SSH 仅监听 LAN 与防火墙 WAN `DROP` 加固（保留默认 `192.168.1.1/24`）

> **刷机提醒**：刷机前务必使用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份原厂 **`bosa` 与 `ri` 分区**（光猫校准与身份数据），并在刷入后通过 U-Boot Web 或 LuCI `网络 → PON → 配置 → PON board data` 恢复。
> 注意 XG-040G-MD 存在 SkyHigh `S35ML02G300` 与复旦微 `FM25G02B` 两种 SPI NAND，操作前请备好 USB-TTL 以防万一。
