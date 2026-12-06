#!/bin/bash
#===============================================================================
# Description: Diy script 2 (After Update & Install feeds)
# Executed after `./scripts/feeds install -a` and `apply-luci-patches.sh`
#===============================================================================

# 1. 修改默认后台管理 IP（按需修改，默认 192.168.1.1）
# sed -i 's/192.168.1.1/192.168.6.1/g' package/base-files/files/bin/config_generate

# 2. 修改默认主机名
sed -i "s/hostname='ImmortalWrt'/hostname='RTL9617C-Router'/g" package/base-files/files/bin/config_generate
sed -i "s/hostname='OpenWrt'/hostname='RTL9617C-Router'/g" package/base-files/files/bin/config_generate

# 3. 设置默认 LuCI 主题为 luci-theme-design（对齐 ZWRT 默认主题）
if [ -d feeds/luci/themes/luci-theme-design ] || [ -d package/feeds/luci/luci-theme-design ]; then
  sed -i 's/luci-theme-bootstrap/luci-theme-design/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true
  sed -i 's/luci-theme-bootstrap/luci-theme-design/g' feeds/luci/collections/luci-light/Makefile 2>/dev/null || true
fi

# 4. 调整默认时区为 Asia/Shanghai（若未设置）
sed -i "s/timezone='UTC'/timezone='CST-8'/g" package/base-files/files/bin/config_generate
sed -i "s/zonename='UTC'/zonename='Asia\/Shanghai'/g" package/base-files/files/bin/config_generate
