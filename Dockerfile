# syntax=docker/dockerfile:1
FROM node:20-bookworm-slim

# 1. 安装基础工具与 Linux 沙箱依赖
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

# 2. 复用基础镜像内置的非 root 用户 node (UID 1000) 并预设目录权限
RUN mkdir -p /workspace /home/node/.claude \
    && chown -R node:node /workspace /home/node

# 3. 组织级托管策略（最高优先级，仅 root 可写）
RUN mkdir -p /etc/claude-code
COPY --chown=root:root --chmod=0644 managed-settings.json /etc/claude-code/managed-settings.json

# 4. 切换至非 root 用户执行官方原生安装脚本
USER node
ENV HOME=/home/node \
    PATH="/home/node/.local/bin:${PATH}"

ARG CLAUDE_CODE_VERSION=stable
RUN curl -fsSL https://claude.ai/install.sh | bash -s -- "${CLAUDE_CODE_VERSION}" \
    && claude --version

WORKDIR /workspace
ENTRYPOINT ["claude"]
