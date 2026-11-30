#!/usr/bin/env bash
set -euo pipefail
umask 077

base=${1:-${BASE_URL:-http://localhost:2999}}
base=${base%/}
if [[ ! "$base" =~ ^http://(localhost|127\.0\.0\.1):[0-9]+$ ]]; then
    printf '%s\n' 'OAuth 스모크 테스트에는 루프백 HTTP 주소를 입력하세요.' >&2
    exit 1
fi
: "${MCP_TEST_APPROVAL_KEY:?테스트용 승인 키를 지정하세요}"
headers=$(mktemp)
trap 'rm -f -- "$headers"' EXIT

request() {
    curl -fsS --max-time 12 "$@"
}

resource="$base/mcp"
callback='http://127.0.0.1:49152/codingmcp-smoke'
request "$base/.well-known/oauth-authorization-server" |
    jq -e --arg base "$base" '.registration_endpoint == ($base + "/register") and (.code_challenge_methods_supported | index("S256") != null)' >/dev/null

registration=$(request -H 'Content-Type: application/json' --data-binary "$(jq -cn --arg uri "$callback" \
    '{redirect_uris:[$uri],client_name:"codingmcp-smoke",token_endpoint_auth_method:"none",grant_types:["authorization_code"],response_types:["code"],scope:"mcp:tools"}')" "$base/register")
client_id=$(jq -er '.client_id | strings | select(length > 0)' <<< "$registration")
verifier=$(openssl rand -hex 32)
challenge=$(printf '%s' "$verifier" | openssl dgst -sha256 -binary | openssl base64 -A | tr '/+' '_-' | tr -d '=')
state='codingmcp-smoke-state'

status=$(request -D "$headers" -o /dev/null -w '%{http_code}' \
    --data-urlencode "client_id=$client_id" --data-urlencode "redirect_uri=$callback" \
    --data-urlencode 'response_type=code' --data-urlencode 'scope=mcp:tools' \
    --data-urlencode "code_challenge=$challenge" --data-urlencode 'code_challenge_method=S256' \
    --data-urlencode "resource=$resource" --data-urlencode "state=$state" \
    --data-urlencode "access_key=$MCP_TEST_APPROVAL_KEY" "$base/authorize")
if [[ "$status" != 303 ]]; then
    printf '문제: OAuth 승인 응답이 303이 아닙니다 (%s).\n' "$status" >&2
    exit 1
fi
redirect=$(awk 'tolower($1) == "location:" {sub(/\r$/, "", $2); print $2}' "$headers")
[[ "$redirect" == "$callback?"* ]] && [[ "${redirect#*\?}" == *"state=$state"* ]]
code=$(printf '%s\n' "${redirect#*\?}" | tr '&' '\n' | sed -n 's/^code=//p')
[[ "$code" =~ ^[A-Za-z0-9_-]+$ ]]

token_response=$(request --data-urlencode 'grant_type=authorization_code' --data-urlencode "client_id=$client_id" \
    --data-urlencode "redirect_uri=$callback" --data-urlencode "resource=$resource" \
    --data-urlencode "code=$code" --data-urlencode "code_verifier=$verifier" "$base/token")
token=$(jq -er '.access_token | strings | select(length > 0)' <<< "$token_response")
printf 'Authorization: Bearer %s\n' "$token" |
    request --header @- -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
        --data-binary '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}' "$resource" |
    jq -e '.result.tools | arrays | length >= 20' >/dev/null
printf '%s\n' 'OK: OAuth 검색, 동적 등록, 승인, PKCE 교환, tools/list 통과'
