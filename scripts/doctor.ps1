param([Alias('BASE_URL')][string]$BaseUrl = $env:BASE_URL)

. "$PSScriptRoot/common.ps1"

$problems = 0
function Write-Problem([string]$Message) {
    Write-Output "문제: $Message"
    $script:problems++
}

$mode = Get-CodingMode
if ($BaseUrl -and $env:MCP_OAUTH_ENABLED -ceq 'true') { $mode = 'tunnel' }
if (-not $BaseUrl) {
    Assert-EnvFile
    Assert-Compose
    Write-Output 'OK: Docker와 Compose가 설치되어 있습니다.'
    $services = @('workmachine')
    if ($mode -eq 'tunnel') { $services += 'cloudflared' }
    foreach ($service in $services) {
        $running = docker compose ps --status running -q $service 2>$null
        if ($LASTEXITCODE -eq 0 -and $running) {
            Write-Output "OK: $service 서비스가 실행 중입니다."
        } else {
            Write-Problem "$service 서비스의 상태와 로그를 확인하세요. docker compose ps 명령을 사용할 수 있습니다."
        }
    }
    $base = "http://127.0.0.1:$(Get-LocalPort)"
} else {
    $base = $BaseUrl.TrimEnd('/')
}

if ($mode -eq 'local' -and $base -cnotmatch '^http://(localhost|127\.0\.0\.1):[0-9]+$') {
    Stop-CodingMcp '로컬 Bearer 검사는 http://127.0.0.1 또는 http://localhost의 포트로 실행하세요.'
}

$curlApp = Get-Command curl.exe, curl -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $curlApp) { Stop-CodingMcp 'HTTP 연결을 검사하려면 curl을 설치하세요.' }
$curlPath = $curlApp.Source
$nullDevice = if ([IO.Path]::DirectorySeparatorChar -eq '\') { 'NUL' } else { '/dev/null' }

function Test-CodingHealth([string]$Address) {
    try {
        $json = & $curlPath -fsS --max-time 12 "$Address/health" 2>$null
        return $LASTEXITCODE -eq 0 -and ($json | ConvertFrom-Json).status -eq 'ok'
    } catch {
        return $false
    }
}

function Invoke-CodingMcp([string]$Body) {
    try {
        $raw = $Body | & $curlPath -fsS --max-time 12 -H "Authorization: Bearer $token" `
            -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' `
            -H "MCP-Protocol-Version: $protocol" --data-binary '@-' "$base/mcp" 2>$null
        if ($LASTEXITCODE -eq 0) { return $raw | ConvertFrom-Json }
    } catch {
        return
    }
}

if (Test-CodingHealth $base) {
    Write-Output "OK: $base/health"
} else {
    Write-Problem "$base/health에 응답이 없습니다. 포트와 workmachine 로그를 확인하세요."
}
$status = & $curlPath -sS --max-time 12 -o $nullDevice -w '%{http_code}' "$base/mcp" 2>$null
if ($LASTEXITCODE -eq 0 -and $status -eq '401') {
    Write-Output 'OK: 인증 없는 /mcp 요청은 401입니다.'
} else {
    Write-Problem '/mcp의 인증 없는 요청이 401인지 확인하세요. .env 인증 설정과 서비스 로그를 점검하세요.'
}

if ($mode -eq 'tunnel') {
    $url = Get-PublicOrigin
    if (Test-CodingHealth $url) {
        Write-Output "OK: $url/health"
    } else {
        Write-Problem '공개 /health에 응답이 없습니다. Cloudflare 연결 상태와 서비스 주소를 확인하세요.'
    }
} else {
    $token = Get-DotEnvValue 'MCP_AUTH_TOKEN'
    if ($BaseUrl -and $env:MCP_AUTH_TOKEN) { $token = $env:MCP_AUTH_TOKEN }
    $protocol = '2025-03-26'
    if ($token -cnotmatch '^[A-Za-z0-9._~+/-]+=*$') {
        Write-Problem '.env의 Bearer 토큰을 확인하세요. setup 스크립트로 새로 만들 수 있습니다.'
    } else {
        $reply = Invoke-CodingMcp '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"codingmcp-doctor","version":"1"}}}'
        if ($reply.result.protocolVersion -match '^\d{4}-\d{2}-\d{2}$') {
            $protocol = $reply.result.protocolVersion
            Write-Output 'OK: Bearer initialize 통과'
            $reply = Invoke-CodingMcp '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
            $count = @($reply.result.tools).Count
            if ($count -ge 20) {
                Write-Output "OK: Bearer tools/list 통과 (${count}개)"
            } else {
                Write-Problem 'tools/list가 실패했거나 도구가 20개 미만입니다. 이미지 빌드와 서버 로그를 확인하세요.'
            }
        } else {
            Write-Problem 'Bearer initialize에 실패했습니다. .env의 토큰과 컨테이너 설정을 확인하세요.'
        }
    }
}
if ($problems -gt 0) { exit 1 }
