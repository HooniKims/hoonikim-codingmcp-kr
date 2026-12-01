# hoonikim-codingmcp-kr

ChatGPT, Claude, Codex가 내 컴퓨터 안의 **Docker 작업 컴퓨터**에서 코드를 쓰고 실행하도록 연결해 주는 설치 꾸러미입니다. 휴대폰 ChatGPT 앱으로 "게시판 만들어 줘"라고 하면 작업 컴퓨터에 파일이 생깁니다. 만든 웹페이지는 내 도메인 주소로 바로 열어 볼 수 있습니다.

[cokacremote](https://github.com/kstost/cokacremote)(MIT 라이선스)를 고정 버전으로 받아 쓰고, 한국어 안내와 설정 도구를 더했습니다. 참고 영상: [챗GPT가 내 컴퓨터 상에서 AI 코딩 에이전트로써 작동하게 하는 방법](https://youtu.be/xJQ1pbQyMiw)

```text
ChatGPT · Claude · Codex
        │  MCP (HTTPS 또는 내 PC 안의 주소)
        ▼
  Docker 작업 컴퓨터 (Ubuntu)
   ├─ 명령 실행, 파일 읽기·쓰기, 빌드·테스트
   ├─ Playwright로 화면 확인
   └─ /shared  ←→  내 PC의 작업 폴더 하나
```

AI가 다룰 수 있는 내 PC의 폴더는 처음에 고른 **작업 폴더 하나뿐**입니다. 나머지 파일은 보이지 않습니다.

## 어떤 방식으로 쓸지 먼저 고릅니다

| 방식 | 이런 분께 | 필요한 것 | 연결할 수 있는 곳 |
|---|---|---|---|
| **① 내 PC에서만** | Claude Code·Codex를 Docker 안에서만 일하게 하고 싶을 때 | Docker Desktop | Claude Code, Codex |
| **② 도메인 연결** | ChatGPT나 Claude 앱, 휴대폰으로 바이브코딩하고 싶을 때 | Docker Desktop, 내 도메인, Cloudflare 무료 계정 | ChatGPT, Claude 앱, Claude Code, Codex |
| **③ 시놀로지 NAS** | 컴퓨터를 꺼 두어도 항상 켜져 있게 하고 싶을 때 | Container Manager, 내 도메인, Cloudflare | ②와 같음 |

처음이라면 ①로 설치해 보고, 잘 되면 `scripts/setup`을 다시 실행해 ②로 바꾸면 됩니다.

## 빠른 시작 (① 내 PC에서만)

Docker Desktop이 켜져 있어야 합니다. 설치 방법은 [1. Docker 설치](docs/01_도커_설치.md)에 있습니다.

Mac 터미널:

```sh
git clone https://github.com/HooniKims/hoonikim-codingmcp-kr.git
cd hoonikim-codingmcp-kr
./scripts/setup.sh          # 질문에 답하면 설정 파일(.env)이 만들어집니다
docker compose up -d --build
./scripts/doctor.sh         # 모두 OK인지 확인
./scripts/client-config.sh  # Claude Code·Codex 연결 명령을 보여 줍니다
```

Windows PowerShell:

```powershell
git clone https://github.com/HooniKims/hoonikim-codingmcp-kr.git
cd hoonikim-codingmcp-kr
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
docker compose up -d --build
powershell -ExecutionPolicy Bypass -File .\scripts\doctor.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\client-config.ps1
```

처음 빌드는 Ubuntu와 브라우저(Chromium)를 내려받느라 10분쯤 걸립니다.

## 안내서

| 순서 | 문서 | 내용 |
|---|---|---|
| 1 | [Docker 설치](docs/01_도커_설치.md) | Mac·Windows에 Docker Desktop 설치하기 |
| 2 | [내 PC에 설치](docs/02_설치_내PC.md) | 설정 마법사, 실행, 점검 |
| 3 | [도메인과 Cloudflare 터널](docs/03_도메인_클라우드플레어.md) | ② 방식에 필요한 준비 |
| 4 | [ChatGPT 연결](docs/04_연결_ChatGPT.md) | 웹과 휴대폰 앱 |
| 5 | [Claude 연결](docs/05_연결_Claude.md) | Claude Code, Claude 앱 |
| 6 | [Codex 연결](docs/06_연결_Codex.md) | Codex CLI·앱 |
| 7 | [시놀로지 NAS에 설치](docs/07_시놀로지_NAS.md) | ③ 방식 |
| 8 | [안전 수칙과 운영](docs/08_안전수칙과_운영.md) | 키 관리, 백업, 키 교체 |
| 9 | [문제 해결](docs/09_문제해결.md) | 자주 막히는 곳 |

## 설치를 AI에게 맡기기

Claude Code나 Codex에 아래처럼 부탁하면 설치 대부분을 대신해 줍니다. 대괄호 안은 내 환경에 맞게 바꿉니다.

```text
https://github.com/HooniKims/hoonikim-codingmcp-kr 의 README와 docs를 읽고
내 [Mac/Windows]에 [① 내 PC에서만 / ② 도메인 연결] 방식으로 설치해 줘.
작업 폴더는 [폴더 경로]로 해 줘. Docker Desktop이 켜져 있는지 먼저 확인하고,
설치가 끝나면 scripts/doctor 결과를 보여 줘.
Cloudflare 토큰이나 승인 키처럼 내가 직접 넣어야 하는 값은 어디에 넣을지 알려 줘.
```

## 꼭 지켜 주세요

- 작업 폴더는 **새로 만든 빈 폴더**로 합니다. 문서 폴더나 홈 폴더 전체를 연결하면 AI가 그 안의 파일을 지울 수 있습니다.
- 학생 이름, 성적, 상담 기록 같은 개인정보는 작업 폴더에 넣지 않습니다. ② 방식으로 만든 웹앱은 곧바로 인터넷에 공개됩니다.
- 승인 키와 토큰은 비밀번호처럼 다룹니다. 남에게 보내거나 깃허브에 올리지 않습니다.

자세한 내용은 [안전 수칙과 운영](docs/08_안전수칙과_운영.md)에 있습니다.

## 출처와 라이선스

- 원본: [kstost/cokacremote](https://github.com/kstost/cokacremote) 커밋 `d7ceca3` (MIT)
- 이 저장소: MIT. [LICENSE](LICENSE)에 원본 저작권 표기를 함께 둡니다.
- 이 소프트웨어는 AI에게 컴퓨터 명령 실행 권한을 줍니다. 사용에 따른 책임은 사용자에게 있습니다.
