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

# 2.1 安装 Tailscale 主程序（由 packages feed 提供）
say "Installing tailscale..."
rm -rf package/feeds/*/tailscale 2>/dev/null || true

if ./scripts/feeds install tailscale; then
  say "Installed package: tailscale"
else
  warn "标准 feeds 中未直接找到独立 tailscale 包，请检查上游 packages feed 是否包含 tailscale。"
fi

echo "=== 已安装的 tailscale 相关包链接 ==="
find package/feeds/ -maxdepth 3 -iname "*tailscale*" 2>/dev/null || echo "未在 package/feeds/ 下发现 tailscale 相关包"

# 3. sing-box Go 编译内存保护（防止 GitHub Actions 容器 OOM）
SB_MK="feeds/passwall_packages/sing-box/Makefile"
if [ -f "$SB_MK" ]; then
  sed -i 's/PKG_BUILD_PARALLEL:=1/PKG_BUILD_PARALLEL:=0/' "$SB_MK"
  sed -i 's/^GO_PKG_BUILD_VARS :=/GO_PKG_BUILD_VARS := GOGC=50 /' "$SB_MK" 2>/dev/null || true
  say "sing-box Makefile patched (GOGC=50)."
fi

# 4. 集成 Tailscale LuCI 插件 luci-app-tailscale
say "Cloning luci-app-tailscale..."
rm -rf package/luci-app-tailscale package/feeds/*/luci-app-tailscale
git clone --depth 1 https://github.com/asvow/luci-app-tailscale.git package/luci-app-tailscale

# luci-app-tailscale 自带 /etc/init.d/tailscale 和 /etc/config/tailscale，
# tailscale 主程序包也装同名文件，APK 装包时会因冲突失败。
# 按 asvow README，删掉主程序包自带的那两处，改由 LuCI 插件提供。
TS_MK="feeds/packages/net/tailscale/Makefile"
if [ -f "$TS_MK" ]; then
  sed -i '/\/etc\/init\.d\/tailscale/d;/\/etc\/config\/tailscale/d' "$TS_MK"
  if grep -qE '/etc/(init\.d|config)/tailscale' "$TS_MK"; then
    echo ">>> [错误] tailscale Makefile 中仍有冲突文件，停止构建" >&2
    exit 1
  fi
  say "Removed tailscale's own init/config (provided by luci-app-tailscale)."
else
  warn "未找到 $TS_MK，跳过 Tailscale 冲突处理。"
fi

# 5.1. ttyd 默认配置兜底（确保刷机后默认启用并监听，减少 Web 终端拒绝连接）
TTYD_CFG="feeds/packages/utils/ttyd/files/ttyd.config"
if [ -f "$TTYD_CFG" ]; then
  sed -i "s/option enabled '0'/option enabled '1'/g" "$TTYD_CFG" || true
  if ! grep -q "config ttyd" "$TTYD_CFG"; then
    cat >> "$TTYD_CFG" << 'EOF'

config ttyd
	option enabled '1'
	option interface '@lan'
	option port '7681'
	option command '/bin/login -f root'
EOF
  fi
  say "Checked/patched default ttyd config."
fi

# 5.2. ttyd 适配 libwebsockets 5.1（lws_service 改为只跑一轮，不循环会启动即退出）
mkdir -p feeds/packages/utils/ttyd/patches
cat > feeds/packages/utils/ttyd/patches/110-ttyd-lws51-loop.patch << 'PATCH'
--- a/src/server.c
+++ b/src/server.c
@@ -608,7 +608,9 @@ int main(int argc, char **argv) {
     uv_signal_start(&signals[i], signal_cb, sig_nums[i]);
   }

-  lws_service(context, 0);
+  while (!force_exit) {
+    lws_service(context, 0);
+  }

   for (int i = 0; i < sig_count; i++) {
     uv_signal_stop(&signals[i]);
PATCH
say "Added ttyd libwebsockets 5.1 loop patch."

# 6. 默认主题设为 Argon（对齐 ponwrt an7581.config）
if [ -d feeds/luci/themes/luci-theme-argon ] || [ -d package/feeds/luci/luci-theme-argon ]; then
  sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true
  sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci-light/Makefile 2>/dev/null || true
fi

# 7. 修复上游 target/linux/rtl9617c/image/Makefile 中 apk 包名不匹配问题
# （immortalwrt/packages 中实际包名为 mtr-nojson 和 conntrack，而非 mtr / conntrack-tools）
IMG_MK="target/linux/rtl9617c/image/Makefile"
if [ -f "$IMG_MK" ]; then
  sed -i 's/ mtr / mtr-nojson /g; s/ conntrack-tools/ conntrack/g' "$IMG_MK"
  say "Patched rtl9617c image/Makefile (mtr-nojson, conntrack)."
fi

# 8. 把 FXS 的 LuCI 界面挂到「FXS 机型」的 DEVICE_PACKAGES 上
if [ -f "$IMG_MK" ] && ! grep -q "luci-app-rtl9617c-fxs" "$IMG_MK"; then
  python3 - "$IMG_MK" << 'PYEOF'
import sys

path = sys.argv[1]
src = open(path, encoding="utf-8").read()
add = "RTL9617C_FXS_PACKAGES += luci-app-rtl9617c-fxs luci-i18n-rtl9617c-fxs-zh-cn\n"
marker = "$(eval $(call BuildImage))"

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

# 10. client-stats 的 Makefile 缺 OpenWrt buildroot 签名行，feeds scan 会直接跳过
CS_MK="feeds/rtl9617c_toys/luci-app-rtl9617c-client-stats/Makefile"
if [ -f "$CS_MK" ] && ! grep -q "call BuildPackage" "$CS_MK"; then
  printf '\n# call BuildPackage - OpenWrt buildroot signature\n' >> "$CS_MK"
  ./scripts/feeds update -i rtl9617c_toys
  ./scripts/feeds install -p rtl9617c_toys luci-app-rtl9617c-client-stats
  say "Fixed client-stats Makefile signature and installed it."
fi
if [ ! -e "package/feeds/rtl9617c_toys/luci-app-rtl9617c-client-stats/Makefile" ]; then
  echo "ERROR: luci-app-rtl9617c-client-stats was not installed" >&2
  exit 1
fi

# 11. status-temp: show CPU and PON optical module temperature
TEMP_JS="feeds/rtl9617c_toys/luci-app-rtl9617c-status-temp/htdocs/luci-static/resources/view/status/include/11_rtl9617c_temp.js"
if [ -f "$TEMP_JS" ]; then
  cat > "$TEMP_JS" <<'EOF_JS'
'use strict';
'require baseclass';
'require rpc';
'require view.status.include.10_system as systemInclude';
var callHardwareStatus = rpc.declare({ object: 'luci.rtl9617c-system', method: 'status', expect: { '': {} }, reject: true });
var callPonStatus = rpc.declare({ object: 'luci.rtl9617c-pon', method: 'status', expect: { '': {} }, reject: true });
function formatTemperature(hardware, pon) {
	var cpu = null;
	if (hardware && hardware.temperature_mC != null && isFinite(Number(hardware.temperature_mC)))
		cpu = (Number(hardware.temperature_mC) / 1000).toFixed(1) + '\u00b0C';
	var raw = pon && pon.transceiver ? Number(pon.transceiver.temperature_raw) : NaN;
	var ponText = (isFinite(raw) && raw > 0) ? (raw / 256).toFixed(1) + '\u00b0C' : null;
	if (cpu && ponText) return 'CPU ' + cpu + ' \u00b7 PON ' + ponText;
	if (cpu) return cpu;
	if (ponText) return 'PON ' + ponText;
	return _('Temperature unavailable');
}
if (systemInclude && !systemInclude.__rtl9617cPatched && typeof(systemInclude.load) === 'function' && typeof(systemInclude.render) === 'function') {
	var origLoad = systemInclude.load;
	var origRender = systemInclude.render;
	systemInclude.__rtl9617cPatched = true;
	systemInclude.load = function() {
		return Promise.all([
			origLoad.call(this),
			callHardwareStatus().catch(function() { return null; }),
			callPonStatus().catch(function() { return null; })
		]).then(function(results) {
			return { __rtl9617cWrapper: true, orig: results[0], hardware: results[1], pon: results[2] };
		});
	};
	systemInclude.render = function(data) {
		var wrapped = (data && data.__rtl9617cWrapper === true);
		var origData = wrapped ? data.orig : data;
		var hardware = wrapped ? data.hardware : null;
		var pon = wrapped ? data.pon : null;
		var table = origRender.call(this, origData);
		if (table && typeof(table.querySelectorAll) === 'function') {
			var tempLabel = _('Temperature');
			var targetLabel = _('Target Platform');
			var rows = table.querySelectorAll('tr, .tr');
			var targetRow = null;
			var tempCell = null;
			for (var i = 0; i < rows.length; i++) {
				var cells = rows[i].querySelectorAll('td, .td');
				if (cells.length < 2) continue;
				var key = cells[0].textContent.trim();
				if (key === tempLabel) tempCell = cells[1];
				if (key === targetLabel && !targetRow) targetRow = rows[i];
			}
			if (tempCell) {
				tempCell.textContent = formatTemperature(hardware, pon);
			} else if (targetRow && targetRow.parentNode) {
				var tempRow = E('tr', { 'class': 'tr' }, [
					E('td', { 'class': 'td left', 'width': '33%' }, [ tempLabel ]),
					E('td', { 'class': 'td left' }, [ formatTemperature(hardware, pon) ])
				]);
				targetRow.parentNode.insertBefore(tempRow, targetRow);
			}
		}
		return table;
	};
}
return baseclass.extend({ title: '', render: function() { return null; } });
EOF_JS
  grep -q temperature_raw "$TEMP_JS" || { echo "ERROR: PON temperature JS not written"; exit 1; }
  echo "status-temp PON temperature enabled."
else
  echo "ERROR: status-temp JS not found: $TEMP_JS"; exit 1
fi

# zmesh: assert feed installed, default disabled (enable manually in LuCI)
[ -f package/feeds/zmesh/zmesh/Makefile ] && [ -f package/feeds/zmesh/luci-app-zmesh/Makefile ] || { echo "ERROR: zmesh feed not installed"; exit 1; }
ZMESH_CFG="feeds/zmesh/zmesh/files/zmesh.config"
if grep -q "option enabled '1'" "$ZMESH_CFG"; then
  sed -i "s/option enabled '1'/option enabled '0'/" "$ZMESH_CFG"
  echo "zmesh default disabled."
fi
grep -q "option enabled '0'" "$ZMESH_CFG" || { echo "ERROR: zmesh default-disable failed"; exit 1; }

say "diy-part2.sh completed."
