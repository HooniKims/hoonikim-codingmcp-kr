. "$PSScriptRoot/common.ps1"
Assert-EnvFile
Assert-Compose

$mode = Get-CodingMode
if (-not (Confirm-CodingAction '인증을 초기화하면 기존 연결이 모두 끊깁니다. 계속할까요?')) {
    Stop-CodingMcp '초기화를 취소했습니다.'
}
if ($mode -eq 'tunnel') {
    # 서버가 인증 상태를 다시 쓰지 않도록 두 서비스를 먼저 중지한다.
    docker compose stop cloudflared workmachine
    if ($LASTEXITCODE -ne 0) { Stop-CodingMcp '컨테이너를 중지하지 못했습니다.' }
    docker compose run --rm --no-deps --entrypoint /bin/sh workmachine -c 'rm -f /var/lib/cokacremote/oauth-state.json /var/lib/cokacremote/oauth-approval-key'
    if ($LASTEXITCODE -ne 0) { Stop-CodingMcp 'OAuth 상태를 초기화하지 못했습니다.' }
    $replacement = ''
} else {
    $replacement = New-CodingToken
}

$lines = @([IO.File]::ReadAllLines($EnvFile) | Where-Object {
    -not $_.StartsWith('MCP_AUTH_TOKEN=', [StringComparison]::Ordinal) -and
        ($mode -ne 'tunnel' -or -not $_.StartsWith('MCP_OAUTH_APPROVAL_KEY=', [StringComparison]::Ordinal))
})
$lines += "MCP_AUTH_TOKEN=$replacement"
if ($mode -eq 'tunnel') { $lines += 'MCP_OAUTH_APPROVAL_KEY=' }
Set-DotEnvFile $lines

if ($mode -eq 'tunnel') {
    docker compose up -d --force-recreate --wait --wait-timeout 120
    if ($LASTEXITCODE -ne 0) { Stop-CodingMcp 'docker compose ps와 서비스 로그를 확인하세요.' }
    Write-Output '새 OAuth 승인 키입니다.'
    Read-CodingApprovalKey
} else {
    docker compose up -d --force-recreate --wait --wait-timeout 120 workmachine
    if ($LASTEXITCODE -ne 0) { Stop-CodingMcp 'docker compose ps와 서비스 로그를 확인하세요.' }
    Write-Output '새 로컬 Bearer 토큰입니다.' $replacement
}
