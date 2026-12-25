# 기와보드 (Giwa Board)

**v0.9** 검은 신호에 물든 2000~2010년대 한국 동네 번개동을 스케이트보드로 누비며, 파트너 도깨비와 함께 색을 되찾는 3D 게임. 3분 동안 점수를 겨루는 한 판도 있다. 길, 벽, 옥상, 난간, 전깃줄, 하늘의 네온 노선까지 모두 탄다.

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

## 출처

- 사람 동작: Quaternius Universal Animation Library 1, 2 Standard (CC0). 관절 자리만 뽑아 썼다.
- 글꼴: Black Han Sans, East Sea Dokdo (SIL Open Font License, game/fonts에 원문)
- 음악 악기: MuseScore General SoundFont (MIT). 가락과 효과음은 이 게임을 위해 새로 만들었다.
- 엔진: Godot Engine (MIT)
