# 기와보드 (Giwa Board)

**v2.3** 검은 신호에 물든 2000~2010년대 한국 동네 번개동을 스케이트보드로 누비며, 파트너 도깨비와 함께 색을 되찾는 3D 게임. 3분 동안 점수를 겨루는 한 판도 있다. 길, 벽, 옥상, 난간, 전깃줄, 하늘의 네온 노선까지 모두 탄다.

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

벽은 빠르게 부딪히면 저절로 타고 오른다. 난간, 담장, 옥상 난간, 전깃줄은 위로 뛰어내리면 저절로 붙는다. 환풍구를 밟으면 바람이 높이 띄운다. 파트너는 가까운 몬스터를 저절로 공격하고, 이어 때리면 띄우고 쫓아가 내려찍는다. 몬스터 바로 옆에서 뛰면 보드로 올려치고, 공중 묘기로 스치면 판으로 때리고, 뜬 몬스터를 밟으면 내리꽂는다. 질주로 들이받거나 위에서 밟아도 된다. 노란 게이지가 차면 달리는 중에 진화한다.

## 만들고 넣기

필요한 것: Godot 4.8과 웹 내보내기 템플릿, Node.js

```
godot --headless --path game --import
godot --headless --path game --script tests/ride.gd      (절대 경로로, tests의 play.gd, thunder.gd, blow.gd도)
godot --headless --path game --export-release Web 절대경로/build/index.html
node tools/lan.cjs
```

build 폴더의 파일과 server/record.jsp를 Tomcat webapps/giwa에 넣는다. 엔진을 바꾸면 index.wasm.0과 .1, index.js, index.audio.position.worklet.js도 함께 바꿔야 한다. 주소는 /giwa/ 이고 듀오 오락실에서도 열린다.

간판은 `python tools/atlas.py`, 효과 그림은 `python tools/fxart.py`, 사람 동작은 `python tools/moves.py`, 음악과 효과음은 `python tools/sound.py`, 타격음은 `python tools/impact.py`로 다시 만든다. 나머지 모양은 모두 게임 안에서 코드로 짓는다.

## 솔이, 파트너, 몬스터, 동네 사람

움직이는 몸은 모두 `python tools/cast/bake.py`가 만든다. 뒤에 이름(sol, pal1~4, p0~p10, box, light, phone, kick, vend, boss)을 적으면 그것만 다시 굽는다. 필요한 것은 bake.py 맨 위에 적혀 있다. 결과는 `game/art/cast.bin`(모양, 뼈 무게, 표정)과 `cast_*.png`(색칠)이다. 빌드에는 이 도구가 필요 없다.

| 파일 | 하는 일 |
|---|---|
| tools/cast/sol.py | 솔이. 사람 바탕(base.npz, CC0) 위에 눈, 머리, 옷, 헤드폰, 신발을 짓고 칠한다 |
| tools/cast/pal1.py ~ pal4.py | 네 단계의 몸. 맨 위 s.rig가 뼈 자리다 |
| tools/cast/people.py | 동네 사람 열한 명. 솔이와 같은 바탕에 옷, 머리, 소품을 입힌다. 맨 아래 WHO가 목록 |
| tools/cast/monsters.py | 몬스터 여섯. extra 1은 색이 돌아오는 원래 물건, 0은 풀려나면 사라지는 먹물 |
| tools/cast/tiger.py, warrior.py | 2~4단계가 함께 쓰는 얼굴, 두 발로 선 몸과 갑옷 |
| tools/cast/make.py, beastkit.py | 모양과 그림을 만드는 연장 |
| game/cast.gd | 구운 몸을 읽는다. game/doll.gd(솔이, 동네 사람)와 game/beast.gd(파트너, 몬스터)가 쓴다 |
| game/storm.gdshader, storm_ink.gdshader | 두 단계 셀 그림자와 펜선 |

- 무늬는 3차원 자리로 칠한다. 그림 파일을 직접 고치면 다시 구울 때 사라지므로 각 파일의 paint 함수를 고친다.
- 그림자는 면의 방향(NORMAL)을 둥글게 고른 값으로 계산하고, 선은 원래 방향(TANGENT)으로 부풀린다.
- 솔이 표정은 doll.gd의 EYES와 LIPS, 손은 FistL과 FistR. 파트너 표정은 눈매와 입을 통째로 갈아 끼운다(beast.gd의 emote).
- 2~4단계의 팔꿈치와 무릎은 beast.gd의 JOINT와 bend. 네 발 걸음은 fight.gd의 stride_pose.
- main.gd의 acting_period는 자세만 초당 12, 16, 24장으로 바꾼다. 물리와 카메라는 매 프레임 갱신한다.
- 멀리서 쓸 성긴 면 두 벌(lod)을 함께 굽는다. 화면에서 작아지면 엔진이 저절로 바꿔 쓴다.
- 옷자락은 COLOR.a가 1에 가까울수록 바람(gust)에 많이 나부낀다. sol.py의 extra에서 정한다.
- 고친 뒤 tests/ride.gd, play.gd, thunder.gd, blow.gd를 실행한다.

## 타격과 합체 필살기

- game/fight.gd의 throw_blow, blowing, land_blow가 웅크림, 뻗기, 닿아서 멈춤의 세 박자다. TIMES는 다섯 동작의 세기, HIT_AT은 닿는 순간.
- game/impact.gd: 갈라진 땅, 휘두른 자국, 바퀴 자국, 흔들리는 간판과 잎(quake), 마지막 한 방에 다가가는 카메라(close, view).
- game/duo.gd: 단계마다 네 컷짜리 필살기. POSE가 솔이의 자세, act1~act4가 장면이다. 이 동안 동네와 보드 물리는 쉰다.
- game/sound.gd의 smash가 닿는 소리, 무게, 울림을 겹친다.

[처음 설정화](design/sol-jjirrit.png) · [네 단계 초상화](game/art/roster.png). 설정화의 고글은 헤드폰으로 바꿨다. 다른 작품의 인물이 떠오르지 않게 하려는 것이니 고글로 되돌리지 않는다.

## 출처

- 솔이의 사람 바탕: VRoid Studio 베타 견본 HairSample_Male (pixiv, 파일에 CC0로 적혀 있음, github.com/madjin/vrm-samples에서 받음). 얼굴과 몸의 바탕 모양만 쓰고 비례, 눈, 머리, 옷, 색은 새로 만들었다.
- 사람 동작: Quaternius Universal Animation Library 1, 2 Standard (CC0). 관절 자리만 뽑아 썼다.
- 글꼴: Black Han Sans, East Sea Dokdo (SIL Open Font License, game/fonts에 원문)
- 음악 악기: MuseScore General SoundFont (MIT). 가락과 효과음은 이 게임을 위해 새로 만들었다.
- 엔진: Godot Engine (MIT)
