#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

failures=0
problem() {
    printf '문제: %s\n' "$1"
    failures=$((failures + 1))
}

[[ $# -le 1 ]] || fail '사용법: doctor.sh [BASE_URL]'
override=${1:-${BASE_URL:-}}
mode=$(current_mode)
if [[ -n "$override" && "${MCP_OAUTH_ENABLED:-}" == true ]]; then mode=tunnel; fi
if [[ -z "$override" ]]; then
    require_env
    require_compose
    printf 'OK: Docker와 Compose가 설치되어 있습니다.\n'
    services=(workmachine)
    if [[ "$mode" == tunnel ]]; then services+=(cloudflared); fi
    for service in "${services[@]}"; do
        if running=$(docker compose ps --status running -q "$service" 2>/dev/null) && [[ -n "$running" ]]; then
            printf 'OK: %s 서비스가 실행 중입니다.\n' "$service"
        else
            problem "$service 서비스의 상태와 로그를 확인하세요. docker compose ps 명령을 사용할 수 있습니다."
        fi
    done
    port=$(local_port)
    base="http://127.0.0.1:$port"
else
    base=${override%/}
fi
if [[ "$mode" == local && ! "$base" =~ ^http://(localhost|127\.0\.0\.1):[0-9]+$ ]]; then
    fail '로컬 Bearer 검사는 http://127.0.0.1 또는 http://localhost의 포트로 실행하세요.'
fi
command -v curl >/dev/null 2>&1 || fail 'HTTP 연결을 검사하려면 curl을 설치하세요.'
command -v jq >/dev/null 2>&1 || fail '응답을 검사하려면 jq를 설치하세요.'

if curl -fsS --max-time 10 "$base/health" 2>/dev/null | jq -e '.status == "ok"' >/dev/null 2>&1; then
    printf 'OK: %s/health\n' "$base"
else
    problem "$base/health에 응답이 없습니다. 포트와 workmachine 로그를 확인하세요."
fi
if status=$(curl -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/mcp" 2>/dev/null) && [[ "$status" == 401 ]]; then
    printf 'OK: 인증 없는 /mcp 요청은 401입니다.\n'
else
    problem '/mcp의 인증 없는 요청이 401인지 확인하세요. .env 인증 설정과 서비스 로그를 점검하세요.'
fi

rpc() {
    printf 'Authorization: Bearer %s\n' "$token" |
        curl -fsS --max-time 10 --header @- \
            -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
            -H "MCP-Protocol-Version: $protocol" --data-binary "$1" "$base/mcp" 2>/dev/null
}

if [[ "$mode" == tunnel ]]; then
    url=$(public_origin)
    if curl -fsS --max-time 15 "$url/health" 2>/dev/null | jq -e '.status == "ok"' >/dev/null 2>&1; then
        printf 'OK: %s/health\n' "$url"
    else
        problem '공개 /health에 응답이 없습니다. Cloudflare 연결 상태와 서비스 주소를 확인하세요.'
    fi
else
    token=$(read_env MCP_AUTH_TOKEN)
    if [[ -n "$override" ]]; then token=${MCP_AUTH_TOKEN:-$token}; fi
    protocol=2025-03-26
    if [[ ! "$token" =~ ^[A-Za-z0-9._~+/-]+=*$ ]]; then
        problem '.env의 Bearer 토큰을 확인하세요. setup 스크립트로 새로 만들 수 있습니다.'
    elif initialize=$(rpc '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"codingmcp-doctor","version":"1"}}}') &&
         protocol=$(jq -er '.result.protocolVersion | strings | select(test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$"))' <<< "$initialize" 2>/dev/null); then
        printf 'OK: Bearer initialize 통과\n'
        if result=$(rpc '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}') &&
           count=$(jq -er '.result.tools | arrays | length | select(. >= 20)' <<< "$result" 2>/dev/null); then
            printf 'OK: Bearer tools/list 통과 (%s개)\n' "$count"
        else
            problem 'tools/list가 실패했거나 도구가 20개 미만입니다. 이미지 빌드와 서버 로그를 확인하세요.'
        fi
    else
        problem 'Bearer initialize에 실패했습니다. .env의 토큰과 컨테이너 설정을 확인하세요.'
    fi
fi
[[ "$failures" == 0 ]]
