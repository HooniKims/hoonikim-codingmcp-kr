# syntax=docker/dockerfile:1
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG TIMEZONE=UTC
ARG COKACREMOTE_REPOSITORY=https://github.com/kstost/cokacremote.git
ARG COKACREMOTE_REF=d7ceca39a0308d4a91238d35e5599ece30e69a19
ARG PLAYWRIGHT_VERSION=1.65.1
# 비워 두면 Ubuntu 기본 저장소를 쓴다. 예: http://mirror.kakao.com/ubuntu
ARG APT_MIRROR=

ENV TZ=${TIMEZONE} \
    NODE_ENV=production \
    PLAYWRIGHT_BROWSERS_PATH=/opt/playwright-browsers \
    MCP_HOST=127.0.0.1 \
    MCP_PORT=3000 \
    MCP_DEFAULT_CWD=/ \
    MCP_ENDPOINT=/mcp \
    MCP_TRUST_PROXY_HOPS=1 \
    MCP_AUTH_TOKEN="" \
    MCP_OAUTH_ENABLED=true \
    MCP_OAUTH_STATE_FILE=/var/lib/cokacremote/oauth-state.json \
    MCP_OAUTH_APPROVAL_KEY_FILE=/var/lib/cokacremote/oauth-approval-key

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN if [[ -n "${APT_MIRROR}" ]]; then \
        sed -i -E "s#http://(archive|security)\.ubuntu\.com/ubuntu/?#${APT_MIRROR%/}/#g" /etc/apt/sources.list.d/ubuntu.sources; \
    fi \
    && printf '%s\n' 'Acquire::Retries "5";' 'Acquire::http::Timeout "30";' > /etc/apt/apt.conf.d/80-codingmcp-retries

RUN ln -snf /usr/share/zoneinfo/${TZ} /etc/localtime \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        curl \
        fd-find \
        fonts-noto-cjk \
        git \
        iproute2 \
        jq \
        nginx \
        openssh-client \
        openssl \
        patch \
        procps \
        python3 \
        python3-venv \
        ripgrep \
        supervisor \
        tmux \
        tzdata \
        unzip \
        zip \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

RUN npm install --global --no-audit --no-fund "playwright@${PLAYWRIGHT_VERSION}" \
    && playwright install --with-deps chromium \
    && npm cache clean --force \
    && rm -rf /var/lib/apt/lists/*

COPY npm-dependencies.patch /tmp/npm-dependencies.patch
COPY mcp-name.patch /tmp/mcp-name.patch
RUN git init /opt/cokacremote \
    && cd /opt/cokacremote \
    && git remote add origin "${COKACREMOTE_REPOSITORY}" \
    && git fetch --depth 1 origin "${COKACREMOTE_REF}" \
    && git checkout --detach FETCH_HEAD \
    && test "$(git rev-parse HEAD)" = "${COKACREMOTE_REF}" \
    && git apply /tmp/npm-dependencies.patch /tmp/mcp-name.patch \
    && rm /tmp/npm-dependencies.patch /tmp/mcp-name.patch \
    && rm -rf .git \
    && npm ci --include=dev \
    && npm run build \
    && npm prune --omit=dev \
    && npm cache clean --force

COPY templates/AGENTS.md /usr/local/share/workmachine/AGENTS.md

COPY container-setup.sh /tmp/hoonikimcode-setup.sh
RUN bash /tmp/hoonikimcode-setup.sh && rm -f /tmp/hoonikimcode-setup.sh

VOLUME ["/var/lib/cokacremote"]

WORKDIR /shared

EXPOSE 2999

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD curl -fsS -H "Host: localhost" http://127.0.0.1:2999/health || exit 1

STOPSIGNAL SIGTERM

ENTRYPOINT ["/usr/local/bin/workmachine-entrypoint"]
