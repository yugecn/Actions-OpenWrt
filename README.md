# Actions-OpenWrt

基于 **OpenWrt 25.12.7** 官方 SDK 与 ImageBuilder 的自用固件自动构建仓库（GitHub Actions）。

## 维护机型

| 机型 | 架构 / Target | 工作流 | 详细文档 |
|---|---|---|---|
| **Linksys MR7350** | `qualcommax/ipq60xx` (ARM64, 512MB RAM) | [.github/workflows/mr7350.yml](.github/workflows/mr7350.yml) | [mr7350/README.md](mr7350/README.md) |
| **小米 CR660x**（CR6606 / CR6608 / CR6609 三合一通刷） | `ramips/mt7621` (MIPS, 256MB RAM) | [.github/workflows/cr660x.yml](.github/workflows/cr660x.yml) | [cr660x/README.md](cr660x/README.md) |
| **Nokia XG-040G-MD (UBI)**（基于 `pbs05/ponwrt`） | `airoha/an7581` (ARM64, 512MB RAM, XG-PON) | [.github/workflows/xg040g-md.yml](.github/workflows/xg040g-md.yml) | [xg040g-md/README.md](xg040g-md/README.md) |

## 核心特性

- **原生稳定底包**：MR7350 / CR660x 完全采用 OpenWrt 25.12.7 官方内核与开源无线驱动（`ath11k` / `mt7915e`）；XG-040G-MD 基于 `pbs05/ponwrt`（Linux 6.18 LTS + Airoha AN7581 xPON 驱动，仅保留 `bootstrap` 主题），针对移动宽带与 AN7581 合入交换机 `port@6` `asym-pause`（`#159`）、华为 Combo OLT（`#21`）与 `pon0 gro off`。
- **PassWall（sing-box 内核 + nftables）**：使用自维护分支 [`yugecn/openwrt-passwall`](https://github.com/yugecn/openwrt-passwall) 与 `openwrt-passwall-packages`（固定 commit SHA 构建；MR7350 / CR660x 精简 `sing-box` 仅保留 `utls`/`quic`/`wireguard`，XG-040G-MD 使用原版完整 `sing-box` 不精简），同时提供独立 `.apk` 更新包发布。
- **实用插件与监控**：
  - MR7350 / CR660x 内置 `adblock-fast`（默认关闭，与 PassWall 关闭 DNS 重定向后共存；自带 `anti-AD` 列表且支持 GitHub 原源 → jsDelivr CDN → `anti-ad.net` 三级自动回落）、`luci-app-statistics`（官方源 `collectd`）、`watchcat` 两层断网自愈；
  - XG-040G-MD 内置 `luci-app-pon`、`luci-app-adblock-fast`（默认关闭，自带 `anti-AD` 三级自动回落）、`luci-app-wol`、`luci-app-airoha-npu`（NPU/PPE 硬件卸载看板）与 `watchcat`（默认禁用自启防桥接/配网误重启）。
- **低内存与闪存寿命优化**：
  - 启用 `zram-swap`、调优 `vm.swappiness` 与 `nf_conntrack` 超时；
  - `sing-box` 经包装脚本设置 `GOMEMLIMIT` 软上限（MR7350 双进程 64MiB/48MiB，CR660x 默认单进程省 ~45MB 内存，XG-040G-MD 64MiB）；
  - 内存监控日志默认写入 `/tmp/mem.log`（内存盘），避免持续擦写 NAND 闪存；
  - MR7350 修正设备树保留内存（85MB → 55MB）并配备 `memguard` 定时守护回收 `ath11k` 驱动内存。
- **开箱即用与安全加固**：默认中文界面、`Asia/Shanghai` 时区、国内优先 NTP、清除无用 IPv6 ULA 私有前缀（防二级路由/无 IPv6 线路假 IPv6 卡顿，保留公网 IPv6 PD）、SSH 仅监听 LAN 并限制空闲超时与密码重试、WAN 入站丢弃与禁 ping（MR7350 / CR660x 默认管理地址 `192.168.2.1`、无线国家码 `CN` 与 5G 80MHz / 2.4G 20MHz 稳态频宽；XG-040G-MD 保留 `192.168.1.1` 与 HTTPS 管理）。

## 下载与构建

- **固件下载**：前往本仓库 [Releases](../../releases) 下载对应机型的 `sysupgrade.bin` / `sysupgrade.itb`（升级）或 `factory.bin` / `firmware.bin`（首次刷入）。
- **独立 PassWall APK**：前往 [`yugecn/openwrt-passwall` Releases](https://github.com/yugecn/openwrt-passwall/releases) 获取单独的 `.apk` 包。
- **手动触发构建**：在 Actions 页面选择对应工作流，支持勾选是否标记为 `prerelease` 测试版，以及可选覆盖上游 commit SHA。
- **上游更新提醒**：[.github/workflows/check-updates.yml](.github/workflows/check-updates.yml) 每周一自动检测 OpenWrt 25.12.x、PassWall（含 `sing-box`）与 `luci-app-airoha-npu` 上游更新并提 PR 同步至三台机型（同时在 PR 中提示 `ponwrt` / `openwrt-pon-userspace` 底包动态），人工审核合入后按需构建。

## License

基于 [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)（[MIT License](LICENSE)）。
