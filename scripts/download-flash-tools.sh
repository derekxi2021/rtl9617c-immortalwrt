#!/bin/bash
#===============================================================================
# Description: 从原作者 lyq1996 官方 GitHub Releases 下载最新刷机工具到 ./tools/
# 注意：本脚本仅从官方源拉取，不在本仓库内二次分发第三方二进制文件。
#===============================================================================
set -euo pipefail

OUT_DIR="$(cd "$(dirname "$0")/.." && pwd)/tools"
mkdir -p "$OUT_DIR"

fetch_latest_release() {
  local repo="$1"
  local subdir="$OUT_DIR/$(basename "$repo")"
  mkdir -p "$subdir"
  echo ">>> 正在获取 https://github.com/$repo 最新 Release 列表..."

  local urls
  urls="$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest" \
    | grep -oE '"browser_download_url":\s*"[^"]+"' \
    | cut -d'"' -f4)"

  if [ -z "$urls" ]; then
    echo ">>> [跳过] $repo 暂无 Release 资产，请前往 https://github.com/$repo 查看源码或说明。"
    return 0
  fi

  while IFS= read -r url; do
    [ -z "$url" ] && continue
    local fname
    fname="$(basename "$url")"
    echo "    下载 $fname -> $subdir/$fname"
    curl -fL --progress-bar "$url" -o "$subdir/$fname"
  done <<< "$urls"
}

fetch_latest_release "lyq1996/rtl9617c-migration-tools"
fetch_latest_release "lyq1996/rtl9617c-uboot"
fetch_latest_release "lyq1996/rtl9617c-factory"

echo ">>> 完成！所有工具已保存至: $OUT_DIR"
echo ">>> 请参阅 docs/FLASHING.md 进行备份与刷机。"
