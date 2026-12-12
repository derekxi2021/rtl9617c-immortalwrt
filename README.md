# rtl9617c-immortalwrt

基于上游 [crysister/rtl9617c-immortalwrt](https://github.com/crysister/rtl9617c-immortalwrt) 的独立 GitHub Actions 云编译仓库（无需 Fork 上游源码仓库）。

默认面向 **友华 PT1570-H10** 与 **PT1500 系列（如 PT1500-H10 / H01）**，软件、内核网络特性与插件配置已对齐 [derekxi2021/ponwrt](https://github.com/derekxi2021/ponwrt)（`jzhou-release.yml`）。

---

## 目录结构

```text
.
├── .github/workflows/build.yml   # GitHub Actions 云编译工作流
├── configs/
│   └── common.config             # 对齐 jzhou-release 的通用功能与插件配置
├── docs/
│   └── FLASHING.md               # PT1500 / PT1570 免拆刷机教程（含出处与合规声明）
├── scripts/
│   └── download-flash-tools.sh   # 从 lyq1996 官方 Releases 拉取刷机工具的辅助脚本
├── diy-part1.sh                  # feeds 更新前：注入 passwall2 / passwall_packages 源
├── diy-part2.sh                  # feeds 安装后：去遮挡、sing-box 内存保护、temp-status、Argon 主题
└── README.md
```

---

## 已对齐 `derekxi2021/ponwrt` 的功能与插件

* **科学上网**：`luci-app-passwall2`（含 Haproxy / SSR / SingBox）+ `xray-core` + `sing-box` + `passwall_packages` 版 `v2ray-geodata`（自动去除 `luci` / `packages` feed 的旧版遮挡）
* **主题与界面**：`luci-theme-argon` + `luci-app-argon-config` + 完整中文包
* **内核网络与加速**：`kmod-nf-flow`、`kmod-nft-offload`、`kmod-nft-tproxy`、`kmod-nft-bridge`、`kmod-nf-conntrack-bridge`、`kmod-tun`、`kmod-sched-cake`、`kmod-tcp-bbr`、`ccache`
* **系统与工具**：`luci-app-temp-status`（温度监控）、`luci-app-ramfree`、`luci-app-autoreboot`、`luci-app-ttyd`、`luci-app-upnp`（`miniupnpd-nftables`）、`luci-app-vlmcsd`、`luci-app-wol`
* **组网与 DDNS**：`kmod-wireguard` + `wireguard-tools` + `luci-proto-wireguard`、`luci-app-tailscale`、`luci-app-ddns`
* **存储共享**：`luci-app-diskman`（含 btrfs/lsblk）、`luci-app-ksmbd`、`luci-app-rclone`（含 webui/ng）

---

## 触发云编译

1. 打开 GitHub 仓库的 **Actions** 页面，启用 Workflows。
2. 选择 **Build RTL9617C ImmortalWrt** -> **Run workflow**。
3. 可选参数说明：
   * `device_filter`：要编译的机型关键字，默认 `pt1500|pt1570`（一次编出 PT1500 和 PT1570 系列；也可单独填 `pt1570-h10` 或 `all`）。
   * `repo_branch`：上游分支，留空则自动使用 `crysister/rtl9617c-immortalwrt` 的默认分支。
   * `upload_release`：是否同时发布到 GitHub Releases（默认 `true`）。

---

## 刷机教程与工具

请查看 **[docs/FLASHING.md](docs/FLASHING.md)**（支持 PT1500-H10 / H01、PT1570-H10-CU / R10）。

| 机型 | 编译用 Profile | U-Boot 包名 |
| :--- | :--- | :--- |
| PT1500-H10（含电信 CT 版） | `youhua_pt1500_h10_2p5g` | `youhua-pt1500-h10-ct-2p5g` |
| PT1500-H01 | `youhua_pt1500_h01_2p5g` | 无独立运营商包 |
| PT1570-H10-CU（联通） | `youhua_pt1570_h10_cu_2p5g` | `youhua-pt1570-h10-cu-2p5g` |
| PT1570-R10（4GE） | `youhua_pt1570_r10_4ge` | `youhua-pt1570-r10-cu-4ge` |

> 注意：**`ct` / `cu` 只出现在 U-Boot 包名里**（区分原厂运营商固件）。OpenWrt 的 Profile 名不带运营商后缀——同一硬件共用一份 DTS，所以 PT1500-H10-CT 编译时就是选 `youhua_pt1500_h10_2p5g`。PT1500 系列没有 CU 版，`cu` 是 PT1570 的联通版。

* `tools/` 下的 U-Boot / factory 工具为从原作者 [`lyq1996`](https://github.com/lyq1996) 官方仓库**原样转存**的第三方二进制，按其原始授权分发，仅用于刷机便利，本仓库不对其做任何修改。
* 也可通过 `./scripts/download-flash-tools.sh` 直接从原作者 Releases 拉取最新三件套。

---

## 许可证

本仓库与上游保持一致的授权方式：

* **SPDX-License-Identifier: GPL-2.0-only** —— 完整文本见 [COPYING](COPYING) 与 [LICENSES/GPL-2.0](LICENSES/GPL-2.0)
* 与上游 [`crysister/rtl9617c-immortalwrt`](https://github.com/crysister/rtl9617c-immortalwrt)（ImmortalWrt）采用相同的 GPL-2.0-only 授权
* `tools/` 下的第三方二进制版权归原作者，按其原始许可证分发；编译产出的固件另受所包含各软件包许可证约束

---

## 致谢与出处

* 上游源码与硬件驱动：[`crysister/rtl9617c-immortalwrt`](https://github.com/crysister/rtl9617c-immortalwrt)、[`crysister/rtl9617c-packages`](https://github.com/crysister/rtl9617c-packages)
* 底层架构与刷机三件套：[`lyq1996`](https://github.com/lyq1996)（`rtl9617c-openwrt`、`rtl9617c-migration-tools`、`rtl9617c-uboot`、`rtl9617c-factory`）
* 云编译插件与配置参考：[`derekxi2021/ponwrt`](https://github.com/derekxi2021/ponwrt)
