# backend/storage.py
"""存储层：所有 SQL 只写在文件里，main.py 不碰数据库细节。

6.6 加了会话之后，表里多一列 session_id：
每个人的记录都在这儿，靠 session_id 区分"谁是谁的"。
"""

import os
import sqlite3

# 用绝对路径，别用相对路径——nohup 启动时工作目录不一定是你以为的那个。
DB_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "history.db")


def get_conn():
    conn = sqlite3.connect(DB_FILE)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    conn = get_conn()
    cur = conn.cursor()
    cur.execute(
        """
        CREATE TABLE IF NOT EXISTS history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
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
    conn.close()


def save_record(record, session_id):
    conn = get_conn()
    cur = conn.cursor()
    cur.execute(
        "INSERT INTO history (session_id, text, score, label, pinyin, created_at) "
        "VALUES (?, ?, ?, ?, ?, ?)",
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
    conn.close()


def get_history(session_id, limit):
    conn = get_conn()
    cur = conn.cursor()
    rows = cur.execute(
        "SELECT * FROM history WHERE session_id = ? ORDER BY created_at DESC LIMIT ?",
        [session_id, limit],
    ).fetchall()
    conn.close()

    records = []
    for row in rows:
        item = dict(row)
        item.pop("session_id", None)  # 会话 id 不外传
        records.append(item)
    return records
