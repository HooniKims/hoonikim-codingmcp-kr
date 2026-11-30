#!/bin/sh
set -eu

if [ -z "${TUNNEL_TOKEN:-}" ]; then
    printf '%s\n' 'Cloudflare 터널 토큰이 비어 있습니다. .env의 CLOUDFLARE_TUNNEL_TOKEN을 입력하세요.' >&2
    exit 78
fi

if [ "${MCP_OAUTH_ENABLED:-}" != true ]; then
    printf '%s\n' '공개 터널에는 OAuth가 필요합니다. .env의 MCP_OAUTH_ENABLED를 true로 지정하세요.' >&2
    exit 78
fi

case "${MCP_PUBLIC_URL:-}" in
    https://*) ;;
    *)
        printf '%s\n' '공개 터널에는 HTTPS 주소가 필요합니다. .env의 MCP_PUBLIC_URL을 확인하세요.' >&2
        exit 78
        ;;
esac

exec /usr/local/bin/cloudflared "$@"
