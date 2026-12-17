#!/bin/bash
#===============================================================================
# Description: Diy script 1 (Before Update feeds)
# 对齐 derekxi2021/ponwrt (jzhou-release) 的 passwall2 / passwall_packages 源
# 并补充 Tailscale / luci-app-tailscale 所需 feed 源（若上游已有则保持兼容）
#===============================================================================
set -euo pipefail

say() { echo ">>> $*"; }
warn() { echo ">>> [警告] $*"; }

if ! grep -q "openwrt-passwall-packages" feeds.conf.default; then
  sed -i '1i src-git passwall_packages https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git' feeds.conf.default
fi

if ! grep -q "openwrt-passwall2" feeds.conf.default; then
  sed -i '1i src-git passwall2 https://github.com/Openwrt-Passwall/openwrt-passwall2.git' feeds.conf.default
fi

if ! grep -q "luci-app-gecoosac" feeds.conf.default; then
  echo 'src-git gecoosac https://github.com/laipeng668/luci-app-gecoosac.git^2c406733bac34d1ee554aa103f6a76c1b535e0a6' >> feeds.conf.default
fi
