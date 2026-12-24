# zero to tech · 7.1 上线版（文字实验室）

6.6 会话版的完整工程 + 7.1「先上线——最朴素的部署方案」要改的全部东西。
拿到这个文件夹，`npm install` + `pip install -r requirements.txt` 就能本地跑；按下面的步骤走一遍，就能挂到公网 IP 上。

> 和 `零到全栈代码\7.1先上线——最朴素的部署方案\` 里那 31 个片段的关系：
> 那 31 个是课件里按顺序出现的代码片段，这里是把它们**合进一个能跑的工程**。

## 这一节到底改了什么

| 位置 | 改动 | 为什么 |
| --- | --- | --- |
| `backend/main.py` | CORS 白名单从 `.env` 读，不再写死 `http://localhost:3000` | 上线后前端变成 `http://服务器IP`，写死就得改代码再提交 |
| `backend/main.py` | 新增 `load_dotenv()`、`COOKIE_SECURE`、`/api/health` | 配置与代码分离；给部署脚本和排错一个探针 |
| `backend/.env.example` | 新增 | 配置不进 Git，总得留一份说明书给下一台机器 |
| `backend/requirements.txt` | 新增/更新 | 服务器上没有你电脑里的包，得有账本 |
| `.env.example` | 新增（前端） | `NEXT_PUBLIC_API_BASE_URL` 也要按机器改 |
| `.gitignore` | 加 `.env*` 但保留 `!.env.example` | 密钥和地址不进仓库，示例文件要进 |
| `next.config.mjs` | `output: "export"` + `trailingSlash` | build 出纯静态 `out/`，交给 Nginx，不需要 Node 常驻 |
| `components/*` | `fetch` 加 `credentials: "include"` | 不带这句，浏览器不把会话 cookie 发给 8000 端口 |
| `deploy.sh` / `stop.sh` / `nginx-zero-to-tech.conf` | 新增 | nohup 起的进程得自己记账、自己杀 |

## 目录

```
7.1-上线版/
├── app/                      页面（/ 和 /text-lab）
├── components/               Nav、卡片、输入区、结果区、历史弹窗
├── css/                      8 个样式文件（layout.jsx 按顺序引入）
├── data/site.js              文案集中地
├── .env.example              前端配置示例
├── .env.local                本地开发用（已填好；**不要传到服务器**，见下文）
├── next.config.mjs           静态导出
├── package.json
├── deploy.sh                 服务器一键上线（带配置体检）
├── stop.sh                   停掉 nohup 的后端
├── make-zip.ps1              Windows 上打"只含源码"的上传包
├── nginx-zero-to-tech.conf   Nginx 站点配置示例
└── backend/
    ├── main.py               FastAPI：/api/profile /api/analyze /api/history /api/health
    ├── storage.py            SQLite，按 session_id 分人
    ├── requirements.server.txt  服务器用（4 行，deploy.sh 优先用这个）
    ├── requirements.txt     Windows 上 pip freeze 的全量清单（本地用）
    ├── .env.example          后端配置示例
    └── .env                  本地开发用（已填好；服务器上另建一份）
```

## 上传服务器前，先把这三件事看清楚

1. **`.env.local` 绝对不能上服务器。** Next 读配置的顺序是
   `.env.production.local → .env.local → .env.production → .env`，
   `.env.local` 排在 `.env.production` 前面——它一旦上去，build 出来的前端永远指向
   `localhost:8000`，页面能打开但所有数据都不出来，而且很难看出是配置问题。
   `deploy.sh` 发现这个文件会直接停下；打包用 `make-zip.ps1`，它已经排除了。
2. **别把 `node_modules`（317MB）和 `backend/.venv`（101MB）拖上去。** 那是给 Windows 编的，
   服务器用不上，还得重装。用 `pwsh -File make-zip.ps1` 生成 `7.1-上线版-上传.zip`（约 35KB），
   只带源码和配置模板。
3. **`requirements.txt` 别在 Linux 上直接装。** 它是在 Windows 上 `pip freeze` 出来的整台虚拟环境，
   六十多个包里大半是 `fastapi[standard]` 顺带装进来的，还混着 `colorama` 这种 Windows 专用包，
   Linux 上装得慢、还可能有一个包编译失败把整条部署卡住。
   `deploy.sh` 会自动优先用 `backend/requirements.server.txt`（只列真正需要的四个）。

## 本地跑起来（Windows PowerShell）

需要 Node.js 18+ 和 Python 3.10+。

**后端**（第一个窗口）

```powershell
cd D:\depstop\课设期间自学包\课程代码\完整项目\7.1-上线版\backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.server.txt
fastapi dev
```

> PowerShell 不让激活脚本时，先跑一次：
> `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`

**前端**（第二个窗口）

```powershell
cd D:\depstop\课设期间自学包\课程代码\完整项目\7.1-上线版
npm install
npm run dev
```

打开 http://localhost:3000 ，进文字实验室，分析两句，点右上角「历史记录」应该能看到自己那几条。
换一个无痕窗口再看，历史应该是空的——这说明 cookie 会话是生效的。

**先验证静态构建再上服务器**

```powershell
npm run build
```

成功后会多出一个 `out/` 目录，里面是纯 HTML/CSS/JS。这就是要往服务器上放的东西。

## 上线（Linux 服务器）

前提：服务器上装好 Python 3.10+、Node.js 18+、Nginx，且 Nginx 站点根目录已经指向本项目的 `out/`、监听 80 端口（配置见 `nginx-zero-to-tech.conf`）。

```bash
# 1. 把代码弄上去
#    Windows 上先在本目录跑：pwsh -File make-zip.ps1
#    再把 7.1-上线版-上传.zip 用 WinSCP/scp 传上去，服务器上解压：
ssh 用户名@服务器IP
mkdir -p ~/zero-to-tech && cd ~/zero-to-tech
unzip -o 上传包.zip

# 2. 写两份配置（值按服务器改）
cp .env.example .env.production
vim .env.production                 # NEXT_PUBLIC_API_BASE_URL=http://服务器IP:8000

cp backend/.env.example backend/.env
vim backend/.env                    # ALLOWED_ORIGINS=http://服务器IP

# 3. 一键上线（体检配置 → 装依赖 → 前端构建 → venv → 后台起后端 → 自检）
bash deploy.sh
```

`deploy.sh` 干的就是课件里手敲的那几步：

```bash
npm install && npm run build                          # 前端 → out/
python3 -m venv --prompt=zero-to-tech .venv           # 首次才需要
source .venv/bin/activate && pip install -r requirements.server.txt
nohup .venv/bin/fastapi run > backend.log 2>&1 &      # 断开 SSH 也不停
```

**4. 放行端口**：云平台控制台的安全组 / 防火墙，放行 `80`（Nginx）和 `8000`（FastAPI）。8000 不放行，页面会打开但分析一直报错。

**5. 验证**

```bash
curl localhost:8000/api/health
# {"status":"ok","allowed_origins":["http://你的IP"]}

curl -X POST localhost:8000/api/analyze \
  -H "Content-Type: application/json" \
  -d '{"text":"今天的风很轻"}'

tail -f backend.log            # 看日志
bash stop.sh                   # 停掉后端
```

浏览器打开 `http://服务器IP`，做一次分析、看历史记录；再换一个浏览器试一次，两边的历史应该互相看不到。

## 配置说明

**前端**：开发用 `.env.local`，生产构建用 `.env.production`

| 键 | 说明 | 本地 | 线上 |
| --- | --- | --- | --- |
| `NEXT_PUBLIC_API_BASE_URL` | 后端接口地址 | `http://localhost:8000` | `http://服务器IP:8000` |

**后端**：`backend/.env`

| 键 | 说明 | 本地 | 线上 |
| --- | --- | --- | --- |
| `ALLOWED_ORIGINS` | 允许跨源的前端地址，多个用逗号隔开，不能写 `*` | `http://localhost:3000` | `http://服务器IP`（不带端口） |
| `COOKIE_SECURE` | 走 HTTPS 后设为 `1` | `0` | `0`（7.3 上了 HTTPS 再改 `1`） |

**依赖清单**

| 文件 | 谁用 | 内容 |
| --- | --- | --- |
| `backend/requirements.server.txt` | 服务器（`deploy.sh` 优先用它） | 四行，只列真正需要的包 |
| `backend/requirements.txt` | 本地 Windows | `pip freeze` 全量快照，仅作本地记账 |

## 六个坑，都在这条路上踩过

1. **`.env.local` 会压过 `.env.production`。** Next 的加载顺序是
   `.env.production.local → .env.local → .env.production → .env`，
   本地那份 `.env.local` 一旦被传到服务器，build 出来的前端永远指向 `localhost:8000`：
   页面能打开、Nginx 也正常，但所有数据都出不来，而且控制台只报"请求失败"。
   `deploy.sh` 会直接拦住这个文件，`make-zip.ps1` 也不会把它打进包。
2. **`NEXT_PUBLIC_` 是构建时烧进去的。** 改完 `.env.production` 必须重新 `npm run build`，光重启 Nginx 没用。检查办法：`grep -r "8000" out/_next/static/ | head` 看烧进去的是不是新地址。
3. **`allow_origins=["*"]` 和 `allow_credentials=True` 不能共存。** 浏览器会直接拒掉带 cookie 的跨源响应，所以名单必须写具体地址，并放进 `.env`。
4. **前端 `fetch` 忘了 `credentials: "include"`。** 症状是每次分析都成功，但历史一条也没有（后端每次都当新访客）。本工程的 `InputCard.jsx`、`TextLabView.jsx` 都已加上。
5. **8000 端口没放行。** 页面能打开、点分析转圈报错。安全组和服务器本机防火墙（`ufw allow 8000` / `firewall-cmd`）都要看。
6. **`nohup` 起的进程 SSH 一断就没了。** 说明 `&` 丢了或没写 `nohup`；另外 SQLite 用的是 `storage.py` 里的绝对路径，不要改成相对路径，否则换目录启动会生成一个新的空库。

## 下一节（7.2）预告

`nohup` + 8000 端口这套只是"先上线"。7.2 会把它换掉：`systemd` 负责常驻和开机自启，Nginx 反向代理把 `/api` 收到同一个域名下——那时候跨源和 cookie 的麻烦一起消失，`.env` 里的 `ALLOWED_ORIGINS` 也就不再是主角。
