# 다른 스크립트에서 불러온 뒤 저장소 위치를 기준으로 작업한다.
$ErrorActionPreference = 'Stop'
$RepoDir = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $RepoDir
$EnvFile = Join-Path $RepoDir '.env'

function Stop-CodingMcp([string]$Message) {
    [Console]::Error.WriteLine("문제: $Message")
    exit 1
}

function Get-DotEnvValue([string]$Name) {
    $value = ''
    if (Test-Path -LiteralPath $EnvFile -PathType Leaf) {
        foreach ($line in [IO.File]::ReadAllLines($EnvFile)) {
            if ($line.StartsWith("$Name=", [StringComparison]::Ordinal)) {
                $value = $line.Substring($Name.Length + 1)
            }
        }
    }
    if ($value.Length -ge 2 -and
        (($value.StartsWith("'") -and $value.EndsWith("'")) -or
        ($value.StartsWith('"') -and $value.EndsWith('"')))) {
        return $value.Substring(1, $value.Length - 2)
    }
    return ($value -replace '[ \t]#.*$', '')
}

function Assert-EnvFile {
    if (-not (Test-Path -LiteralPath $EnvFile -PathType Leaf)) {
        Stop-CodingMcp 'setup 스크립트로 .env를 먼저 만드세요.'
    }
}

function Get-CodingMode {
    $profiles = (Get-DotEnvValue 'COMPOSE_PROFILES') -split ','
    if (($profiles.Trim() -ccontains 'tunnel') -or (Get-DotEnvValue 'MCP_OAUTH_ENABLED') -ceq 'true') {
        return 'tunnel'
    }
    return 'local'
}

function Get-LocalPort {
    $value = Get-DotEnvValue 'LOCAL_PORT'
    if (-not $value) { return 2999 }
    $portNumber = 0
    if ($value -notmatch '^\d{1,5}$' -or -not [int]::TryParse($value, [ref]$portNumber) -or
        $portNumber -lt 1 -or $portNumber -gt 65535) {
        Stop-CodingMcp '.env의 LOCAL_PORT에 1부터 65535 사이의 포트 번호를 입력하세요.'
    }
    return $portNumber
}

function ConvertTo-HttpsOrigin([string]$Value) {
    $address = $Value.Trim().TrimEnd('/') -creplace '/mcp$', ''
    if ($address -notmatch '://') { $address = "https://$address" }
    if ($address -cmatch '^https://[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]+)?$') {
        return $address
    }
}

function Get-PublicOrigin {
    $raw = Get-DotEnvValue 'MCP_PUBLIC_URL'
    $origin = ConvertTo-HttpsOrigin $raw
    if (-not $raw.StartsWith('https://') -or -not $origin) {
        Stop-CodingMcp '.env의 MCP_PUBLIC_URL에 HTTPS 공개 주소를 입력하세요.'
    }
    return $origin
}

function Assert-Compose {
    if (-not (Get-Command docker -CommandType Application -ErrorAction SilentlyContinue)) {
        Stop-CodingMcp 'Docker를 설치하고 실행하세요.'
    }
    docker compose version *> $null
    if ($LASTEXITCODE -ne 0) {
        Stop-CodingMcp 'Docker Compose v2를 설치하거나 Docker Desktop을 업데이트하세요.'
    }
}

function Confirm-CodingAction([string]$Message) {
    return (Read-Host "$Message [y/N]") -match '^(y|yes)$'
}

function New-CodingToken {
    $bytes = New-Object byte[] 32
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rng.GetBytes($bytes)
        return [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
    } finally {
        $rng.Dispose()
    }
}

function Set-DotEnvFile([string[]]$Lines) {
    $draft = "$EnvFile.tmp-$([Guid]::NewGuid().ToString('N'))"
    try {
        [IO.File]::WriteAllLines($draft, $Lines, [Text.UTF8Encoding]::new($false))
        if (Test-Path -LiteralPath $EnvFile -PathType Leaf) {
            [IO.File]::Replace($draft, $EnvFile, "$draft.bak")
        } else {
            [IO.File]::Move($draft, $EnvFile)
        }
    } finally {
        Remove-Item -LiteralPath $draft, "$draft.bak" -Force -ErrorAction SilentlyContinue
    }
}

function Read-CodingApprovalKey {
    # 이미지의 Bash가 환경변수 또는 파일에 저장된 승인 키를 읽는다.
    $body = 'if [[ -n ${MCP_OAUTH_APPROVAL_KEY:-} ]]; then printenv MCP_OAUTH_APPROVAL_KEY; else cat ${MCP_OAUTH_APPROVAL_KEY_FILE:-/var/lib/cokacremote/oauth-approval-key}; fi'
    $key = docker compose exec -T workmachine /bin/bash -c $body
    if ($LASTEXITCODE -ne 0 -or -not $key) {
        Stop-CodingMcp 'workmachine이 실행 중인지 확인하고 다시 시도하세요.'
    }
    return $key
}
