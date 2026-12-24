"use client";

// 文字实验室页：管三份 state——本次结果、历史数组、弹窗开关。
// 历史是"点开的那一刻"才去 GET /api/history，而且同样要 credentials: "include"。
import { useState } from "react";
import Nav from "./Nav.jsx";
import PageHeading from "./PageHeading.jsx";
import AnimatedCardGrid from "./AnimatedCardGrid.jsx";
import InputCard from "./InputCard.jsx";
import ResultCard from "./ResultCard.jsx";
import HistoryModal from "./HistoryModal.jsx";
import { textLab } from "../data/site.js";

const API = process.env.NEXT_PUBLIC_API_BASE_URL;

export default function TextLabView() {
  const [result, setResult] = useState(null);
  const [history, setHistory] = useState([]);
  const [historyOpen, setHistoryOpen] = useState(false);
  const [historyError, setHistoryError] = useState("");

  async function openHistory() {
    setHistoryOpen(true);
    setHistoryError("");
    try {
      const res = await fetch(`${API}/api/history`, {
        credentials: "include", // ← 7.1：同一份会话，才拿得到"我的"记录
      });
      if (!res.ok) throw new Error(`历史加载失败：${res.status}`);
      setHistory(await res.json());
    } catch (error) {
      setHistory([]);
      setHistoryError(error.message);
      console.error(error);
    }
  }

  return (
    <AnimatedCardGrid className="dashboard-grid">
      <article className="hero-stage panel-full">
        <Nav />
        <PageHeading title={textLab.heroTitle} subtitle={textLab.heroSubtitle} />
      </article>

      <InputCard onResult={setResult} />
      <ResultCard result={result} onOpenHistory={openHistory} />

      <HistoryModal
        open={historyOpen}
        items={history}
        error={historyError}
        onClose={() => setHistoryOpen(false)}
      />
    </AnimatedCardGrid>
  );
}
