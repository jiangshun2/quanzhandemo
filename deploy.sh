#!/usr/bin/env bash
# 服务器上一键上线（7.1 最朴素方案：前端静态文件 + 后端 nohup 后台跑）
# 用法：在项目根目录   bash deploy.sh
set -euo pipefail
cd "$(dirname "$0")"

red()   { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }

echo "== 0/6 上线前体检 =="

# ① Next 读配置的顺序：.env.production.local → .env.local → .env.production → .env
#    .env.local 排在 .env.production 前面，它一旦被传到服务器，
#    构建出来的前端永远指向 localhost，页面能开、数据全不出来。
if [ -f .env.local ]; then
  red "发现 .env.local：它优先级高于 .env.production，会把线上地址覆盖成 localhost。"
  red "先删掉再跑：rm -f .env.local"
  exit 1
fi

# ② 前端配置：要有文件、要有这一行、要填真地址
if [ ! -f .env.production ]; then
  red "缺 .env.production：cp .env.example .env.production，把值改成 http://服务器IP:8000"
  exit 1
fi
if ! grep -q '^NEXT_PUBLIC_API_BASE_URL=http' .env.production; then
  red ".env.production 里没有有效的 NEXT_PUBLIC_API_BASE_URL=http... 这一行"
  exit 1
fi
if grep -qE '\[ip\]|\[port\]|\(s\)' .env.production; then
  red ".env.production 里还有 [ip]/[port] 这种占位符，换成真实地址再跑。"
  exit 1
fi

# ③ 后端配置：同样三件事，外加不能留 localhost
if [ ! -f backend/.env ]; then
  red "缺 backend/.env：cp backend/.env.example backend/.env，把值改成 http://服务器IP"
  exit 1
fi
if ! grep -q '^ALLOWED_ORIGINS=http' backend/.env; then
  red "backend/.env 里没有有效的 ALLOWED_ORIGINS=http... 这一行"
  exit 1
fi
if grep -qE '\[ip\]|\[port\]|\(s\)' backend/.env; then
  red "backend/.env 里还有 [ip]/[port] 这种占位符，换成真实地址再跑。"
  exit 1
fi
if grep -q 'localhost' backend/.env; then
  red "backend/.env 里的 ALLOWED_ORIGINS 还写着 localhost，线上前端会被 CORS 拦掉。"
  red "改成 http://你的服务器IP（80 端口，不带 :80）后重跑。"
  exit 1
fi

echo "配置检查通过："
grep '^NEXT_PUBLIC_API_BASE_URL' .env.production
grep '^ALLOWED_ORIGINS' backend/.env

echo "== 1/6 前端：装依赖 =="
npm ci || npm install

echo "== 2/6 前端：构建（产物进 out/，由 Nginx 直接发） =="
npm run build

echo "== 3/6 后端：虚拟环境 + 依赖 =="
cd backend
# 用 bin/activate 判断而不是判断目录：从 Windows 传上来的 .venv 只有 Scripts/，
# 目录在但根本没法激活，脚本会卡在 source 那一步。
if [ ! -f .venv/bin/activate ]; then
  rm -rf .venv
  python3 -m venv --prompt=zero-to-tech .venv
fi
# shellcheck disable=SC1091
source .venv/bin/activate

REQ=requirements.txt
if [ -f requirements.server.txt ]; then
  REQ=requirements.server.txt   # 服务器优先用精简清单，别拿 Windows 的 freeze 硬装
fi
echo "安装依赖：$REQ"
pip install -q -r "$REQ"

echo "== 4/6 后端：停掉旧进程 =="
if [ -f backend.pid ]; then
  kill "$(cat backend.pid)" 2>/dev/null || true
  rm -f backend.pid
fi
pkill -f "$(pwd)/.venv/bin/fastapi run" 2>/dev/null || true
sleep 1

echo "== 5/6 后端：后台启动 =="
nohup .venv/bin/fastapi run > backend.log 2>&1 &
echo $! > backend.pid
sleep 3

echo "== 6/6 自检 =="
# 把 allowed_origins 打出来，眼睛确认一下它是不是你填的那个线上地址
if curl -fsS http://127.0.0.1:8000/api/health; then
  echo
  green "后端活着。"
else
  red "后端没起来，看日志：tail -n 50 backend/backend.log"
  exit 1
fi

green "完成。"
echo "  前端产物：$(cd .. && pwd)/out"
echo "  后端日志：$(pwd)/backend.log"
echo "  下一步：确认云平台安全组放行 80 和 8000，然后浏览器访问 http://服务器IP"
