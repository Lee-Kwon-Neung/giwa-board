# AI 공통 작업 규칙 (Codex, Claude, Muse)

여러 AI가 번갈아 개발한다. 동시에 작업하지 않는다. 소유자는 배치 파일을 누르지 않으며, 적용과 업로드는 작업한 AI가 끝까지 한다.

## 순서

1. DEV_STATUS.md 맨 위 "지금 상태"와 CHANGELOG.md 마지막 항목을 읽는다.
2. PC의 GiwaBoard 폴더와 GitHub main이 같은지 본다. 양쪽에 서로 다른 수정이 있으면 덮어쓰지 말고 소유자에게 묻는다.
3. 필요한 파일만 고친다.
4. 시험하고 내보내 Tomcat webapps/giwa에 넣는다. 명령은 README.md에 있다.
5. DEV_STATUS.md, CHANGELOG.md를 고친다. 버전을 올리면 PATCH_NOTES.md와 main.gd의 VERSION도 고친다.
6. main에 올린다. 강제 푸시는 하지 않는다.

## 지킬 것

- Godot 4.5.1 GDScript, Compatibility 렌더러, 단일 스레드 웹. PC와 휴대폰 웹에서 모두 끊김 없이 돌아야 한다.
- 그림체는 굵은 먹선과 두 단계 음영의 닌자 만화풍이다. 기존 만화와 게임의 인물, 문양, 이름, 음악은 넣지 않는다. 인물과 상호는 모두 지어낸 것이다.
- 공개 저장소다. 비밀번호, API 키, DB 정보, 개인 사진, 실제 거주 정보, 빌드 결과를 올리지 않는다.
- duo, tiny-adventure, MariaDB, 저장 데이터는 건드리지 않는다. 듀오 오락실의 기와보드 연결만 예외다.
- 실행하지 않은 확인은 테스트 미완료로 적는다.
