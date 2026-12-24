"use client";

// 顶部导航条：品牌 + 两个入口。
// 用 <Link> 跳页面、usePathname() 高亮当前页——Next.js 已经替我们写好路由，
// 这里不用自己监听 popstate。静态导出后这些 Link 会变成普通的 <a href>。
import Link from "next/link";
import { usePathname } from "next/navigation";

export default function Nav() {
  const pathname = usePathname();
  const items = [
    { href: "/", label: "个人主页" },
    { href: "/text-lab/", label: "文字实验室" },
  ];

  return (
    <div className="hero-topline">
      <p className="brand-eyebrow">zero to tech</p>
      <nav className="inline-links hero-nav">
        {items.map((it) => {
          const active =
            it.href === "/" ? pathname === "/" : pathname.startsWith("/text-lab");
          return (
            <Link
              key={it.href}
              href={it.href}
              className={"nav-link" + (active ? " active" : "")}
            >
              {it.label}
            </Link>
          );
        })}
      </nav>
    </div>
  );
}
