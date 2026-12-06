#!/bin/bash
#===============================================================================
# Description: Diy script 1 (Before Update feeds)
# 对齐 derekxi2021/ponwrt (jzhou-release) 的 passwall2 / passwall_packages 源
#===============================================================================
set -euo pipefail

if ! grep -q "openwrt-passwall-packages" feeds.conf.default; then
  sed -i '1i src-git passwall_packages https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git' feeds.conf.default
fi

if ! grep -q "openwrt-passwall2" feeds.conf.default; then
  sed -i '1i src-git passwall2 https://github.com/Openwrt-Passwall/openwrt-passwall2.git' feeds.conf.default
fi
