# backend/storage.py
"""存储层：所有 SQL 只写在文件里，main.py 不碰数据库细节。

7.5 从 SQLite 切换到 PostgreSQL：
连接方式从打开本地文件，变成用 DATABASE_URL 连 PG 服务；
占位符从 ? 变成 %s，自增主键从 AUTOINCREMENT 变成 SERIAL。
"""

import os

import psycopg
from psycopg.rows import dict_row

# 连接串从环境变量读，密码只放在服务器的 .env 里，不进代码仓库。
DATABASE_URL = None # 延迟读取：main.py 先导入本文件、后 load_dotenv，导入时读会拿不到


def get_conn():
    # dict_row 让查出来的每一行是字典，能按列名取值，和原来 sqlite3.Row 一个效果。
    return psycopg.connect(os.environ["DATABASE_URL"], row_factory=dict_row)


def init_db():
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS history (
                    id SERIAL PRIMARY KEY,
                    session_id TEXT NOT NULL,
                    text TEXT,
                    score REAL,
                    label TEXT,
                    pinyin TEXT,
                    created_at TEXT
                )
                """
            )
            cur.execute(
                "CREATE INDEX IF NOT EXISTS idx_history_session_created "
                "ON history(session_id, created_at)"
            )
        conn.commit()


def save_record(record, session_id):
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO history (session_id, text, score, label, pinyin, created_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                [
                    session_id,
                    record["text"],
                    record["score"],
                    record["label"],
                    record["pinyin"],
                    record["created_at"],
                ],
            )
        conn.commit()


def get_history(session_id, limit):
    with get_conn() as conn:
        with conn.cursor() as cur:
            rows = cur.execute(
                "SELECT * FROM history WHERE session_id = %s ORDER BY created_at DESC LIMIT %s",
                [session_id, limit],
            ).fetchall()

    records = []
    for row in rows:
        item = dict(row)
        item.pop("session_id", None)  # 会话 id 不外传
        records.append(item)
    return records
