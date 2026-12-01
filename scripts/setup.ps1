. "$PSScriptRoot/common.ps1"

function Resolve-SharedFolder([string]$Path) {
    if ($Path -match '[\r\n]') { return }
    if ($Path -eq '~') { $Path = $HOME }
    if ($Path -match '^~[/\\]') { $Path = Join-Path $HOME $Path.Substring(2) }
    try {
        if ([IO.Path]::IsPathRooted($Path)) {
            $resolved = [IO.Path]::GetFullPath($Path)
        } else {
            $resolved = [IO.Path]::GetFullPath((Join-Path $RepoDir $Path))
        }
        $ancestor = $resolved
        while (-not (Test-Path -LiteralPath $ancestor -PathType Container)) {
            if (Test-Path -LiteralPath $ancestor) { return }
            $ancestor = Split-Path -Parent $ancestor
            if (-not $ancestor) { return }
        }
        # 연결된 폴더의 대상까지 따라가서 홈이나 루트 공유를 막는다.
        while ($ancestor) {
            $directory = Get-Item -LiteralPath $ancestor -Force
            if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                return
            }
            $ancestor = Split-Path -Parent $ancestor
        }
        return $resolved
    } catch {
        return
    }
}

Write-Output '1) 내 PC에서만 사용 (Claude Code·Codex)' '2) 도메인 연결 (ChatGPT·Claude 앱·휴대폰)'
do {
    $answer = Read-Host '연결 방식 [1]'
    if (-not $answer) { $answer = '1' }
    if ($answer -notin '1','2') { Write-Output '1 또는 2를 입력하세요.' }
} while ($answer -notin '1','2')

$windowsPaths = [IO.Path]::DirectorySeparatorChar -eq '\'
$comparison = [StringComparison]::Ordinal
if ($windowsPaths) { $comparison = [StringComparison]::OrdinalIgnoreCase }
$homePath = [IO.Path]::GetFullPath($HOME).TrimEnd('\','/')
$repoPath = $RepoDir.TrimEnd('\','/')
do {
    $inputPath = Read-Host '공유 폴더 [./shared]'
    if (-not $inputPath) { $inputPath = './shared' }
    $sharedPath = Resolve-SharedFolder $inputPath
    if (-not $sharedPath) {
        Write-Output '폴더 경로를 확인하세요. 심볼릭 링크나 정션이 없는 작업 폴더를 입력하세요.'
        continue
    }
    $pathPrefix = $sharedPath.TrimEnd('\','/') + [IO.Path]::DirectorySeparatorChar
    if ($sharedPath.TrimEnd('\','/') -eq [IO.Path]::GetPathRoot($sharedPath).TrimEnd('\','/') -or
        ($homePath + [IO.Path]::DirectorySeparatorChar).StartsWith($pathPrefix, $comparison) -or
        ($repoPath + [IO.Path]::DirectorySeparatorChar).StartsWith($pathPrefix, $comparison) -or
        (@('Documents', 'Desktop', 'Downloads') | ForEach-Object { Join-Path $homePath $_ }) -contains $sharedPath.TrimEnd('\','/')) {
        Write-Output '홈·문서·바탕화면·다운로드 폴더 전체, 루트, 설치 폴더 전체는 공유할 수 없습니다. 그 안에 작업 전용 폴더를 새로 만들어 입력하세요.'
        $sharedPath = $null
    }
} until ($sharedPath)

$selectedProfile = ''
$oauth = 'false'
$publicUrl = ''
$authToken = ''
$tunnelToken = ''
if ($answer -eq '2') {
    $selectedProfile = 'tunnel'
    $oauth = 'true'
    do {
        $publicUrl = ConvertTo-HttpsOrigin (Read-Host '공개 도메인')
        if (-not $publicUrl) { Write-Output '도메인 주소를 확인하세요. 예: code.example.com' }
    } until ($publicUrl)

    do {
        $secureInput = Read-Host 'Cloudflare 터널 토큰 또는 Docker 명령' -AsSecureString
        $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureInput)
        try {
            $tunnelToken = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer).Trim()
        } finally {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
            $secureInput.Dispose()
        }
        if ($tunnelToken -cmatch '--token(?:\s+|=)["'']?([A-Za-z0-9+/_=.-]+)') {
            $tunnelToken = $Matches[1]
        }
        if ($tunnelToken -cnotmatch '^[A-Za-z0-9+/_=.-]+$') {
            Write-Output 'Cloudflare에서 제공한 토큰 또는 Docker 명령을 입력하세요.'
            $tunnelToken = ''
        }
    } until ($tunnelToken)
} else {
    $authToken = New-CodingToken
}

if (Test-Path -LiteralPath $EnvFile -PathType Leaf) {
    if (-not (Confirm-CodingAction '기존 .env를 백업한 후 덮어쓸까요?')) {
        Stop-CodingMcp '설정을 취소했습니다.'
    }
    $backup = "$EnvFile.bak-$(Get-Date -Format yyyyMMdd-HHmmss)-$([Guid]::NewGuid().ToString('N').Substring(0,6))"
    [IO.File]::Copy($EnvFile, $backup)
    Write-Output "백업: $(Split-Path -Leaf $backup)"
}

[void][IO.Directory]::CreateDirectory($sharedPath)
if ($sharedPath.Equals((Join-Path $RepoDir 'shared'), $comparison)) {
    $sharedPath = './shared'
} elseif ($windowsPaths) {
    $sharedPath = $sharedPath.Replace('\','/')
}
$sharedPath = $sharedPath.Replace("'", "\'")
Set-DotEnvFile @(
    "COMPOSE_PROFILES=$selectedProfile", "SHARED_PATH='$sharedPath'", 'LOCAL_PORT=2999', 'TZ=Asia/Seoul',
    "MCP_PUBLIC_URL=$publicUrl", "MCP_OAUTH_ENABLED=$oauth", "MCP_AUTH_TOKEN=$authToken",
    'MCP_OAUTH_APPROVAL_KEY=', "CLOUDFLARE_TUNNEL_TOKEN=$tunnelToken"
)
Write-Output '.env가 준비됐습니다. Docker를 실행하고 다음 명령을 사용하세요.' 'docker compose up -d --build'
