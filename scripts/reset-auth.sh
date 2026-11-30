#!/usr/bin/env bash
set -euo pipefail
umask 077
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
require_env
require_compose

mode=$(current_mode)
confirm '인증을 초기화하면 기존 연결이 모두 끊깁니다. 계속할까요?' || fail '초기화를 취소했습니다.'
if [[ "$mode" == tunnel ]]; then
    # 서버가 인증 상태를 다시 쓰지 않도록 두 서비스를 먼저 중지한다.
    docker compose stop cloudflared workmachine
    docker compose run --rm --no-deps --entrypoint /bin/sh workmachine -c \
        'rm -f /var/lib/cokacremote/oauth-state.json /var/lib/cokacremote/oauth-approval-key'
    replacement=""
else
    replacement=$(new_token)
fi

draft=$(mktemp "$env_file.tmp-XXXXXX")
trap 'rm -f -- "$draft"' EXIT
while IFS= read -r line || [[ -n "$line" ]]; do
    case "$line" in
        MCP_AUTH_TOKEN=*) continue ;;
        MCP_OAUTH_APPROVAL_KEY=*) if [[ "$mode" == tunnel ]]; then continue; fi ;;
    esac
    printf '%s\n' "$line"
done < "$env_file" > "$draft"
printf 'MCP_AUTH_TOKEN=%s\n' "$replacement" >> "$draft"
if [[ "$mode" == tunnel ]]; then printf 'MCP_OAUTH_APPROVAL_KEY=\n' >> "$draft"; fi
chmod 600 "$draft"
mv -f -- "$draft" "$env_file"

if [[ "$mode" == tunnel ]]; then
    docker compose up -d --force-recreate --wait --wait-timeout 120
    printf '%s\n' '새 OAuth 승인 키입니다.'
    print_approval_key
else
    docker compose up -d --force-recreate --wait --wait-timeout 120 workmachine
    printf '%s\n' '새 로컬 Bearer 토큰입니다.'
    printf '%s\n' "$replacement"
fi
