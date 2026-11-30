#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
require_env

case "${1:-}" in
    ''|--show-token) [[ $# -le 1 ]] || fail '사용법: client-config.sh [--show-token]' ;;
    *) fail '사용법: client-config.sh [--show-token]' ;;
esac

if [[ "$(current_mode)" == tunnel ]]; then
    origin=$(public_origin)
    url="$origin/mcp"
    printf '%s\n' 'Claude Code' "claude mcp add --transport http codingmcp $url" 'Claude Code에서 /mcp를 열어 인증하세요.'
    printf '\n%s\n' 'Codex' "codex mcp add codingmcp --url $url" 'codex mcp login codingmcp'
    printf '\n%s\n' 'ChatGPT·Claude 앱에 입력할 MCP URL' "$url"
else
    port=$(local_port)
    url="http://127.0.0.1:$port/mcp"
    token='<토큰>'
    if [[ "${1:-}" == --show-token ]]; then
        token=$(read_env MCP_AUTH_TOKEN)
        [[ "$token" =~ ^[A-Za-z0-9._~+/-]+=*$ ]] || fail '.env의 Bearer 토큰을 확인하세요.'
    fi
    printf '\n%s\n' 'Claude Code' "claude mcp add --transport http codingmcp $url --header \"Authorization: Bearer $token\""
    printf '\n%s\n' 'Codex' "export CODINGMCP_TOKEN='$token'" "codex mcp add codingmcp --url $url --bearer-token-env-var CODINGMCP_TOKEN"
fi
