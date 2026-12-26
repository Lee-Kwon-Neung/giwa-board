# 기와보드 (Giwa Board)

**v2.1** 검은 신호에 물든 2000~2010년대 한국 동네 번개동을 스케이트보드로 누비며, 파트너 도깨비와 함께 색을 되찾는 3D 게임. 3분 동안 점수를 겨루는 한 판도 있다. 길, 벽, 옥상, 난간, 전깃줄, 하늘의 네온 노선까지 모두 탄다.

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

## 캐릭터 연출 v2.1

솔이와 찌릿은 3D 몸에 머리 뼈를 따라가는 셀 그림을 결합한다. [솔이 표정](game/art/sol_acting.png)과 [찌릿 표정](game/art/jjirrit_acting.png)은 각 9열 × 6행이다. 정면부터 뒤까지 좌우 반전으로 16방향을 표현한다. 위아래 극단적인 각도는 기존 입체 머리로 돌아간다. 2~4단계는 계속 3D를 쓴다.

- 일반 실행과 내보내기에는 추가 도구가 필요 없다. 그림을 변경할 때만 Node.js와 @napi-rs/canvas 0.1.100을 준비해 저장소 루트에서 `node tools/acting.cjs` 실행 후 Godot에서 다시 임포트한다.
- game/cels.gd와 cels.gdshader가 표정, 고개, 시선, 색을 조절한다. 마스크는 shapes.gd의 UV2.y와 외곽선 색 B에 넣는다. 원본 머리와 그림이 동시에 보이면 두 셰이더의 use_cel 값을 확인한다.
- game/main.gd의 acting_period는 자세 표현만 초당 12·16·24장으로 바꾼다. 물리와 카메라는 매 프레임 갱신한다. game/fight.gd의 companion_goal은 한가한 지상 이동 중 찌릿의 행동을 정한다.

[솔이와 찌릿 설정화](design/sol-jjirrit.png) · [네 단계 초상화](game/art/roster.png)

게임에서 쓰는 캐릭터의 16방향 점검표다. 왼쪽 위부터 한 칸당 22.5도씩 돌아간다. 기준 자세로 표시하므로 물리 목도리, 보드와 전투 효과는 포함하지 않는다.

| 솔이 | 찌릿 | 번개깨비 | 천둥깨비 | 온누리깨비 |
|---|---|---|---|---|
| [16방향](design/model0.png) | [16방향](design/model1.png) | [16방향](design/model2.png) | [16방향](design/model3.png) | [16방향](design/model4.png) |

- 공통 16방향 보정값은 game/shapes.gd의 ANGLES, 캐릭터별 비율과 강도는 turntable과 direct에서 조절한다. 세 개의 상대 변형 키를 보간한다. 좌우 방향 전환 시 15번에서 0번으로 넘어가는 구간도 점검한다.
- 솔이와 네 단계 모두 같은 화면에 16번씩 그리는 검사는 별도 임시 프로젝트에서만 한다. game을 복사하고 tests/turntable.gd를 복사본의 look.gd로 넣은 뒤 main.tscn의 main.gd 참조만 look.gd로 수정한다. 1대1 정사각형 뷰포트에서 오른쪽 방향키로 다음 모델로 넘어간다. 실제 플레이 빌드에는 이 장면을 넣지 않는다.
- 게임 중 멈춰서 보드에서 내려서면 솔이가 카메라 쪽을 돌아본다. 카메라를 직접 움직이거나 달리면 자동 연출이 풀린다. 파트너를 터치하면 가까운 구도로 전환한다.

## 솔이와 파트너 작업

게임 실행에는 저장소의 `game/art/thunder.bin`과 `oath.png`를 그대로 사용한다. 개발 PC에서 PowerShell로 `./tools/studio.ps1`을 실행하면 DuoStudio의 Blender 4.5에 전용 내보내기 도구를 설치하고 모델을 다시 만든다. 빌드 후 `./tools/studio.ps1 -Open`으로 편집용 Thunder.blend를 연다. 재생성 전 편집본을 별도 보관한다. 다른 PC에서는 저장소 루트에서 `blender --background --factory-startup --python-exit-code 1 -P tools/thunder.py -- Thunder.blend`로 생성할 수 있다.

- `tools/thunder.py`는 솔이의 고글·머리·의상과 네 단계 파트너의 전신을 만든다. 몸의 기준 좌표와 기존 솔이 기본 메시와 주민·적 부품은 shapes.bin에서 온다.
- 수동 편집 후 오브젝트 이름과 giwa 속성, 뼈 번호 그룹, paint와 outline 속성, 표정 키 순서를 유지한다. 다섯 메시를 모두 선택한 뒤 File → Export → Giwa Ink로 thunder.bin을 내보낸다. 배치용 오브젝트 변환은 내보내지 않는다. 다시 생성하면 수동 편집이 게임에서 사라지므로 생성 코드에도 반영한다.
- Godot에서 다시 가져온 뒤 tests/ride.gd, tests/play.gd, tests/thunder.gd 세 스크립트를 headless로 실행한다. 마지막 검사는 실제 진화 연출을 건너뛰지 않는다.
- 모바일에서는 솔이가 멈춰 보드에서 내린 뒤 파트너를 누르면 교감한다. 번개깨비 단계에서 지상 질주를 하면 잠시 등에 올라탄다. 이동 판정과 기록 규칙은 그대로다.

## 출처

- 사람 동작: Quaternius Universal Animation Library 1, 2 Standard (CC0). 관절 자리만 뽑아 썼다.
- 글꼴: Black Han Sans, East Sea Dokdo (SIL Open Font License, game/fonts에 원문)
- 음악 악기: MuseScore General SoundFont (MIT). 가락과 효과음은 이 게임을 위해 새로 만들었다.
- 엔진: Godot Engine (MIT)
