## Nokia XG-040G-MD (UBI) — 基于 `pbs05/ponwrt`

- **底包**：`pbs05/ponwrt`（ImmortalWrt + Linux 6.18，含 Airoha AN7581 xPON 驱动、`luci-app-pon` 与中文包）
- **目标 Profile**：`nokia_xg-040g-md-ubi`
- **主题**：仅保留 `luci-theme-bootstrap`（已移除 `luci-theme-argon`）
- **预装插件**：PassWall（`yugecn/openwrt-passwall`，精简 `sing-box` 仅保留 `utls`/`quic`/`wireguard`）、`luci-app-wol`、`luci-app-timecontrol`（nftables 上网时间控制）

> **刷机提醒**：刷机前务必使用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份原厂 **`bosa` 与 `ri` 分区**（光猫校准与身份数据），并在刷入后通过 U-Boot Web 或 LuCI `网络 → PON → 配置 → PON board data` 恢复。
> 注意 XG-040G-MD 存在 SkyHigh `S35ML02G300` 与复旦微 `FM25G02B` 两种 SPI NAND，操作前请备好 USB-TTL 以防万一。
