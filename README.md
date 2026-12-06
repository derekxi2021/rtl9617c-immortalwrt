# rtl9617c-immortalwrt

基于上游 [crysister/rtl9617c-immortalwrt](https://github.com/crysister/rtl9617c-immortalwrt) 的独立 GitHub Actions 云编译仓库（无需 Fork 上游源码仓库）。

默认面向 **友华 PT1570-H10** 与 **PT1500 系列（如 PT1500-H10 / H01）**，软件与功能配置对齐 **ZWRT** 风格（ImmortalWrt + `luci-theme-design` + `luci-app-cpufreq` + IPTV 组播转单播 + 透明代理 + 常用网络诊断工具）。

---

## 目录结构

```text
.
├── .github/workflows/build.yml   # GitHub Actions 云编译工作流
├── configs/
│   └── common.config             # ZWRT 风格通用软件包与功能配置
├── diy-part1.sh                  # feeds 更新前执行（可添加第三方软件源）
├── diy-part2.sh                  # feeds 安装后执行（修改默认 IP、主机名、主题等）
└── README.md
```

---

## 使用方法

### 1. 推送到你的 GitHub 仓库
在 GitHub 新建一个名为 `rtl9617c-immortalwrt` 的空仓库，然后将本目录推送上去：

```bash
git init
git add .
git commit -m "init: rtl9617c-immortalwrt cloud build"
git branch -M main
git remote add origin https://github.com/<你的用户名>/rtl9617c-immortalwrt.git
git push -u origin main
```

### 2. 触发云编译
1. 打开 GitHub 仓库的 **Actions** 页面，启用 Workflows。
2. 选择 **Build RTL9617C ImmortalWrt** -> **Run workflow**。
3. 可选参数说明：
   * `device_filter`：要编译的机型关键字，默认 `pt1500|pt1570`（一次编出 PT1500 和 PT1570 系列；也可单独填 `pt1570-h10` 或 `all`）。
   * `repo_branch`：上游分支，留空则自动使用 `crysister/rtl9617c-immortalwrt` 的默认分支。
   * `upload_release`：是否同时发布到 GitHub Releases（默认 `true`）。

### 3. 自定义配置
* **增删插件/软件**：编辑 `configs/common.config`。
* **添加第三方 Feed**（如 Passwall / OpenClash）：编辑 `diy-part1.sh`。
* **修改默认网关 IP / 主机名 / 密码 / 默认主题**：编辑 `diy-part2.sh`。

---

## 已对齐 ZWRT 的主要功能与插件

* **UI 与系统**：`luci-theme-design`、中文语言包、`luci-app-cpufreq`、`firewall4` (`nftables`)、`luci-app-ttyd`
* **IPTV 组播**：`omcproxy`、`msd_lite`、`luci-app-udpxy`
* **流控与网络工具**：`luci-app-sqm`、`iperf3`、`ethtool`、`tcpdump`、`curl`、`htop`
* **透明代理**：默认启用 `luci-app-homeproxy`（如需 Passwall / OpenClash 可在 `diy-part1.sh` 和 `configs/common.config` 取消注释切换）
* **RTL9617C 专属补丁**：工作流会自动检测并执行 `./feeds/rtl9617c/apply-luci-patches.sh`
