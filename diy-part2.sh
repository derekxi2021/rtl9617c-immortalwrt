#!/bin/bash
#===============================================================================
# Description: Diy script 2 (After Update & Install feeds)
# 对齐 derekxi2021/ponwrt (diy.sh) 的去遮挡、编译优化与插件集成
#===============================================================================
set -euo pipefail

say() { echo ">>> $*"; }
warn() { echo ">>> [警告] $*"; }

# 1. 删掉 luci feed 自带的旧版 passwall2 / passwall，防止遮挡 passwall2 feed
say "Removing shadowed passwall copies from luci feed..."
rm -rf feeds/luci/applications/luci-app-passwall2 feeds/luci/applications/luci-app-passwall
rm -rf package/feeds/luci/luci-app-passwall2 package/feeds/luci/luci-app-passwall

# 2. 删掉 packages feed 的旧 xray-core / sing-box / v2ray-geodata，让 passwall_packages 版透出来
say "Removing shadowed xray-core, sing-box, v2ray-geodata from packages feed..."
rm -rf feeds/packages/net/xray-core package/feeds/packages/xray-core
rm -rf feeds/packages/net/sing-box package/feeds/packages/sing-box
rm -rf feeds/packages/net/v2ray-geodata package/feeds/packages/v2ray-geodata

# 重装 passwall2 与 passwall_packages 确保软链接指向新版
./scripts/feeds install -a -p passwall_packages
./scripts/feeds install -a -p passwall2

# 再次清理可能复活的旧副本
rm -rf package/feeds/luci/luci-app-passwall2 package/feeds/luci/luci-app-passwall
rm -rf package/feeds/packages/xray-core package/feeds/packages/sing-box package/feeds/packages/v2ray-geodata

# 3. sing-box Go 编译内存保护（防止 GitHub Actions 容器 OOM）
SB_MK="feeds/passwall_packages/sing-box/Makefile"
if [ -f "$SB_MK" ]; then
  sed -i 's/PKG_BUILD_PARALLEL:=1/PKG_BUILD_PARALLEL:=0/' "$SB_MK"
  sed -i 's/^GO_PKG_BUILD_VARS :=/GO_PKG_BUILD_VARS := GOGC=50 /' "$SB_MK" 2>/dev/null || true
  say "sing-box Makefile patched (GOGC=50)."
fi

# 4. 集成温度监控插件 luci-app-temp-status
say "Cloning luci-app-temp-status..."
if [ ! -d "package/luci-app-temp-status" ]; then
  git clone --depth 1 https://github.com/gSpotx2f/luci-app-temp-status.git package/luci-app-temp-status
fi

# 5. 默认主题设为 Argon（对齐 ponwrt an7581.config）
if [ -d feeds/luci/themes/luci-theme-argon ] || [ -d package/feeds/luci/luci-theme-argon ]; then
  sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true
  sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci-light/Makefile 2>/dev/null || true
fi

# 6. 在概览「系统」卡片第一屏自动显示所有可用温度（CPU + 按硬件自动识别 Wi-Fi 等传感器）
SYS_JS="feeds/luci/modules/luci-mod-status/htdocs/luci-static/resources/view/status/include/10_system.js"
if [ -f "$SYS_JS" ] && ! grep -q "luci.temp-status" "$SYS_JS"; then
  python3 - "$SYS_JS" << 'PYEOF'
import sys
p = sys.argv[1]
s = open(p, "r", encoding="utf-8").read()
s = s.replace("var callTempInfo = rpc.declare({", "const callTempStatus = rpc.declare({ object: 'luci.temp-status', method: 'getTempStatus' });\nvar callTempInfo = rpc.declare({", 1)
s = s.replace("uci.load('system')", "uci.load('system'), L.resolveDefault(callTempStatus(), {})", 1)
temp_logic = """const _parts = [];
		if (data[9] && typeof data[9] === 'object') {
			Object.keys(data[9]).sort().forEach(function(k) {
				const list = data[9][k];
				if (!Array.isArray(list)) return;
				list.forEach(function(item) {
					if (!item || !Array.isArray(item.sources) || !item.sources.length) return;
					const raw = item.sources[0].temp;
					if (raw == null) return;
					const name = (item.title === 'cpu-thermal') ? 'CPU' : (item.title || item.item || 'Sensor');
					_parts.push(name + ': ' + (Number(raw) / 1000).toFixed(1) + '°C');
				});
			});
		}
		const _t = tempinfo.tempinfo || _parts.join(', ');
		if (_t) {"""
s = s.replace("if (tempinfo.tempinfo) {", temp_logic, 1)
s = s.replace("fields.splice(7, 0, tempinfo.tempinfo);", "fields.splice(7, 0, _t);", 1)
open(p, "w", encoding="utf-8").write(s)
PYEOF
  say "Patched 10_system.js for overview multi-sensor temperature."
fi

# 7. 修复上游 target/linux/rtl9617c/image/Makefile 中 apk 包名不匹配问题
# （immortalwrt/packages 中实际包名为 mtr-nojson 和 conntrack，而非 mtr / conntrack-tools）
IMG_MK="target/linux/rtl9617c/image/Makefile"
if [ -f "$IMG_MK" ]; then
  sed -i 's/ mtr / mtr-nojson /g; s/ conntrack-tools/ conntrack/g' "$IMG_MK"
  say "Patched rtl9617c image/Makefile (mtr-nojson, conntrack)."
fi

# 8. 把 FXS 的 LuCI 界面挂到「FXS 机型」的 DEVICE_PACKAGES 上
#    上游 RTL9617C_FXS_PACKAGES 只含 audio-support / kmod-rtl9617c-fxs / rtl9617c-fxs-tools，
#    不含 LuCI 界面；而界面包在 .config 里只是 =m（只编译）。
#    追加到该列表后，per-device rootfs 只会把它装进 FXS 机型，
#    PT1500-H01 等无 FXS 的机型不会带上。
if [ -f "$IMG_MK" ] && ! grep -q "luci-app-rtl9617c-fxs" "$IMG_MK"; then
  python3 - "$IMG_MK" << 'PYEOF'
import sys

path = sys.argv[1]
src = open(path, encoding="utf-8").read()
add = "RTL9617C_FXS_PACKAGES += luci-app-rtl9617c-fxs luci-i18n-rtl9617c-fxs-zh-cn\n"
marker = "$(eval $(call BuildImage))"

# 必须插在 BuildImage 之前：DEVICE_PACKAGES 在 BuildImage 展开时就已经定型
if marker in src:
    src = src.replace(marker, add + marker, 1)
else:
    src = src.rstrip("\n") + "\n" + add
open(path, "w", encoding="utf-8").write(src)
PYEOF
  say "Patched rtl9617c image/Makefile (FXS LuCI app into RTL9617C_FXS_PACKAGES)."
fi

# 9. 默认主机名与时区
sed -i "s/hostname='ImmortalWrt'/hostname='RTL9617C-Router'/g" package/base-files/files/bin/config_generate
sed -i "s/hostname='OpenWrt'/hostname='RTL9617C-Router'/g" package/base-files/files/bin/config_generate
sed -i "s/timezone='UTC'/timezone='CST-8'/g" package/base-files/files/bin/config_generate
sed -i "s/zonename='UTC'/zonename='Asia\/Shanghai'/g" package/base-files/files/bin/config_generate

# 如需修改默认网关 IP，取消下行注释：
# sed -i 's/192.168.1.1/192.168.6.1/g' package/base-files/files/bin/config_generate

# 10. 自动注入 PT1570-H10-CT (电信版) 设备树与编译 Profile 支持
DTS_DIR="target/linux/rtl9617c/dts"
IMG_MK="target/linux/rtl9617c/image/Makefile"

if [ -d "$DTS_DIR" ]; then
  cat << 'EOF_DTS' > "$DTS_DIR/rtl9617c-pt1570-h10-ct-2p5g.dts"
// SPDX-License-Identifier: GPL-2.0-only
/*
 * Youhua PT1570-H10-CT 2.5G (RTL9617C, China Telecom retail unit).
 */
/dts-v1/;
#include "rtl9617c-pt1500.dtsi"
/ {
	compatible = "youhua,pt1570-h10-ct-2p5g", "realtek,rtl9617c";
	model = "Youhua PT1570-H10-CT 2.5G";
};
EOF_DTS
  say "Injected rtl9617c-pt1570-h10-ct-2p5g.dts."
fi

if [ -f "$IMG_MK" ]; then
  # 检查是否已经包含目标定义
  if ! grep -q "youhua_pt1570_h10_ct_2p5g" "$IMG_MK"; then
    python3 - "$IMG_MK" << 'PYEOF'
import sys
img_mk = sys.argv[1]
with open(img_mk, "r", encoding="utf-8") as f:
    content = f.read()

ct_def = """
define Device/youhua_pt1570_h10_ct_2p5g
  DEVICE_TITLE := Youhua PT1570-H10-CT 2.5G
  SUPPORTED_DEVICES := youhua,pt1570-h10-ct-2p5g
  DEVICE_DTS := rtl9617c-pt1570-h10-ct-2p5g
  DEVICE_PACKAGES := kmod-rtl8852ce kmod-rtl8192xbe wpad-basic-mbedtls $(RTL9617C_FXS_PACKAGES)
endef
TARGET_DEVICES += youhua_pt1570_h10_ct_2p5g
"""

if "define Device/youhua_pt1570_h10_cu_2p5g" in content:
    content = content.replace("define Device/youhua_pt1570_h10_cu_2p5g", ct_def + "\ndefine Device/youhua_pt1570_h10_cu_2p5g")
else:
    content = content.rstrip("\n") + "\n" + ct_def

with open(img_mk, "w", encoding="utf-8") as f:
    f.write(content)
PYEOF
    say "Injected youhua_pt1570_h10_ct_2p5g device target into image/Makefile."
  fi
fi

say "diy-part2.sh completed."
