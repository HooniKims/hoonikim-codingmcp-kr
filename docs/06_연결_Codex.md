# 6. Codex 연결

OpenAI Codex(CLI, IDE 확장, 앱)는 같은 설정 파일(`~/.codex/config.toml`)을 함께 씁니다. 한 번 등록하면 모두에서 보입니다.

연결 명령은 `scripts/client-config`가 내 설정에 맞게 만들어 줍니다. 아래는 예시입니다.

## ① 내 PC에서만 (토큰)

토큰을 환경변수에 넣고, 그 변수 이름을 Codex에 알려 줍니다. 그러면 토큰이 설정 파일에 그대로 적히지 않습니다.

Mac (zsh):

```sh
echo 'export CODINGMCP_TOKEN="여기에_토큰"' >> ~/.zshrc
source ~/.zshrc
codex mcp add codingmcp --url http://127.0.0.1:2999/mcp --bearer-token-env-var CODINGMCP_TOKEN
```

Windows (PowerShell):

```powershell
[Environment]::SetEnvironmentVariable("CODINGMCP_TOKEN", "여기에_토큰", "User")
# PowerShell 창을 닫고 새로 연 뒤
codex mcp add codingmcp --url http://127.0.0.1:2999/mcp --bearer-token-env-var CODINGMCP_TOKEN
```

Codex 앱을 쓴다면 환경변수를 넣은 뒤 앱을 다시 시작합니다.

## ② 도메인 연결 (OAuth)

```sh
codex mcp add codingmcp --url https://code.example.com/mcp
codex mcp login codingmcp
```

브라우저에 승인 화면이 열리면 **콜백 대상**이 `localhost`나 `127.0.0.1`인지 확인하고 승인 키를 넣습니다.

## 확인

```sh
codex mcp list
```

Codex에서 "codingmcp로 `/shared` 목록을 보여 줘"라고 해 봅니다.

## 설정 파일로 직접 넣기

`~/.codex/config.toml`에 아래처럼 직접 적어도 결과는 같습니다.

```toml
[mcp_servers.codingmcp]
url = "http://127.0.0.1:2999/mcp"
bearer_token_env_var = "CODINGMCP_TOKEN"
# 오래 걸리는 빌드가 있으면 늘립니다(초)
tool_timeout_sec = 600
```

② 방식이면 `url`을 `https://code.example.com/mcp`로 바꾸고 `bearer_token_env_var` 줄은 지운 뒤 `codex mcp login codingmcp`를 실행합니다.

출처: [Codex MCP 문서](https://learn.chatgpt.com/docs/extend/mcp?surface=cli)

## 연결 지우기

```sh
codex mcp logout codingmcp   # OAuth 로그인만 지우기
codex mcp remove codingmcp   # 등록 자체를 지우기
```
