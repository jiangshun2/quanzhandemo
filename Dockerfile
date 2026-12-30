# 第一阶段：构建前端。为什么分两阶段，构建工具和源码不需要进最终镜像，
# 最终镜像只留静态文件和 nginx，体积小、攻击面也小。
FROM node:24-alpine AS builder
# builder（构建阶段）：用 Node 24 精简镜像构建 Next.js 前端
WORKDIR /app
# WORKDIR（工作目录）：后面的命令都在 /app 里执行

# 先只复制依赖清单。为什么这样写，依赖没变时可以复用缓存，
# 不用每次改页面代码都重新安装依赖。
COPY package.json package-lock.json ./
RUN npm ci
# npm ci（按锁文件干净安装）：严格按 package-lock.json 安装依赖

# 再复制项目文件并构建。为什么放后面，代码经常变，
# 放在依赖安装之后，改代码不会让依赖层缓存失效。
COPY . .
ARG NEXT_PUBLIC_API_BASE_URL=""
# ARG（构建参数）：前端接口地址在构建时写进静态文件，
# 这里留空表示走同源 /api/，由 nginx 转发给后端。
ENV NEXT_PUBLIC_API_BASE_URL=$NEXT_PUBLIC_API_BASE_URL
RUN npm run build
# npm run build（构建）：生成 out/ 静态文件

# 第二阶段：运行前端。为什么用 nginx，你的前端已经静态导出，
# 不需要 Node 进程常驻，nginx 直接发静态文件就行。
FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
# 复制 nginx 配置：为什么单独放，后面改反向代理不用动镜像构建逻辑
COPY --from=builder /app/out /usr/share/nginx/html
# --from=builder（从构建阶段复制）：只拿 out/ 静态文件进最终镜像
EXPOSE 80
# EXPOSE（声明端口）：容器内部监听 80 端口