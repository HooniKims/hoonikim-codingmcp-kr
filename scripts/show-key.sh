#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
require_env

if [[ "$(current_mode)" == tunnel ]]; then
    require_compose
    print_approval_key
else
    token=$(read_env MCP_AUTH_TOKEN)
    [[ -n "$token" ]] || fail 'setup 스크립트로 로컬 Bearer 토큰을 만드세요.'
    printf '%s\n' "$token"
fi
