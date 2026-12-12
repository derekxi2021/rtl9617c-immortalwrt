# 友华 PT1500 / PT1570 系列免拆刷机教程

> **版权与合规声明**
>
> 本教程为基于公开社区资料整理的原创操作说明，仅用于个人学习与设备研究，刷机存在一定风险，操作前请务必做好原厂完整备份。
>
> 刷机所需的底层工具与引导程序均归原作者 **`lyq1996`** 所有。仓库 `tools/` 下为其官方 Releases 的**原样转存**（未作任何修改），按其原始授权分发；也可通过仓库自带的 `scripts/download-flash-tools.sh` 从原作者 Releases 直接获取最新版本。

---

## 一、适用机型与前置核对

| 机型 | 开源固件支持状态 | OpenWrt Profile（编译用） | U-Boot 包名（迁移工具用） |
| :--- | :--- | :--- | :--- |
| **友华 PT1500-H10**（含电信 CT 版） | ✅ 完整支持（含 FXS 电话口） | `youhua_pt1500_h10_2p5g` | `youhua-pt1500-h10-ct-2p5g` |
| **友华 PT1500-H01** | ✅ 完整支持（无 FXS 硬件） | `youhua_pt1500_h01_2p5g` | 无独立运营商包 |
| **友华 PT1570-H10-CU**（联通版） | ✅ 支持（2.5G / Wi-Fi 6 / USB 3.0） | `youhua_pt1570_h10_cu_2p5g` | `youhua-pt1570-h10-cu-2p5g` |
| **友华 PT1570-H10-CT**（电信版） | ⚠️ 三件套已支持；ImmortalWrt DTS 待上游补充 | 暂无（等上游） | `youhua-pt1570-h10-ct-2p5g` |
| **友华 PT1570-R10**（4GE） | ✅ 支持 | `youhua_pt1570_r10_4ge` | `youhua-pt1570-r10-cu-4ge` |

### ⚠️ 两套名字不要混用

同一台机器会有两个名字，分别属于不同层面：

| | Profile 名（下划线） | U-Boot 包名（连字符，带 ct/cu） |
| :--- | :--- | :--- |
| 例子 | `youhua_pt1500_h10_2p5g` | `youhua-pt1500-h10-ct-2p5g` |
| 是什么 | OpenWrt 设备定义：决定 DTS、`DEVICE_PACKAGES`、生成哪个镜像 | 原厂/引导程序包：BL2/BL31/BL33，刷进 mtd0 |
| 用在哪 | 编译选型、刷 `*-sysupgrade.itb` | 免拆迁移工具里刷 U-Boot |
| 有无运营商后缀 | **没有**（硬件一致，共用一个 DTS） | **有**（`ct`=电信、`cu`=联通，原厂固件不同） |

* **PT1500-H10-CT（电信版）在编译时就用 `youhua_pt1500_h10_2p5g`**，与通用版是同一台硬件、同一份 DTS；`ct` 只影响你用哪个 U-Boot 包。
* **PT1500 系列没有 CU（联通）版**；`cu` 属于 **PT1570-H10-CU** 联通版，不要和 PT1500 混为一谈。
* PT1570 的 CT 与 CU 是**两个不同机型**（不同 DTS）：CU 已支持，CT 仍待上游补充。
* 刷好开源固件后 `/proc/device-tree/model` 显示 `Youhua PT1500-H10 2.5G`（不带 CT），属正常现象。

* **上行光口提醒**：RTL9617C 系列机型的板载光器件仅支持 **XG-PON** 与 **10G-EPON（非对称）**，不支持老式 GPON。

---

## 二、准备工具与固件

你可以运行本仓库提供的辅助脚本（直接从 `lyq1996` 官方 Releases 拉取到本机 `tools/` 目录）：

```bash
chmod +x scripts/download-flash-tools.sh
./scripts/download-flash-tools.sh
```

或者手动从以下原作者官方仓库下载：
1. **免拆迁移工具**：[`lyq1996/rtl9617c-migration-tools`](https://github.com/lyq1996/rtl9617c-migration-tools/releases)
2. **定制 U-Boot 引导**：[`lyq1996/rtl9617c-uboot`](https://github.com/lyq1996/rtl9617c-uboot/releases)
3. **Factory 校准组装工具**：[`lyq1996/rtl9617c-factory`](https://github.com/lyq1996/rtl9617c-factory)
4. **ImmortalWrt 固件**：从本仓库的 [Releases](../../releases) 下载对应机型的 `*-sysupgrade.itb`（或 `*-recovery.itb`）。

---

## 三、免拆机刷机步骤

### 第 1 步：开启原厂 Telnet / SSH 并运行迁移工具
1. 电脑网线直连光猫的**普通千兆网口**（**不要插 2.5G 口**）。
2. 通过原厂后台/开发者页面开启 Telnet 或 SSH 后，将 `rtl9617c-migration-tools` 上传至光猫 `/tmp` 目录。
3. 在光猫终端执行：
   ```sh
   chmod +x /tmp/rtl9617c-migration-tools
   /tmp/rtl9617c-migration-tools
   ```

### 第 2 步：网页备份原厂分区并刷入 U-Boot
1. 浏览器访问 **`http://<光猫当前IP>:3333/`**。
2. 页面会根据原厂 `mtd0` 中 FIP 的 SHA-256 自动识别机型。
3. **先下载所有需要保留的原厂物理分区备份**，妥善保存到电脑。
4. 选择对应硬件版本的 **`u-boot.bin`** 上传刷入（工具会校验上传镜像的 BL2 / BL31 与本机 `mtd0` 逐字节一致后才写入）。
5. 看到类似如下输出即表示写入成功：
   `Both FIP slots rewritten in /dev/mtd0 ... readback verified`

### 第 3 步：组装本机 `factory` 镜像
* 按照 [`lyq1996/rtl9617c-factory`](https://github.com/lyq1996/rtl9617c-factory) 的说明，使用第 2 步备份的原厂分区生成包含本机 MAC、PON SN、Wi-Fi 与 BOSA 光校准数据的 `factory` 镜像。

### 第 4 步：进入 U-Boot Web 恢复界面刷机
1. 电脑网线继续插在**千兆口**，将电脑网卡固定 IP 设为 `192.168.0.2`（掩码 `255.255.255.0`）。
2. 给光猫断电重启，**按住 `Reset` 键不放**，直到 LED 变成**流水灯**状态后松手。
3. 浏览器打开 **`http://192.168.0.1/`** 进入 U-Boot Web 后台：
   * 建议先做一次**整机备份**；
   * 按页面提示依次刷入 **`factory` 镜像** 与本仓库编译好的 **`.itb` 固件**。

### 第 5 步：进入系统
* 重启完成后，将电脑改回自动获取 IP（DHCP），访问 **`http://192.168.1.1`**（用户名 `root`，默认无密码）即可进入 ImmortalWrt 配置 PON 认证与插件。

---

## 四、致谢与出处

* 底层适配与刷机三件套：[`lyq1996`](https://github.com/lyq1996)（`rtl9617c-openwrt`、`rtl9617c-migration-tools`、`rtl9617c-uboot`、`rtl9617c-factory`）
* ImmortalWrt 源码与硬件包维护：[`crysister`](https://github.com/crysister)（`rtl9617c-immortalwrt`、`rtl9617c-packages`）
* 云编译插件与配置参考：[`derekxi2021/ponwrt`](https://github.com/derekxi2021/ponwrt)（`jzhou-release`）
* 社区交流与实测讨论：[恩山无线论坛](https://www.right.com.cn/forum/)
