# syntax=docker/dockerfile:1
FROM node:20-bookworm-slim

# 1. 安装基础工具与 Linux 沙箱依赖
# 说明：官方原生二进制自带 ripgrep，使用 npm 安装时必须显式安装 ripgrep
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

# 2. 移除镜像内置的 UID 1000 用户 node，创建非 root 用户 devbench
RUN userdel -r node && useradd -m -u 1000 -s /bin/bash devbench

# 3. 预设工作目录、配置目录及 npm 全局目录权限
RUN mkdir -p /workspace /home/devbench/.claude /home/devbench/.npm-global \
    && chown -R devbench:devbench /workspace /home/devbench

# 4. 组织级托管策略（Linux 官方指定路径，最高优先级，仅 root 可写）
RUN mkdir -p /etc/claude-code
COPY --chown=root:root --chmod=0644 managed-settings.json /etc/claude-code/managed-settings.json

# 5. 切换至非 root 用户，配置 npm 全局目录并安装 Claude Code
USER devbench
ENV HOME=/home/devbench \
    NPM_CONFIG_PREFIX=/home/devbench/.npm-global \
    PATH="/home/devbench/.npm-global/bin:/home/devbench/.local/bin:${PATH}"

# 支持通过 --build-arg CLAUDE_CODE_VERSION=x.y.z 锁定版本，默认安装 latest
ARG CLAUDE_CODE_VERSION=latest
RUN npm install -g "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
    && npm cache clean --force \
    && claude --version

WORKDIR /workspace
ENTRYPOINT ["claude"]
