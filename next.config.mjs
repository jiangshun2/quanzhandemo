/** @type {import('next').NextConfig} */
const nextConfig = {
  // 7.1 上线用的就是"纯静态"这一条路：build 完把每个页面压成真的 HTML
  // 丢进 out/，交给服务器上的 Nginx 直接发文件，不需要 Node 进程常驻。
  output: "export",
  // 让 /text-lab 输出成 out/text-lab/index.html，Nginx 用 index 就能命中，
  // 省掉一条 try_files 的重写规则。
  trailingSlash: true,
};

export default nextConfig;
