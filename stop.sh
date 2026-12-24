#!/usr/bin/env bash
# 停掉后端（7.1 用 nohup 起的进程，没有 systemd 帮你管，只能自己记账、自己杀）
set -euo pipefail
cd "$(dirname "$0")/backend"

if [ -f backend.pid ]; then
  PID="$(cat backend.pid)"
  if kill "$PID" 2>/dev/null; then
    echo "已停止 fastapi（pid $PID）"
  else
    echo "进程 $PID 已经不在了"
  fi
  rm -f backend.pid
else
  echo "没找到 backend.pid，按命令行兜底："
  pkill -f "$(pwd)/.venv/bin/fastapi run" && echo "已停止" || echo "没有在跑的 fastapi"
fi
