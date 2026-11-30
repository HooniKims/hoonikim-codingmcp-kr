# codingmcp 작업 지침

- 저장소 이름은 `hoonikim-codeingmcp-kr`, Compose 프로젝트와 MCP 이름은 `codingmcp`, 작업 서비스 이름은 `workmachine`을 쓴다.
- 원본 `cokacremote`는 고정 커밋 `d7ceca39a0308d4a91238d35e5599ece30e69a19`와 현재 의존성 패치를 기준으로 빌드한다.
- 설명서, 코드 주석과 사용자 안내는 한국어로 쓴다. 컨테이너의 `templates/AGENTS.md`는 기존 영어 형식을 따르고, 학생 실명과 평가 정보를 저장하지 않는 규칙을 유지한다.
- 실제 키, 토큰과 `.env`를 커밋하거나 로그에 출력하지 않는다. 검증에는 테스트용 키만 사용한다.
- macOS 기본 Bash 3.2와 Windows PowerShell 5.1에서 실행되는 문법을 유지한다. 서버를 변경하면 로컬 Bearer와 터널 OAuth 연결을 모두 확인한다.
