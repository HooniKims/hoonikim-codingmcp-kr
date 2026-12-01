# 5. Claude 연결

| 쓰는 곳 | ① 내 PC에서만 | ② 도메인 연결 |
|---|---|---|
| Claude Code (터미널) | 됨 (토큰) | 됨 (OAuth) |
| Claude 앱 (웹·데스크톱·휴대폰) | 안 됨 | 됨 (OAuth) |

Claude Code는 원래 내 PC의 파일과 터미널을 직접 다룹니다. 이 도구를 붙이면 Claude Code가 Docker 작업 컴퓨터 안에서도 일할 수 있습니다. 프로그램을 시험 삼아 설치하거나 서버를 띄울 때 쓰면 내 PC를 건드리지 않아도 됩니다.

## 5-1. Claude Code

연결 명령은 `scripts/client-config`가 내 설정에 맞게 만들어 줍니다. 아래는 예시입니다.

### ① 내 PC에서만 (토큰)

```sh
claude mcp add --transport http codingmcp http://127.0.0.1:2999/mcp \
  --header "Authorization: Bearer 여기에_토큰"
```

- 토큰은 `scripts/client-config.sh --show-token` 또는 `scripts/show-key.sh`로 봅니다.
- 이 명령은 지금 폴더에서만 쓰도록 등록합니다. 모든 폴더에서 쓰려면 `--scope user`를 붙입니다.

### ② 도메인 연결 (OAuth)

```sh
claude mcp add --transport http codingmcp https://code.example.com/mcp
```

1. Claude Code를 실행하고 `/mcp`를 입력합니다.
2. `codingmcp`를 골라 인증을 시작하면 브라우저에 승인 화면이 열립니다.
3. **콜백 대상**이 `localhost`인지 확인하고 승인 키를 넣습니다.

토큰은 자동으로 갱신됩니다. 연결을 지우려면 `/mcp` 메뉴의 **Clear authentication**을 고릅니다.

### 확인

```sh
claude mcp list
```

`codingmcp`가 연결됨(✓)이면 됩니다. Claude Code에서 "codingmcp로 `/shared` 목록을 보여 줘"라고 해 봅니다.

출처: [Claude Code MCP 문서](https://code.claude.com/docs/en/mcp)

## 5-2. Claude 앱 (웹·데스크톱·휴대폰)

② 도메인 연결 방식에서만 됩니다. Claude 앱은 Anthropic 서버를 거쳐 내 도메인으로 연결되기 때문입니다.

요금제: Free, Pro, Max, Team, Enterprise 모두 사용자 지정 커넥터를 추가할 수 있습니다. Free는 1개까지입니다.

1. [claude.ai](https://claude.ai)에서 **Customize → Connectors**를 엽니다.
2. **+ Add → Add custom connector**를 누릅니다.
3. 이름에 `codingmcp`, URL에 `https://code.example.com/mcp`를 넣고 **Continue**를 누릅니다.
4. 인증 방식은 OAuth로 감지됩니다. **OAuth client**는 **Register automatically**(자동 등록)를 고르고 **Sign in now**로 진행합니다.
5. 승인 화면에서 **콜백 대상**이 `claude.ai`인지 확인하고 승인 키를 넣습니다.

Team·Enterprise는 조직 소유자가 **Organization settings → Connectors**에서 먼저 추가해야 할 수 있습니다.

새 대화에서 커넥터 메뉴로 `codingmcp`를 켠 뒤 부탁합니다. 웹에서 추가한 커넥터가 휴대폰 앱에 바로 보이는지는 공식 문서에 적혀 있지 않습니다. 직접 확인해 봅니다.

출처: [Claude 사용자 지정 커넥터 안내](https://support.claude.com/en/articles/11175166)

## 주의

- 주소에 `:2999` 같은 포트 번호를 붙이지 않습니다. Claude 앱은 443 포트(https 기본)로만 연결합니다.
- 도구 권한을 고르는 메뉴가 있으면 처음에는 매번 확인하는 쪽을 권합니다.
