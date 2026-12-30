FROM python:3.12-slim
# FROM（以……为基础）：使用官方 Python 3.12 精简镜像，不用在容器里手动装 Python
WORKDIR /app
# WORKDIR（working directory，工作目录）：后面的操作都在容器里的 /app 目录进行
COPY requirements.server.txt .
# COPY（复制）：先只复制依赖清单，为的是让依赖安装层能被缓存
RUN pip install --no-cache-dir -r requirements.server.txt
# RUN（运行）：安装依赖；--no-cache-dir 表示不保留下载缓存，减小镜像体积
COPY . .
# COPY（复制）：最后再复制后端代码，改代码时不用重新安装依赖
CMD ["fastapi", "run", "main.py", "--host", "0.0.0.0", "--port", "8000"]
# CMD（command，启动命令）：容器启动时运行后端，并监听 8000 端口