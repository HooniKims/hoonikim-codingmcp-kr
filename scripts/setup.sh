#!/usr/bin/env bash
set -euo pipefail
umask 077
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

# 생성 전에도 기존 조상 경로의 심볼릭 링크와 상위 경로를 확인한다.
resolve_shared() {
    local input=$1 resolved part
    local pending=()
    case "$input" in
        '~') input=$HOME ;;
        \~/*) input="$HOME/${input:2}" ;;
    esac
    [[ "$input" == /* ]] || input="$repo_dir/$input"
    while [[ ! -d "$input" ]]; do
        [[ ! -e "$input" && ! -L "$input" ]] || return 1
        pending=("$(basename -- "$input")" ${pending[@]+"${pending[@]}"})
        input=$(dirname -- "$input")
    done
    resolved=$(cd -P -- "$input" && pwd) || return 1
    for part in ${pending[@]+"${pending[@]}"}; do
        case "$part" in
            .) ;;
            ..) resolved=$(dirname -- "$resolved") ;;
            *) resolved="${resolved%/}/$part" ;;
        esac
    done
    [[ "$resolved" != *$'\n'* && "$resolved" != *$'\r'* ]] || return 1
    printf '%s\n' "$resolved"
}

printf '%s\n' '1) 내 PC에서만 사용 (Claude Code·Codex)' '2) 도메인 연결 (ChatGPT·Claude 앱·휴대폰)'
while true; do
    read -r -p '연결 방식 [1]: ' answer || fail '설정을 취소했습니다.'
    case "${answer:-1}" in
        1) profile=""; oauth=false; break ;;
        2) profile=tunnel; oauth=true; break ;;
        *) printf '%s\n' '1 또는 2를 입력하세요.' ;;
    esac
done

home_dir=$(cd -P -- "$HOME" && pwd)
while true; do
    read -r -p '공유 폴더 [./shared]: ' supplied || fail '설정을 취소했습니다.'
    supplied=${supplied:-./shared}
    if ! shared=$(resolve_shared "$supplied"); then
        printf '%s\n' '폴더 경로를 확인하고 다시 입력하세요.'
        continue
    fi
    if [[ "$shared" == / || "$home_dir/" == "$shared/"* || "$repo_dir/" == "$shared/"* ||
          "$shared" == "$home_dir/Documents" || "$shared" == "$home_dir/Desktop" || "$shared" == "$home_dir/Downloads" ]]; then
        printf '%s\n' '홈·문서·바탕화면·다운로드 폴더 전체, 루트, 설치 폴더 전체는 공유할 수 없습니다. 그 안에 작업 전용 폴더를 새로 만들어 입력하세요.'
        continue
    fi
    break
done

public_url="" auth_token="" tunnel_token=""
if [[ "$oauth" == true ]]; then
    while true; do
        read -r -p '공개 도메인: ' domain || fail '설정을 취소했습니다.'
        if public_url=$(https_origin "$domain"); then break; fi
        printf '%s\n' '도메인 주소를 확인하세요. 예: code.example.com'
    done
    token_flag="--token([[:space:]]+|=)[\"']?([A-Za-z0-9+/_=.-]+)"
    while true; do
        read -r -s -p 'Cloudflare 터널 토큰 또는 Docker 명령: ' supplied || fail '설정을 취소했습니다.'
        printf '\n'
        if [[ "$supplied" =~ $token_flag ]]; then supplied=${BASH_REMATCH[2]}; fi
        if [[ "$supplied" =~ ^[A-Za-z0-9+/_=.-]+$ ]]; then tunnel_token=$supplied; break; fi
        printf '%s\n' 'Cloudflare에서 제공한 토큰 또는 Docker 명령을 입력하세요.'
    done
else
    auth_token=$(new_token)
fi

if [[ -f "$env_file" ]]; then
    confirm '기존 .env를 백업한 후 덮어쓸까요?' || fail '설정을 취소했습니다.'
    backup=$(mktemp "$env_file.bak-$(date +%Y%m%d-%H%M%S)-XXXXXX")
    cp -- "$env_file" "$backup"
    chmod 600 "$backup"
    printf '백업: %s\n' "${backup##*/}"
fi

mkdir -p -- "$shared"
if [[ "$shared" == "$repo_dir/shared" ]]; then shared=./shared; fi
escaped_shared=${shared//\'/\\\'}
draft=$(mktemp "$env_file.tmp-XXXXXX")
trap 'rm -f -- "$draft"' EXIT
{
    printf 'COMPOSE_PROFILES=%s\n' "$profile"
    printf "SHARED_PATH='%s'\n" "$escaped_shared"
    printf '%s\n' 'LOCAL_PORT=2999' 'TZ=Asia/Seoul'
    printf 'MCP_PUBLIC_URL=%s\nMCP_OAUTH_ENABLED=%s\nMCP_AUTH_TOKEN=%s\n' "$public_url" "$oauth" "$auth_token"
    printf 'MCP_OAUTH_APPROVAL_KEY=\nCLOUDFLARE_TUNNEL_TOKEN=%s\n' "$tunnel_token"
} > "$draft"
chmod 600 "$draft"
mv -f -- "$draft" "$env_file"
printf '%s\n' '.env가 준비됐습니다. Docker를 실행하고 다음 명령을 사용하세요.' 'docker compose up -d --build'
