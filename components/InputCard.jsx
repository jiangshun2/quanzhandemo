"use client";

// 文字实验室 · 输入区。
// 6.6 加了 cookie 会话之后，这个请求必须带 credentials: "include"，
// 否则浏览器不把会话 cookie 发给 http://IP:8000，后端每次都当新访客——
// 表现就是"我分析过的东西进不了我自己的历史"。
import { useState } from "react";

const API = process.env.NEXT_PUBLIC_API_BASE_URL;

export default function InputCard({ onResult }) {
  const [text, setText] = useState("今天的风很轻，适合把脑海里的想法慢慢写下来。");
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);

  async function handleAnalyze() {
    if (!text.trim()) {
      setError("先写点什么再分析。");
      return;
    }
    setError("");
    setPending(true);

    try {
      const res = await fetch(`${API}/api/analyze`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        credentials: "include", // ← 7.1：带上会话 cookie
        body: JSON.stringify({ text }),
      });

      if (!res.ok) {
        const body = await res.json().catch(() => ({}));
        throw new Error(body.detail || `分析失败：${res.status}`);
      }

      onResult(await res.json());
    } catch (error) {
      setError(error.message);
    } finally {
      setPending(false);
    }
  }

  return (
    <article className="panel panel-half lab-panel card">
      <div className="panel-heading">
        <p className="section-kicker">输入区</p>
        <h3>贴一段中文</h3>
      </div>
      <form className="lab-form" onSubmit={(e) => e.preventDefault()}>
        <label htmlFor="text-input">文本内容</label>
        <textarea
          id="text-input"
          rows="8"
          placeholder="例如：生活没有标准答案，但每一天都值得认真感受。"
          value={text}
          onChange={(e) => setText(e.target.value)}
        />
        <p className="lab-count">已输入 {text.length} 字</p>
        {error && <p className="lab-error">{error}</p>}
        <button
          className="primary-button"
          type="button"
          onClick={handleAnalyze}
          disabled={pending}
        >
          {pending ? "分析中…" : "开始分析"}
        </button>
      </form>
    </article>
  );
}
