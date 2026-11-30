. "$PSScriptRoot/common.ps1"
Assert-EnvFile

if ((Get-CodingMode) -eq 'tunnel') {
    Assert-Compose
    Read-CodingApprovalKey
} else {
    $token = Get-DotEnvValue 'MCP_AUTH_TOKEN'
    if (-not $token) { Stop-CodingMcp 'setup 스크립트로 로컬 Bearer 토큰을 만드세요.' }
    Write-Output $token
}
