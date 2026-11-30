#!/usr/bin/env bash
# 다른 스크립트에서 불러온 뒤 저장소 위치를 기준으로 작업한다.
repo_dir=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd -- "$repo_dir" || exit 1
env_file="$repo_dir/.env"

fail() {
    printf '문제: %s\n' "$*" >&2
    exit 1
}

read_env() {
    local name=$1 line value=""
    if [[ -f "$env_file" ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            line=${line%$'\r'}
            case "$line" in
                "$name="*) value=${line#*=} ;;
            esac
        done < "$env_file"
    fi
    case "$value" in
        \'*\') value=${value#\'}; value=${value%\'} ;;
        \"*\") value=${value#\"}; value=${value%\"} ;;
        *) value=${value%%[[:blank:]]#*} ;;
    esac
    printf '%s\n' "$value"
}

require_env() {
    [[ -f "$env_file" ]] || fail 'setup 스크립트로 .env를 먼저 만드세요.'
}

current_mode() {
    local profiles
    profiles=$(read_env COMPOSE_PROFILES)
    profiles=${profiles//[[:space:]]/}
    if [[ ",$profiles," == *,tunnel,* || "$(read_env MCP_OAUTH_ENABLED)" == true ]]; then
        printf '%s\n' tunnel
    else
        printf '%s\n' local
    fi
}

local_port() {
    local port
    port=$(read_env LOCAL_PORT)
    port=${port:-2999}
    if [[ ! "$port" =~ ^[0-9]{1,5}$ ]] || (( 10#$port < 1 || 10#$port > 65535 )); then
        fail '.env의 LOCAL_PORT에 1부터 65535 사이의 포트 번호를 입력하세요.'
    fi
    printf '%s\n' "$((10#$port))"
}

https_origin() {
    local input=$1
    while [[ "$input" == */ ]]; do input=${input%/}; done
    input=${input%/mcp}
    if [[ "$input" != *://* ]]; then input="https://$input"; fi
    local pattern='^https://[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]+)?$'
    [[ "$input" =~ $pattern ]] || return 1
    printf '%s\n' "$input"
}

public_origin() {
    local url
    url=$(read_env MCP_PUBLIC_URL)
    [[ "$url" == https://* ]] || fail '.env의 MCP_PUBLIC_URL에 HTTPS 공개 주소를 입력하세요.'
    https_origin "$url" || fail '.env의 MCP_PUBLIC_URL을 확인하세요.'
}

require_compose() {
    command -v docker >/dev/null 2>&1 || fail 'Docker를 설치하고 실행하세요.'
    docker compose version >/dev/null 2>&1 || fail 'Docker Compose v2를 설치하거나 Docker Desktop을 업데이트하세요.'
}

confirm() {
    local answer
    read -r -p "$1 [y/N] " answer || return 1
    [[ "$answer" == y || "$answer" == Y || "$answer" == yes || "$answer" == YES ]]
}

new_token() {
    command -v openssl >/dev/null 2>&1 || fail '토큰을 생성하려면 OpenSSL이 필요합니다.'
    openssl rand -hex 32
}

print_approval_key() {
    docker compose exec -T workmachine /bin/bash -c '
        if [[ -n "${MCP_OAUTH_APPROVAL_KEY:-}" ]]; then
            printf "%s\n" "$MCP_OAUTH_APPROVAL_KEY"
        else
            cat "${MCP_OAUTH_APPROVAL_KEY_FILE:-/var/lib/cokacremote/oauth-approval-key}"
        fi
    ' 2>/dev/null || fail 'workmachine이 실행 중인지 확인하고 다시 시도하세요.'
}
