// app/text-lab/page.jsx → 网站路径 "/text-lab"
// 静态导出后它会变成 out/text-lab/index.html。
import TextLabView from "../../components/TextLabView.jsx";

export default function Page() {
  return <TextLabView />;
}
