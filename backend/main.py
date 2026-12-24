# backend/main.py
"""文字实验室 · 后端（模块 7.1 上线版）

和 6.6 相比，这一节只多了一件事：**CORS 白名单不再写死，改成从 .env 读**。
其余（SQLite 存储、cookie 会话、分析接口、主页数据接口）与 6.6 保持一致。

为什么非要改：本地允许 http://localhost:3000，上线后前端变成 http://服务器IP，
写死的白名单会直接把线上请求拦在门外——而且一改就要动代码、再提交一次。
放进配置之后，同一份代码在本地和线上只是 .env 的值不同。

启动（生产）：  fastapi run            → 0.0.0.0:8000
启动（开发）：  fastapi dev            → 127.0.0.1:8000，改代码自动重载
"""

import os
import uuid
from datetime import datetime, timezone

from dotenv import load_dotenv
from fastapi import FastAPI, Request, Response
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from pypinyin import Style, lazy_pinyin
from snownlp import SnowNLP

from storage import get_history, init_db, save_record

# ── 配置：读同目录下的 .env ────────────────────────────────────────────
# 必须在用到 os.getenv 之前调用；没有 .env 也不会崩，会退回到下面的默认值。
load_dotenv()

ALLOWED_ORIGINS = [
    origin.strip()
    for origin in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000").split(",")
    if origin.strip()
]

if "*" in ALLOWED_ORIGINS:
    raise RuntimeError(
        "ALLOWED_ORIGINS 不能是 *：开了 allow_credentials 之后浏览器不允许通配符。"
    )

# 走 HTTPS 之后在 .env 里把它设成 1，cookie 才会带 Secure 标记。
COOKIE_SECURE = os.getenv("COOKIE_SECURE", "0") == "1"
COOKIE_NAME = "sid"
COOKIE_MAX_AGE = 60 * 60 * 24 * 30  # 30 天

# ── 应用 ──────────────────────────────────────────────────────────────
app = FastAPI(title="文字实验室 API")
init_db()

app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,  # ← 不再写死，从配置来
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
    allow_credentials=True,         # 允许前端带 cookie（5.5 加的）
)

profile = {
    "heroTitle": "关于我",
    "heroSubtitle": "项目，创意，灵感，心得，我的作品",
    "featuredWork": {
        "kicker": "作品",
        "title": "文字实验室",
        "copy": "拼音和情绪，挖掘中文里的细节",
        "linkLabel": "打开作品",
    },
    "identity": {
        "motto": "已识乾坤大，尤怜草木青",
        "learning": "零到全栈",
    },
}


class AnalyzeRequest(BaseModel):
    text: str


def score_label(score: float) -> str:
    if score >= 0.6:
        return "偏积极"
    if score <= 0.4:
        return "偏消极"
    return "中性"


def ensure_session(request: Request, response: Response) -> str:
    """没有会话就发一个，有就沿用——这就是 6.6 那枚 cookie。"""
    sid = request.cookies.get(COOKIE_NAME)
    if sid:
        return sid

    sid = uuid.uuid4().hex
    response.set_cookie(
        key=COOKIE_NAME,
        value=sid,
        max_age=COOKIE_MAX_AGE,
        httponly=True,   # JS 读不到，少一个被盗的口子
        samesite="lax",  # 同站请求照常带上；跨站表单/嵌入请求不带
        secure=COOKIE_SECURE,
        path="/",
    )
    return sid


@app.get("/api/health")
def health():
    """给部署脚本和排错用：curl 一下就知道进程活着、配置读对了。"""
    return {"status": "ok", "allowed_origins": ALLOWED_ORIGINS}


@app.get("/api/profile")
def get_profile():
    return profile


@app.post("/api/analyze")
def analyze(req: AnalyzeRequest, request: Request, response: Response):
    sid = ensure_session(request, response)

    text = req.text
    score = round(SnowNLP(text).sentiments, 2)
    result = {
        "text": text,
        "score": score,
        "label": score_label(score),
        "pinyin": " ".join(lazy_pinyin(text, style=Style.TONE)),
        "created_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }
    save_record(result, sid)
    return result


@app.get("/api/history")
def history(request: Request):
    sid = request.cookies.get(COOKIE_NAME)
    if not sid:
        # 没会话 = 没记录，不给他看别人的
        return []
    return get_history(sid, 10)
