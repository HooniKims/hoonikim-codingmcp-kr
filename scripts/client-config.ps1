. "$PSScriptRoot/common.ps1"
Assert-EnvFile

if ($args.Count -gt 1 -or ($args.Count -eq 1 -and $args[0] -notin '--show-token', '-ShowToken')) {
    Stop-CodingMcp '사용법: client-config.ps1 [--show-token]'
}

if ((Get-CodingMode) -eq 'tunnel') {
    $baseUrl = Get-PublicOrigin
    $url = "$baseUrl/mcp"
    Write-Output 'Claude Code' "claude mcp add --transport http codingmcp $url" 'Claude Code에서 /mcp를 열어 인증하세요.' ''
    Write-Output 'Codex' "codex mcp add codingmcp --url $url" 'codex mcp login codingmcp' ''
    Write-Output 'ChatGPT·Claude 앱에 입력할 MCP URL' $url
} else {
    $port = Get-LocalPort
    $url = "http://127.0.0.1:$port/mcp"
    $token = '<토큰>'
    if ($args.Count -eq 1) {
        $token = Get-DotEnvValue 'MCP_AUTH_TOKEN'
        if ($token -cnotmatch '^[A-Za-z0-9._~+/-]+=*$') { Stop-CodingMcp '.env의 Bearer 토큰을 확인하세요.' }
    }
    Write-Output 'Claude Code' "claude mcp add --transport http codingmcp $url --header `"Authorization: Bearer $token`"" ''
    Write-Output 'Codex' "`$env:CODINGMCP_TOKEN = '$token'" "codex mcp add codingmcp --url $url --bearer-token-env-var CODINGMCP_TOKEN"
}
