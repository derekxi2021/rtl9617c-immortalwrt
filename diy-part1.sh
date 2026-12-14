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

# 若 feeds.conf.default 中尚未配置 tailscale_feed，则补入常见 ImmortalWrt/OpenWrt 社区源
# 注：若上游 packages/luci feed 本身已包含 tailscale，./scripts/feeds install 也能直接命中
if ! grep -qE "tailscale_feed|luci-app-tailscale" feeds.conf.default; then
  cat >> feeds.conf.default << 'EOF'
src-git tailscale_feed https://github.com/asvow/luci-app-tailscale.git
EOF
  say "Appended tailscale_feed to feeds.conf.default."
fi
