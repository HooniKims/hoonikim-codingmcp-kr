# 4. ChatGPT 연결

② 도메인 연결 방식이나 ③ 시놀로지 방식에서만 쓸 수 있습니다. ChatGPT는 인터넷의 HTTPS 주소로만 연결하기 때문입니다.

## 먼저 알아 둘 것: 요금제

OpenAI 공식 문서(2026년 11월 기준)는 이렇게 안내합니다.

| 요금제 | 사용자 지정 MCP |
|---|---|
| Business, Enterprise, Edu | 전체 기능(파일 쓰기, 명령 실행 포함). 쓰기 동작은 실행 전에 확인을 받습니다. Business는 관리자가 만들어 공개합니다. |
| Pro | 읽기 기능만 |
| Plus, Free, Go | 문서에 따로 적혀 있지 않습니다 |

이 도구는 파일 쓰기와 명령 실행이 핵심이라 읽기 기능만으로는 쓰기 어렵습니다. 화면과 정책이 자주 바뀌니 연결이 안 되면 [OpenAI 도움말](https://help.openai.com/en/articles/12584461)에서 최신 내용을 확인합니다.

## 4-1. 서버 추가 (웹에서)

사용자 지정 MCP는 **웹 ChatGPT에서만 추가**할 수 있습니다.

1. 웹에서 [chatgpt.com/plugins](https://chatgpt.com/plugins)를 엽니다(왼쪽 메뉴의 **Plugins**).
2. **+** 버튼을 누르고 **Add custom MCP server**를 고릅니다.
3. 아래처럼 넣습니다.
   - 이름: `codingmcp`
   - **Connection**: `https://code.example.com/mcp` (내 도메인 뒤에 `/mcp`)
   - 인증: **OAuth**
   - OAuth 등록 방식을 고르는 칸이 보이면 **Dynamic Client Registration(DCR)**을 고릅니다. Client ID와 Secret은 비워 둡니다.
4. 경고 문구를 읽고 **I understand and want to continue** → **Create as a plugin**을 누릅니다.

회사·학교 워크스페이스에서는 메뉴 위치가 **Workspace settings → Apps → Create**일 수 있습니다.

## 4-2. 승인 키 넣기

**Create**를 누르면 작업 컴퓨터의 승인 화면이 새 창으로 열립니다.

1. 화면 아래의 **콜백 대상**이 `chatgpt.com`인지 확인합니다. 다른 주소면 키를 넣지 않습니다.
2. 승인 키를 확인합니다.
   - Mac: `./scripts/show-key.sh`
   - Windows: `powershell -ExecutionPolicy Bypass -File .\scripts\show-key.ps1`
   - 시놀로지: [7-5. 승인 키 확인](07_시놀로지_NAS.md#7-5-승인-키-확인)
3. 키를 붙여 넣고 **승인**을 누릅니다. ChatGPT 화면으로 돌아오면 도구 20개가 보입니다.
4. 도구 권한을 고르는 화면이 나오면 처음에는 실행할 때 확인하는 쪽을 권합니다.

## 4-3. 쓰기

새 대화의 입력창에서 **+**나 **@**로 `codingmcp`를 고른 뒤 부탁합니다.

> `/shared/AGENTS.md`를 먼저 읽어 줘. 그리고 `/shared/연습` 폴더에 버튼을 누르면 숫자가 올라가는 웹페이지를 만들고, `https://code.example.com/연습/`으로 열리게 해 줘.

다 되면 휴대폰 브라우저로 그 주소를 열어 봅니다.

## 휴대폰 앱에서

공식 문서에 따르면 사용자 지정 MCP는 웹에서만 추가할 수 있습니다. 웹에서 추가한 앱이 휴대폰 ChatGPT 앱에서도 동작하는지는 문서에 분명히 적혀 있지 않습니다. 참고 영상에서는 휴대폰 앱으로 작업하는 모습이 나옵니다. 내 계정에서 되는지는 직접 확인해 봅니다.

## 연결 끊기

- ChatGPT 쪽만 끊기: Plugins에서 `codingmcp`를 지웁니다.
- 모든 기기 연결을 한꺼번에 끊기: `scripts/reset-auth`를 실행합니다([8. 안전 수칙과 운영](08_안전수칙과_운영.md)).
