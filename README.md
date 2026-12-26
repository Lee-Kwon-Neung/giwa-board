# 기와보드 (Giwa Board)

**v1.1** 검은 신호에 물든 2000~2010년대 한국 동네 번개동을 스케이트보드로 누비며, 파트너 도깨비와 함께 색을 되찾는 3D 게임. 3분 동안 점수를 겨루는 한 판도 있다. 길, 벽, 옥상, 난간, 전깃줄, 하늘의 네온 노선까지 모두 탄다.

## 조작

| | PC | 휴대폰 |
|---|---|---|
| 달리기 | 방향키, WASD | 왼쪽 화면 끌기 |
| 뛰기, 공중 도약 | 스페이스 (공중에서 한 번 더) | 빨간 단추 |
| 묘기(공중), 질주(땅) | Shift, J, E | 파란 단추 |
| 파트너 공격, 진화, 던지기, 번개 길, 필살기 | K, F, Q | 보라(노랑) 단추 |
| 딱 피하기, 딱 착지 | 부딪히거나 내리기 직전에 Shift | 직전에 파란 단추 |
| 가방(딱지, 보드, 파트너, 동네) | Tab, B | 가방 단추 |
| 장면 넘기기 | 아무 단추 | 화면 누르기 |
| 둘러보기 | 마우스 끌기 | 오른쪽 화면 끌기 |
| 처음 자리로, 소리 | R, M | 오른쪽 위 단추 |

벽은 빠르게 부딪히면 저절로 타고 오른다. 난간, 담장, 옥상 난간, 전깃줄은 위로 뛰어내리면 저절로 붙는다. 환풍구를 밟으면 바람이 높이 띄운다. 파트너는 가까운 몬스터를 저절로 공격한다. 질주로 들이받거나 위에서 밟아도 된다. 노란 게이지가 차면 달리는 중에 진화한다.

## 만들고 넣기

필요한 것: Godot 4.5.1과 웹 내보내기 템플릿, Node.js

```
godot --headless --path game --import
godot --headless --path game --script tests/ride.gd      (절대 경로로, tests/play.gd도)
godot --headless --path game --export-release Web 절대경로/build/index.html
node tools/lan.cjs
```

build 폴더의 파일과 server/record.jsp를 Tomcat webapps/giwa에 넣는다. 주소는 /giwa/ 이고 듀오 오락실에서도 열린다.

간판은 `python tools/atlas.py`, 몸은 `python tools/shapes.py`, 표정은 `python tools/faces.py`, 효과 그림은 `python tools/fxart.py`, 사람 동작은 `python tools/moves.py`, 음악과 효과음은 `python tools/sound.py`로 다시 만든다. 나머지 모양은 모두 게임 안에서 코드로 짓는다.

## 솔이와 파트너 작업

게임 실행에는 저장소의 `game/art/thunder.bin`과 `oath.png`를 그대로 사용한다. 개발 PC에서 PowerShell로 `./tools/studio.ps1`을 실행하면 DuoStudio의 Blender 4.5에 전용 내보내기 도구를 설치하고 모델을 다시 만든다. 빌드 후 `./tools/studio.ps1 -Open`으로 편집용 Thunder.blend를 연다. 재생성 전 편집본을 별도 보관한다. 다른 PC에서는 저장소 루트에서 `blender --background --factory-startup --python-exit-code 1 -P tools/thunder.py -- Thunder.blend`로 생성할 수 있다.

- `tools/thunder.py`는 솔이의 머리와 장식, 찌릿과 번개깨비 전체, 두 상위 단계의 추가 장비를 만든다. 몸의 기준 좌표와 기존 부품은 shapes.bin에서 온다.
- 수동 편집 후 오브젝트 이름과 giwa 속성, 뼈 번호 그룹, paint와 outline 속성, 표정 키 순서를 유지한다. 다섯 메시를 모두 선택한 뒤 File → Export → Giwa Ink로 thunder.bin을 내보낸다. 배치용 오브젝트 변환은 내보내지 않는다. 다시 생성하면 수동 편집이 게임에서 사라지므로 생성 코드에도 반영한다.
- Godot에서 다시 가져온 뒤 tests/ride.gd, tests/play.gd, tests/thunder.gd 세 스크립트를 headless로 실행한다. 마지막 검사는 실제 진화 연출을 건너뛰지 않는다.
- 모바일에서는 솔이가 멈춰 보드에서 내린 뒤 파트너를 누르면 교감한다. 번개깨비 단계에서 지상 질주를 하면 잠시 등에 올라탄다. 이동 판정과 기록 규칙은 그대로다.

## 출처

- 사람 동작: Quaternius Universal Animation Library 1, 2 Standard (CC0). 관절 자리만 뽑아 썼다.
- 글꼴: Black Han Sans, East Sea Dokdo (SIL Open Font License, game/fonts에 원문)
- 음악 악기: MuseScore General SoundFont (MIT). 가락과 효과음은 이 게임을 위해 새로 만들었다.
- 엔진: Godot Engine (MIT)
