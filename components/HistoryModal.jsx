"use client";

// 历史记录弹窗：把数组逐条画出来。数组里是"全站的历史"还是"我自己的历史"，
// 它不关心——那是后端按会话过滤的事。
import { useEffect } from "react";

// 后端存 UTC（6.3 立的规矩），显示时交给浏览器换成用户所在时区。
function formatTime(iso) {
  return new Date(iso).toLocaleString("zh-CN", {
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
  });
}

export default function HistoryModal({ open, items, error, onClose }) {
  useEffect(() => {
    if (!open) return;
    function onKey(e) {
      if (e.key === "Escape") onClose();
    }
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [open, onClose]);

  if (!open) return null;

  return (
    <div className="modal-overlay" onClick={onClose}>
      <div className="modal-panel" onClick={(e) => e.stopPropagation()}>
        <div className="modal-heading">
          <div>
            <p className="section-kicker">历史记录</p>
            <h3>我的最近分析</h3>
          </div>
          <button type="button" className="modal-close" onClick={onClose}>
            关闭
          </button>
        </div>

        {error ? (
          <p className="history-empty">{error}（后端没起来，或跨源被拦了）</p>
        ) : items.length === 0 ? (
          <p className="history-empty">还没有记录，先分析一句试试。</p>
        ) : (
          <div className="history-list">
            {items.map((item) => (
              <div className="history-item" key={item.id}>
                <p className="history-text">{item.text}</p>
                <span className="history-meta">
                  {item.score} · {item.label} · {formatTime(item.created_at)}
                </span>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
