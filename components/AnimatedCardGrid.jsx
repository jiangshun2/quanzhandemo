"use client";

// 卡片入场动画：把子元素里的 .card 依次抬起来（stagger 错开 120ms）。
import { useEffect, useRef } from "react";
import { animate, stagger } from "animejs";

export default function AnimatedCardGrid({ className, children }) {
  const ref = useRef(null);

  useEffect(() => {
    const cards = ref.current.querySelectorAll(".card");
    animate(cards, {
      opacity: [0, 1],
      translateY: [24, 0],
      delay: stagger(120),
      duration: 700,
      ease: "outBack",
    });
  }, []);

  return (
    <section ref={ref} className={className}>
      {children}
    </section>
  );
}
