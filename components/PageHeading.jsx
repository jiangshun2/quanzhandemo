// 页面顶部的大标题 + 副标题，纯展示、不带交互，所以不用 "use client"。
export default function PageHeading({ title, subtitle }) {
  return (
    <div className="hero-copy">
      <h1 className="hero-display">{title}</h1>
      <p className="hero-subtitle">{subtitle}</p>
    </div>
  );
}
