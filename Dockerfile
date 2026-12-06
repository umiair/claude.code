# syntax=docker/dockerfile:1
FROM node:20-bookworm-slim

# 1. 安装基础工具与 Linux 沙箱依赖
# 官方文档规定：Linux 下内置沙箱依赖 bubblewrap 与 socat；原生二进制自带 ripgrep，但显式安装可兼容外部工具调用
RUN apt-get update && apt-get install -y --no-install-recommends \
      git \
      ca-certificates \
      curl \
      jq \
      ripgrep \
      bubblewrap \
      socat \
      python3 \
      python3-pip \
    && rm -rf /var/lib/apt/lists/*

# 2. 创建非 root 用户（官方要求 --dangerously-skip-permissions 必须以非 root 身份运行）
RUN useradd -m -u 1000 -s /bin/bash devbench

# 3. 预设工作目录与配置目录权限（防止 WORKDIR 自动创建时归属 root）
RUN mkdir -p /workspace /home/devbench/.claude \
    && chown -R devbench:devbench /workspace /home/devbench

# 4. 组织级托管策略（Linux 官方指定路径为 /etc/claude-code/managed-settings.json，最高优先级）
# 保持 root:root 所有权与 644 只读权限，确保容器内 devbench 用户无法修改或覆盖
RUN mkdir -p /etc/claude-code
COPY --chown=root:root --chmod=0644 managed-settings.json /etc/claude-code/managed-settings.json

# 5. 切换至非 root 用户后再执行官方原生安装脚本
# 原生安装器会将二进制文件写入当前用户的 ~/.local/bin/claude 与 ~/.local/share/claude/
USER devbench
ENV HOME=/home/devbench \
    PATH="/home/devbench/.local/bin:${PATH}"

# 支持通过 --build-arg CLAUDE_CODE_VERSION=x.y.z 锁定特定版本，默认安装 stable 渠道
ARG CLAUDE_CODE_VERSION=stable
RUN curl -fsSL https://claude.ai/install.sh | bash -s -- "${CLAUDE_CODE_VERSION}" \
    && claude --version

WORKDIR /workspace
ENTRYPOINT ["claude"]
