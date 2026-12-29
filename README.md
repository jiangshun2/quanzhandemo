# zero to tech · 7.6 CI/CD 版（文字实验室）

6.6 会话版的完整工程，先经 7.1 上线、7.2 systemd + Nginx 反代，7.5 把存储从 SQLite 切换到 PostgreSQL，7.6 用 GitHub Actions 实现推代码自动发布。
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
| `backend/storage.py`（7.5） | SQLite 换 PostgreSQL：psycopg 驱动、占位符 `?`→`%s`、自增主键 `AUTOINCREMENT`→`SERIAL` | PG 是服务式数据库，并发写、权限、备份都比单文件强；函数名不变，`main.py` 不用改 |
| `.github/workflows/deploy.yml`（7.6） | 新增 GitHub Actions 工作流：推 `main` 自动构建前端、SSH 更新后端、rsync 上传页面，带并发控制 | 部署步骤记在文件里不靠人脑，每次发布走同一套检查 |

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
    ├── storage.py            PostgreSQL（7.5 起），按 session_id 分人
    ├── requirements.server.txt  服务器用（5 行，deploy.sh 优先用这个）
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
   `deploy.sh` 会自动优先用 `backend/requirements.server.txt`（只列真正需要的五个）。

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

## 部署到服务器

前提：服务器上已装好 Python 3.10+、Node.js 18+ 和 Nginx。

**1. 拉取代码**

```bash
cd ~/zero-to-tech
git pull
```

**2. 前端：装依赖、写配置、构建**

```bash
npm install
cp .env.example .env.production   # 按下面「配置说明」填好（线上留空）
npm run build                     # 产物进 out/，由 Nginx 提供服务
```

**3. 后端：建环境、装依赖、写配置**

```bash
cd backend
python3 -m venv --prompt=zero-to-tech .venv   # 首次部署才需要
source .venv/bin/activate
pip install -r requirements.server.txt   # 服务器用精简清单，别装 Windows 全量 requirements.txt
cp .env.example .env              # 按下面「配置说明」填好
```

**4. 后端：委托给 systemd**（首次部署才需要）

新建 `/etc/systemd/system/zero-backend.service`：

```ini
[Unit]
Description=zero-to-tech backend

[Service]
User=ubuntu
WorkingDirectory=/home/ubuntu/zero-to-tech/backend
ExecStart=/home/ubuntu/zero-to-tech/backend/.venv/bin/fastapi run --host 127.0.0.1
Restart=always

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl start zero-backend     # 启动
sudo systemctl enable zero-backend    # 开机自启
sudo systemctl status zero-backend    # 看到 active (running) 就对了
```

**5. Nginx：静态文件 ＋ `/api/` 反向代理**（首次部署才需要）

编辑 `/etc/nginx/sites-enabled/default`：

```nginx
server {
    listen 80 default_server;
    server_name _;

    root /home/ubuntu/zero-to-tech/out;
    index index.html;

    location / {
        try_files $uri $uri.html $uri/ =404;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:8000;     # 末尾不要加斜杠

        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

```bash
sudo nginx -t && sudo systemctl reload nginx
```

**6. 安全组 / 防火墙**

只放行 **22（SSH）** 和 **80（HTTP）**。**8000 不要放行**——后端只监听 `127.0.0.1`，由 Nginx 转发进去。

**7. 验证**

```bash
curl localhost/api/profile        # 服务器本机，注意不带端口
```

浏览器访问 `http://服务器IP`，做一次分析、看一眼历史记录。换个无痕窗口再试，两边的历史应该互相看不到。


### Altare 沙盒实测差异（2026-12-28）

上面是通用真服务器写法。实际部署在 Altare 免费沙盒时，以下几点不同，照抄通用版会全错：

- **没有 systemd**：沙盒是容器，1 号进程不是 systemd，`systemctl` 用不了。后端改用 supervisor 托管：`apt install -y supervisor`，配置写 `/etc/supervisor/conf.d/backend.conf`（`command=.../fastapi run --host 127.0.0.1 --port 28572`、`autorestart=true`、日志写 `/root/backend.log` 并设 10MB×3 轮转）；supervisord 本身也要手动启动：`supervisord -c /etc/supervisor/supervisord.conf`。沙盒重启后 supervisord 和 nginx 都不会自启，需手动拉起。
- **端口不是 80/8000**：Altare 只给分配的额外端口。前端 nginx 监听 `28569`，后端 uvicorn 监听 `127.0.0.1:28572`，nginx 的 `proxy_pass` 相应写 `http://127.0.0.1:28572`（末尾仍不加斜杠）。域名 app.shunjiang.ccwu.cc 经 Cloudflare 灰云 CNAME 指到沙盒 28569 端口。
- **路径和用户**：root 用户，项目在 `/root/quanzhandemo`，nginx 的 `root` 写 `/root/quanzhandemo/out`，站点配置放 `/etc/nginx/sites-available/quanzhandemo` 并链接到 `sites-enabled/`。
- **try_files**：实测用 `try_files $uri $uri/ /index.html;`（单页回退），与上面通用版的 `$uri.html` 写法不同，二选一以实测为准。
- **前端配置**：`.env.production` 里 `NEXT_PUBLIC_API_BASE_URL=` 留空，同源走 nginx 转发；改完必须重新 `npm run build`。
- **换进程管理器前先停旧进程**：旧 nohup 后端占着端口时新进程绑不上，会 crash loop。先 `pkill -f "fastapi run"`、确认端口空出，再让 supervisor 接管。
- **PostgreSQL（2026-12-29 实测）**：沙盒容器里 apt 装 PG 不会自动建集群，手动初始化：`mkdir -p /root/pgdata && chown postgres:postgres /root/pgdata && chmod 700 /root/pgdata`，再 `su postgres -c "/usr/lib/postgresql/16/bin/initdb -D /root/pgdata"`，启动 `su postgres -c "/usr/lib/postgresql/16/bin/pg_ctl -D /root/pgdata -l /root/pg.log start"`。PG 监听默认端口 5432（5845 那次是进程号 PID，不是端口，别看混 `ss -tlnp` 的输出）。沙盒重启后 PG 不自启，需手动 `pg_ctl` 拉起，且要在后端启动之前。
- **GitHub Actions 自动部署（2026-12-29 实测）**：工作流 `.github/workflows/deploy.yml` 推 `main` 触发。Secrets 里 `DEPLOY_KEY` 放专用私钥全文（首尾 `BEGIN/END OPENSSH PRIVATE KEY` 两行不能少，少了报 `error in libcrypto`）；Variables 里 `DEPLOY_HOST`/`DEPLOY_USER`/`DEPLOY_PORT`/`SSH_HOST_KEY` 一个变量一个值，分开建。沙盒 SSH 入口是 Altare 转发端口 28529、root 账号；容器里没有 `/etc/ssh/ssh_host_ed25519_key.pub`，主机公钥用 `ssh-keyscan -p 28529 nl-ams04.altare.global` 从外面取。沙盒需先 `apt-get install -y rsync` 才能接收前端产物。后端重启后健康检查要带重试（`curl --retry 10 --retry-connrefused`），后端启动要好几秒。推工作流文件要求 token 带 `workflow` 权限。
- **验证**：`curl -s http://127.0.0.1:28569/api/health` 从前端端口拿到后端 health，`ss -tlnp | grep 28572` 应显示 `127.0.0.1:28572`。

## 日常发布

7.6 之后日常发布不用登服务器：本地改完推 `main`，GitHub Actions 自动构建前端、更新后端、上传页面，在仓库 Actions 页看运行结果。手动发布留作兜底：

```bash
cd ~/zero-to-tech
git pull

npm run build                          # 前端改了才需要
sudo systemctl restart zero-backend    # 后端改了才需要
```

## 常用运维命令

```bash
sudo systemctl status zero-backend     # 看状态
sudo systemctl restart zero-backend    # 重启
sudo systemctl stop zero-backend       # 停掉
journalctl -u zero-backend -f          # 实时看日志（Ctrl+C 退出）
journalctl -u zero-backend -n 50       # 看最后 50 行

sudo nginx -t                          # 改完 Nginx 配置先验语法
sudo systemctl reload nginx            # 再让它重读
```

## 配置说明

**前端**：开发用 `.env.local`，生产构建用 `.env.production`

| 键 | 说明 | 本地 | 线上 |
| --- | --- | --- | --- |
| `NEXT_PUBLIC_API_BASE_URL` | 后端接口地址 | `http://localhost:8000` | 留空（同源，请求走相对路径 `/api/...`，由 Nginx 转发） |

**后端**：`backend/.env`

| 键 | 说明 | 本地 | 线上 |
| --- | --- | --- | --- |
| `ALLOWED_ORIGINS` | 允许跨源的前端地址，多个用逗号隔开，不能写 `*` | `http://localhost:3000` | `http://服务器IP`（不带端口） |
| `COOKIE_SECURE` | 走 HTTPS 后设为 `1` | `0` | `0`（7.3 上了 HTTPS 再改 `1`） |
| `DATABASE_URL` | PostgreSQL 连接串（7.5 新增） | `postgresql://textlab_backend:密码@127.0.0.1:5432/textlab` | 同左，密码只放服务器 `.env`，不进仓库 |

**依赖清单**

| 文件 | 谁用 | 内容 |
| --- | --- | --- |
| `backend/requirements.server.txt` | 服务器（`deploy.sh` 优先用它） | 五行，只列真正需要的包（含 7.5 新增的 psycopg） |
| `backend/requirements.txt` | 本地 Windows | `pip freeze` 全量快照，仅作本地记账 |

## 八个坑，都在这条路上踩过

1. **`.env.local` 会压过 `.env.production`。** Next 的加载顺序是
   `.env.production.local → .env.local → .env.production → .env`，
   本地那份 `.env.local` 一旦被传到服务器，build 出来的前端永远指向 `localhost:8000`：
   页面能打开、Nginx 也正常，但所有数据都出不来，而且控制台只报"请求失败"。
   `deploy.sh` 会直接拦住这个文件，`make-zip.ps1` 也不会把它打进包。
2. **`NEXT_PUBLIC_` 是构建时烧进去的。** 改完 `.env.production` 必须重新 `npm run build`，光重启 Nginx 没用。检查办法：`grep -r "8000" out/_next/static/ | head` 看烧进去的是不是新地址。
3. **`allow_origins=["*"]` 和 `allow_credentials=True` 不能共存。** 浏览器会直接拒掉带 cookie 的跨源响应，所以名单必须写具体地址，并放进 `.env`。
4. **前端 `fetch` 忘了 `credentials: "include"`。** 症状是每次分析都成功，但历史一条也没有（后端每次都当新访客）。本工程的 `InputCard.jsx`、`TextLabView.jsx` 都已加上。
5. **8000 端口不要放行。** 新架构下后端只监听 `127.0.0.1:8000`，由 Nginx 反向代理转发 `/api/`；安全组只放行 22 和 80。页面能打开但分析报错，先在服务器本机 `curl localhost/api/health`，再看 `journalctl -u zero-backend -n 50`。
6. **换进程管理器前先停旧进程。** 旧的 nohup 后端还占着 8000 时，systemd 拉起的新后端绑不上端口，会反复崩溃重启（crash loop，`systemctl status` 里 PID 一直变、uptime 永远几秒）。先杀旧进程、确认端口空出来，再 `systemctl start`。（7.5 之前 SQLite 用的是 `storage.py` 里的绝对路径，不要改成相对路径，否则换目录启动会生成一个新的空库。）

7. **`storage.py` 导入时不能读 `DATABASE_URL`。** `main.py` 先 `from storage import ...`、后 `load_dotenv()`，storage 在导入那一刻读环境变量会拿到空的，报 `KeyError: DATABASE_URL`，后端直接起不来。连接串要延迟到真正连数据库时再读。另外数据迁移时 `session_id` 必须搬：漏了不报错、条数也对，但访客按 cookie 查不到自己的历史，记录全成孤儿。

8. **GitHub Actions 的 Secrets 和 Variables 是一名一值。** 把多个变量塞进一个 Value、或把私钥粘贴时漏掉首尾两行，工作流都会在 SSH 那步失败（`Bad port ''`、`error in libcrypto`）。另外 trailingSlash 导出的是 `out/text-lab/index.html`，构建检查别写成 `out/text-lab.html`。

## 下一节预告

部署链路已经完整：Nginx 反向代理把 `/api/` 收到同一个域名下，前端同源请求、后端只监听本机，存储是 PostgreSQL，推代码到 `main` 就自动发布。模块 7 到此收官，下一个模块盘点软件开发的江湖。

