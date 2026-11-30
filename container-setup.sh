#!/usr/bin/env bash
set -eu

rm -f /etc/nginx/sites-enabled/default
mkdir -p /etc/nginx/routes.d /etc/nginx/snippets /var/lib/cokacremote /shared
chmod 0700 /var/lib/cokacremote

cat > /etc/nginx/snippets/workmachine-proxy.conf <<'NGINX'
proxy_http_version 1.1;
proxy_set_header Host $host;
proxy_set_header X-Real-IP $remote_addr;
proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
proxy_set_header X-Forwarded-Host $host;
proxy_set_header X-Forwarded-Proto $workmachine_forwarded_proto;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection $workmachine_connection_upgrade;
proxy_read_timeout 3600s;
proxy_send_timeout 3600s;
NGINX

cat > /etc/nginx/conf.d/workmachine.conf <<'NGINX'
map $http_upgrade $workmachine_connection_upgrade {
    default upgrade;
    ''      close;
}

map $http_x_forwarded_proto $workmachine_forwarded_proto {
    default $http_x_forwarded_proto;
    ''      $scheme;
}

server {
    listen 2999 default_server;
    server_name _;

    include /etc/nginx/routes.d/*.conf;
    include /shared/nginx/routes.d/*.conf;
}
NGINX

cat > /etc/nginx/routes.d/10-cokacremote.conf <<'NGINX'
location = /mcp {
    include /etc/nginx/snippets/workmachine-proxy.conf;
    proxy_buffering off;
    proxy_request_buffering off;
    proxy_pass http://127.0.0.1:3000;
}

location = /health {
    include /etc/nginx/snippets/workmachine-proxy.conf;
    proxy_pass http://127.0.0.1:3000;
}

location ^~ /.well-known/ {
    include /etc/nginx/snippets/workmachine-proxy.conf;
    proxy_pass http://127.0.0.1:3000;
}

location ~ ^/(authorize|token|register|revoke)$ {
    include /etc/nginx/snippets/workmachine-proxy.conf;
    proxy_buffering off;
    proxy_pass http://127.0.0.1:3000;
}
NGINX

# 기본 경로를 유지하면서 앱을 추가하는 예시다.
# /shared/nginx/routes.d/20-newapp.conf 파일을 만들고 다음처럼 설정한다.
#
# location = /newapp {
#     return 308 /newapp/;
# }
#
# location ^~ /newapp/ {
#     include /etc/nginx/snippets/workmachine-proxy.conf;
#     proxy_pass http://127.0.0.1:5000/;
# }
#
# 컨테이너를 재시작하지 않고 구성을 검사하고 적용한다.
# nginx -t && nginx -s reload

cat > /etc/supervisor/conf.d/workmachine.conf <<'SUPERVISOR'
[supervisord]
nodaemon=true
logfile=/dev/null
pidfile=/run/supervisord.pid

[program:nginx]
command=/usr/sbin/nginx -g "daemon off;"
priority=10
autostart=true
autorestart=true
startsecs=2
stopsignal=QUIT
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:cokacremote]
command=/usr/bin/npm start
directory=/opt/cokacremote
priority=20
autostart=true
autorestart=true
startsecs=2
stopasgroup=true
killasgroup=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
SUPERVISOR

cat > /usr/local/bin/workmachine-entrypoint <<'ENTRYPOINT'
#!/usr/bin/env bash
set -euo pipefail

public_host=""
public_mcp_url="http://127.0.0.1:${LOCAL_PORT:-2999}${MCP_ENDPOINT:-/mcp}"

if [[ "${MCP_OAUTH_ENABLED:-}" == "true" ]]; then
    if ! MCP_PUBLIC_URL=$(node <<'NODE'
try {
    const address = new URL(process.env.MCP_PUBLIC_URL);
    const testLoopback = process.env.MCP_ALLOW_HTTP_LOOPBACK_FOR_TEST === "true"
        && address.protocol === "http:" && ["localhost", "127.0.0.1"].includes(address.hostname);
    if (address.protocol !== "https:" && !testLoopback) process.exit(1);
    if (address.pathname !== "/" || address.search || address.hash || address.username || address.password) process.exit(1);
    process.stdout.write(address.origin);
} catch {
    process.exit(1);
}
NODE
); then
        printf '%s\n' 'OAuth 모드에는 경로가 없는 HTTPS 공개 주소가 필요합니다. .env의 MCP_PUBLIC_URL을 확인하세요.' >&2
        exit 78
    fi
    if [[ "${MCP_AUTH_TOKEN:-}" =~ [^[:space:]] ]]; then
        printf '%s\n' '주의: OAuth 모드에 고정 Bearer 토큰도 설정되어 있습니다. OAuth만 사용하려면 MCP_AUTH_TOKEN을 비우세요.' >&2
    fi
    export MCP_PUBLIC_URL
    export MCP_OAUTH_ISSUER="${MCP_OAUTH_ISSUER:-${MCP_PUBLIC_URL}}"
    export MCP_OAUTH_RESOURCE="${MCP_OAUTH_RESOURCE:-${MCP_PUBLIC_URL}${MCP_ENDPOINT:-/mcp}}"
    public_host="$(node -e 'process.stdout.write(new URL(process.env.MCP_PUBLIC_URL).hostname)')"
    public_mcp_url="${MCP_PUBLIC_URL}${MCP_ENDPOINT:-/mcp}"
elif [[ "${MCP_OAUTH_ENABLED:-}" == "false" ]]; then
    if [[ ! "${MCP_AUTH_TOKEN:-}" =~ [^[:space:]] ]]; then
        printf '%s\n' '로컬 모드의 Bearer 토큰이 비어 있습니다. setup 스크립트로 .env를 준비하세요.' >&2
        exit 78
    fi
    unset MCP_PUBLIC_URL
else
    printf '%s\n' '.env의 MCP_OAUTH_ENABLED에 true 또는 false를 지정하세요.' >&2
    exit 78
fi

install -d -m 0755 /shared/nginx/routes.d

if [[ -z "${MCP_ALLOWED_HOSTS:-}" ]]; then
    if [[ -n "${public_host}" ]]; then
        export MCP_ALLOWED_HOSTS="${public_host},localhost,127.0.0.1"
    else
        export MCP_ALLOWED_HOSTS="localhost,127.0.0.1"
    fi
fi

if [[ ! -e /shared/AGENTS.md && ! -L /shared/AGENTS.md ]]; then
    agents_tmp="$(mktemp)"
    PUBLIC_BASE_URL="${MCP_PUBLIC_URL:-not configured}" PUBLIC_DOMAIN="${public_host:-not configured}" PUBLIC_MCP_URL="${public_mcp_url}" node -e 'const fs = require("fs"); const source = fs.readFileSync("/usr/local/share/workmachine/AGENTS.md", "utf8"); process.stdout.write(source.replaceAll("{{PUBLIC_BASE_URL}}", process.env.PUBLIC_BASE_URL).replaceAll("{{PUBLIC_DOMAIN}}", process.env.PUBLIC_DOMAIN).replaceAll("{{PUBLIC_MCP_URL}}", process.env.PUBLIC_MCP_URL));' > "${agents_tmp}"
    install -m 0644 "${agents_tmp}" /shared/AGENTS.md
    rm -f "${agents_tmp}"
fi

install -d -m 0700 "$(dirname "${MCP_OAUTH_STATE_FILE}")"
install -d -m 0700 "$(dirname "${MCP_OAUTH_APPROVAL_KEY_FILE}")"

if [[ "${MCP_OAUTH_ENABLED}" == "true" && -z "${MCP_OAUTH_APPROVAL_KEY:-}" ]]; then
    if [[ ! -s "${MCP_OAUTH_APPROVAL_KEY_FILE}" ]]; then
        openssl rand -hex 32 > "${MCP_OAUTH_APPROVAL_KEY_FILE}"
        chmod 0600 "${MCP_OAUTH_APPROVAL_KEY_FILE}"
    fi
    export MCP_OAUTH_APPROVAL_KEY
    MCP_OAUTH_APPROVAL_KEY="$(<"${MCP_OAUTH_APPROVAL_KEY_FILE}")"
fi

nginx -t
exec /usr/bin/supervisord -c /etc/supervisor/conf.d/workmachine.conf
ENTRYPOINT

chmod 0755 /usr/local/bin/workmachine-entrypoint
