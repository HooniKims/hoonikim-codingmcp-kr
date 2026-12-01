# 7. 시놀로지 NAS에 설치

NAS에 설치하면 PC를 꺼 두어도 작업 컴퓨터가 계속 켜져 있습니다. ② 도메인 연결 방식으로만 씁니다.

## 준비

- DSM 7.2 이상과 **Container Manager**(패키지 센터에서 설치)
- [3. 도메인과 Cloudflare 터널](03_도메인_클라우드플레어.md)에서 만든 **도메인**과 **터널 토큰**
- 파일을 올릴 수 있는 File Station 권한

Intel·AMD CPU NAS(모델명 끝이 `+`인 경우가 많음)를 권장합니다. ARM NAS에서는 일부 프로그램 설치가 안 될 수 있습니다.

## 7-1. 파일 올리기

1. 이 저장소를 **Code → Download ZIP**으로 내려받아 PC에서 압축을 풉니다.
2. File Station에서 `docker` 공유 폴더 아래에 `codingmcp` 폴더를 만듭니다. 예: `/volume1/docker/codingmcp`
3. 압축을 푼 폴더 안의 파일과 폴더를 **모두** 그 안에 올립니다.
4. NAS에 올라간 파일 중 두 개를 손봅니다.
   - `compose.yaml`은 지웁니다. PC용 설정이라 NAS에서는 쓰지 않습니다.
   - `compose.synology.yaml`의 이름을 **`docker-compose.yml`**로 바꿉니다.
5. 같은 폴더 안에 빈 `shared` 폴더를 만듭니다. AI가 쓰는 작업 폴더입니다.

## 7-2. 설정 파일 만들기

PC에서 `.env.example`을 복사해 이름을 `.env`로 바꾸고, 메모장이나 텍스트 편집기로 열어 아래 두 줄을 채운 다음 NAS의 `codingmcp` 폴더에 올립니다.

```dotenv
MCP_PUBLIC_URL=https://code.example.com
CLOUDFLARE_TUNNEL_TOKEN=여기에_터널_토큰
```

- `MCP_PUBLIC_URL` 끝에 `/mcp`나 `/`를 붙이지 않습니다.
- 토큰은 Cloudflare가 보여 준 명령에서 `--token` 뒤의 긴 값만 넣습니다.
- Windows에서 `.env`처럼 점으로 시작하는 파일 이름이 안 만들어지면 `env.txt`로 저장해 올린 뒤 File Station에서 이름을 `.env`로 바꿉니다.

## 7-3. 프로젝트 만들기

1. **Container Manager → 프로젝트 → 생성**을 엽니다.
2. 프로젝트 이름은 `codingmcp`, 경로는 위에서 만든 `codingmcp` 폴더를 고릅니다.
3. 소스는 **기존 docker-compose.yml 사용**을 고릅니다.
4. 웹 포털(Web Station) 설정은 건너뜁니다.
5. **완료**를 누르면 빌드와 실행이 시작됩니다. 처음에는 10~20분 걸립니다.

`workmachine`과 `cloudflared` 두 컨테이너가 실행 중이면 됩니다. 시작, 중지, 재시작은 Container Manager의 프로젝트 화면에서 합니다. [시놀로지 프로젝트 설명서](https://kb.synology.com/ko-kr/DSM/help/ContainerManager/docker_project?version=7)

## 7-4. Cloudflare 경로 연결과 확인

[3. 도메인과 Cloudflare 터널](03_도메인_클라우드플레어.md)의 **경로 연결** 단계를 진행합니다. 서비스 URL은 PC와 같은 `http://localhost:2999`입니다.

브라우저에서 `https://내도메인/health`를 열어 `"status":"ok"`가 보이면 성공입니다.

## 7-5. 승인 키 확인

ChatGPT나 Claude를 연결할 때 승인 키가 필요합니다.

1. Container Manager → **컨테이너** → `workmachine`으로 시작하는 컨테이너를 엽니다.
2. **작업 → 터미널 열기 → 생성 → bash**를 고릅니다.
3. `cat /var/lib/cokacremote/oauth-approval-key`를 입력하면 64글자 키가 나옵니다.

터미널을 쓸 수 없으면 승인 키를 직접 만듭니다. 비밀번호 생성기로 40자 이상의 무작위 문자열을 만듭니다. 이 문자열을 `.env`의 `MCP_OAUTH_APPROVAL_KEY=` 뒤에 넣고 프로젝트를 다시 빌드합니다. 이 문자열이 승인 키가 됩니다.

이제 [4. ChatGPT 연결](04_연결_ChatGPT.md)이나 [5. Claude 연결](05_연결_Claude.md)로 갑니다.

## 운영 팁

- 작업 파일은 File Station의 `codingmcp/shared`에서 바로 볼 수 있습니다. Hyper Backup으로 이 폴더를 백업 대상에 넣어 둡니다.
- 연결 기록과 승인 키는 Docker 볼륨에 있습니다. 프로젝트를 **정리**하거나 삭제하면 함께 지워질 수 있습니다.
- 키를 바꾸려면 컨테이너 터미널에서 `rm /var/lib/cokacremote/oauth-state.json /var/lib/cokacremote/oauth-approval-key`를 실행하고 프로젝트를 다시 시작합니다. 그러면 모든 연결이 끊기고 새 키가 만들어집니다.
