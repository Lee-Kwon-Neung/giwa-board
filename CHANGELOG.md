# 바뀐 기록

## 0.1 · 첫 시험판 (2026-12-25)

- 이유: 소유자가 스케이트보드로 모든 지형을 타는 한국형 판타지 게임을 요청했다. 골목 하나짜리로 손맛부터 확인하기로 했다.
- Godot 4.5.1 카툰 3D. 모양은 모두 코드로 지어 그림 파일은 얼굴 한 장뿐이다.
- game/ 전체, tests/ride.gd, tools/face.py, tools/sound.py, tools/lan.cjs(타이니 어드벤쳐의 내보내기 후처리와 같음) 추가.

## 0.2 · 번개동의 밤 (2026-12-25)

- 이유: 소유자가 한옥 대신 현대적인 한국 동네, 맑은 색의 몬스터 만화 느낌, 확실한 속도감과 타격감, 사람들, 파트너 전투와 진화를 요청했다.
- town.gd를 새로 지었다. 간판과 얼굴은 tools/atlas.py가 만드는 art/atlas.png 한 장이고 자리표는 signs.gd다.
- doll.gd(사람 몸), crowd.gd(동네 사람), beast.gd(파트너와 몬스터 모습), fight.gd(전투, 진화, 번개와 고리) 추가. kit.gd에 간판과 뼈대 기능 추가.
- 사람 동작은 Quaternius Universal Animation Library(CC0)에서 관절 자리만 뽑은 art/moves.bin이다. 만드는 법은 tools/moves.py.
- rider.gd: TOP 18, FAST 30, 발로 미는 가속, 튕겨 나기와 밟기. main.gd: 멈칫(stop), 느린 장면(slowmo), 카메라 당김(kick).
- tools/sound.py: 새 곡과 효과음 8개 추가.

## 0.3 · 살아난 캐릭터와 비 온 뒤의 밤 (2026-12-25)

- 이유: 소유자가 기능 추가 없이 주인공, 파트너, 화면, 몬스터의 그래픽을 모두 올려 달라고 했다. 주인공 비율은 4~5등신(C안)을 골랐다.
- 토막을 잇던 몸을 버리고, 거리 함수로 녹여 붙인 매끈한 덩어리를 미리 구워 쓴다. tools/shapes.py(사람)와 tools/creatures.py(파트너, 몬스터)가 game/art/shapes.bin을 만들고 game/shapes.gd가 읽는다.
- tools/faces.py(표정과 눈동자), tools/fxart.py(효과 그림) 추가. fx.gdshader, wet.gdshader 추가.
- fight.gd: 몬스터 종류를 물건 다섯 가지로 바꿨다. 움직이는 방식과 세기는 전과 같다. freed()가 원래 물건으로 돌아오는 장면, pose_pal()이 파트너 자세다.
- cel.gdshader: 18 살아 있는 얼굴, 24와 25 물드는 물건, 둘레 네온(rim), 젖은 바닥.

## 0.4 · TV 애니처럼 (2026-12-25)

- 이유: 소유자가 90년대 TV 애니메이션 같은 그림과 움직임, 강한 음악과 효과음을 요청했다. 표현 방식(가는 선, 셀 채색, 물감 배경, 끊어 그린 박자)만 가져오고 인물, 이름, 음악은 우리 것을 지킨다.
- cel.gdshader: 배경 물감 얼룩, 동네 불빛 lamp. sky.gdshader: 낮, 노을, 밤을 섞는 하늘. main.gd의 hours()가 5분에 한 바퀴 돌린다.
- hero.gd: rig 축으로 온몸이 도는 묘기. 자세는 초당 15번, 파트너와 몬스터는 14번, 사람은 12번만 바꾼다.
- hud.gd cutin(), art/cut.png. fight.gd draw()의 진화 배경.
- tools/sound.py: 합성 목소리, 새 곡 셋(bgm, boss, evo). sound.gd: voice(), jingle(), 곡 바꾸기, 동네 소리.

## 0.5 · 소리 되찾기와 더 큰 움직임 (2026-12-25)

- 원인: http://192.168.x.x는 보안 연결이 아니라서 브라우저에 audioWorklet이 없다. Godot의 소리 재생이 위치 재는 부품을 만들다 멈춰 모든 소리가 나지 않았다. tools/lan.cjs가 그 부품 없이도 재생하게 고친다. 타이니 어드벤쳐의 lan.cjs에는 이 고침이 없다.
- 소유자가 그림과 움직임을 더 요청했다. cel.gdshader에 10 머리카락, 세 단계 색, 구름 그림자. film.gdshader(화면 마무리). town.gd garden(). hero.gd ghost(), pop, thump. fight.gd pal_flip, jolt.
- 웹에 넣을 때 index.pck, index.html과 함께 index.js도 꼭 넣는다.

## 0.6 · 만지고, 던지고, 부딪히는 번개동 (2026-12-25)

- 이유: 소유자가 추천한 열네 가지를 모두 골랐고, 무대를 2000~2010년대 한국 감성으로 바꿔 달라고 했다. 그 시절 TV 애니메이션의 분위기만 살리고 인물, 이름, 상호, 음악은 우리 것이다.
- game/props.gd 추가: 만지는 물건. town.gd의 toy()로 놓는다. town.bounce는 방방.
- game/weather.gdshader 추가: 비, 벚꽃, 눈. main.gd season()이 clock 300초 안의 시간표와 장소 색(film.gdshader place)을 정한다.
- fight.gd: duty()가 파트너 단추의 할 일을 고른다. toss(), lay_road(), finisher()와 finale(), strike()의 tier, crash()와 pin. main.gd flash_look()이 흑백 번쩍임이다(쉬는 시간 mono_t).
- rider.gd: next_flip, flow, mount(), SKY(네온 노선과 번개 길). hero.gd: wob, plant, dodge, prev로 자세 잇기, view_at으로 얼굴 각도 보정.
- crowd.gd: friends를 user://friends.json에 저장한다(브라우저 안에만 남는다).
- tools/shapes.py 주인공 머리와 옷, tools/atlas.py 간판, tools/faces.py, tools/sound.py 효과음 14개.

## 0.7 · 번개동을 되찾아라 (2026-12-26)

- 이유: 소유자가 게임성을 크게 올리고 싶어 했고, 추천한 열 가지를 모두 골랐다.
- game/story.gd 추가: 구역(ZONES), 의뢰(ASK), 딱지(CARDS, PAIRS), 보드(BOARDS), 레벨과 진화 갈래(kin), 저장(user://save.json). 숫자를 바꾸려면 맨 위 표를 고친다.
- game/ghost.gd 추가: 한 판의 길을 0.25초마다 11바이트로 적고, 다른 사람의 기록을 달리게 한다. game/menu.gd: 가방과 결과 화면. game/art.gd: 딱지 그림.
- server/record.jsp 추가: Tomcat webapps/giwa에 함께 넣는다. 한 판 최고 기록을 사람마다 하나, 모두 여덟 개까지 Tomcat 작업 폴더의 글 파일에 둔다. 데이터베이스는 쓰지 않는다. 이름은 정해진 동물 여덟 가지뿐이라 개인정보가 없다. 닿지 않으면 게임은 이 기기 기록만 쓴다.
- fight.gd: force()가 약점과 대장의 틈을 셈한다. captain_up(), lead(), stun_()이 구역 대장이고 parry(), threat()이 딱 피하기다. 먹통대왕은 story.final이거나 한 판에서 열넷을 잡았을 때만 나온다.
- cel.gdshader: zone(물든 구역), hue(진화 갈래의 색). rider.gd의 TOP, JUMP, COST, fall은 보드에 따라 바뀐다.
- tests/play.gd 추가.

## 0.8 · 온 동네의 불빛 (2026-12-26)

- 이유: 소유자가 그림, 움직임, 연출 열 가지와 네 번째 진화, 첫 진화 때의 감동적인 이야기를 요청했다. 2000년 앞뒤 TV 애니메이션의 그리는 방식과 연출만 따르고 인물, 이야기, 문양, 음악은 모두 새로 지었다.
- game/cinema.gd 추가: 장면 하나가 [길이, 함수, 자막] 한 줄이다. 도는 동안 main.step()이 놀이를 멈춘다. 이야기는 story2~4(), 진화는 e_로 시작하는 함수, 오프닝은 o_, 다음 이야기는 n_, 대장 소개는 i_chief. 본 것은 story.seen에 저장한다. 자동 시험에서는 instant가 참이라 건너뛴다.
- tools/faces.py: 주인공 얼굴을 각도 다섯, 눈매 열한 가지, 입 열 가지로 나눠 game/art/hero.png에 굽는다. 칸 자리 표(EO, MO)는 cel.gdshader와 같아야 한다. 어느 각도를 쓸지는 doll.gd face()가 고른다. 파트너 그림은 faces.png로 줄였고 20~23번 칸이 슬픈 얼굴이다.
- tools/shapes.py: 뼈를 둘러싼 통의 방향으로 그림자를 정리하고, 움푹한 자리를 uv에 적어 주름 선을 긋는다. 인물 그늘은 main.gd가 해 쪽으로 쏜 선 하나로 정한다(shaded).
- tools/creatures.py: pal4. 날쌘 갈래는 날개(7, 8), 힘센 갈래는 주먹(13, 14)만 보인다.
- fight.gd: evolve()가 cinema로 넘기고 landed_evo()로 돌아온다. ding, nap, sky_path. rider.gd: sky.
- game/backdrop.gdshader(연출 배경), game/brush.gdshader(붓 자국) 추가. film.gdshader에 memory(옛 기억).
- tools/sound.py: heart, open, evolve8과 효과음. 이름을 붙여 부르면 그것만 굽는다.

## 0.9 · 번개 호랑이와 빨간 목도리 (2026-12-26)

- 이유: 소유자가 주인공과 파트너에 매력이 없다고 했고, 열혈 소년만화 주인공들을 참고해 크게 바꿔 달라고 했다. 공통점(한눈에 알아보는 머리 모양, 상징 소품, 강한 색 두세 가지, 자신 있는 표정)만 따르고 모습은 모두 새로 지었다.
- tools/shapes.py: hair_hero와 streak을 새로 만들고, 솔이의 옷 hjacket부터 hsole까지 추가. BIGHEAD 표가 pal2~4의 머리 뼈에 붙은 점만 목을 중심으로 키운다(뼈 자리도 creatures.py go()에서 함께 옮긴다).
- tools/creatures.py: pal1~4를 다시 그렸다. zhorn(번개 뿔), bars(줄무늬). 뼈 번호는 그대로라 fight.gd pose_pal()과 cinema.gd는 고치지 않았다.
- tools/faces.py: 솔이 눈매, 눈썹, 반창고, 송곳니. 파트너 얼굴 pal(). cut.png는 여덟 줄이고 뒤의 셋이 힘센 갈래다(hud.gd cutin()).
- game/doll.gd: wear "hero" 한 벌. game/hero.gd: LOOK, 허리 끈 대신 목도리 두 가닥.
- cel.gdshader: hue는 이제 각도가 아니라 켜고 끄는 값이다. 푸른색만 주황으로 바꿔 목도리와 금색은 그대로 둔다.
- tests/play.gd: 묘기 의뢰 시험이 앞 의뢰의 묘기 수에 따라 가끔 실패하던 것을 고쳤다. 게임의 문제는 아니었다.

## 1.0 · 리마스터 (2026-12-26)

- 이유: 소유자가 캐릭터와 파트너의 매력, 보드 모션, 상호작용, 그래픽을 리마스터 수준으로 올리자고 했고, 제안한 서른 가지를 모두 골랐다.
- 네모 글자: BlackHanSans에 말줄임표(U+2026)가 없었다. 대사를 점 세 개로 바꾸고, 없는 글자는 EastSeaDokdo에서 빌린다(hud.gd _ready). tests/play.gd가 모든 .gd의 글자를 검사한다.
- game/rider.gd: TRICKS 표와 choose()(누르는 방향과 높이로 묘기 고르기), GRINDS와 grind_kind, manual, stall, bail과 wipe(), 세 번 차고 한숨 미끄러지는 glide.
- game/hero.gd: pose()를 새로 썼다. 보드(board), 판(plank), 발(place, offs)이 따로 움직인다. ollie는 뛴 뒤 흐른 시간, off는 보드에서 내려선 정도, absorb는 턱을 넘을 때 무릎이 받는 높이다. 넘어지는 자세는 tumble().
- game/doll.gd: big으로 뼈마다 크기를 정하고, 팔다리는 관절 거리에 맞춰 늘어난다. 주인공 다리는 LEG배.
- tools/faces.py: BIG이 참인 동안 눈매를 크게 그린다.
- game/fight.gd: play_with()와 playing()(같이 놀기), copy()(묘기 따라 하기), backstage()(필살기 배경). story.gd: bond(친한 정도, 저장됨), CHAT(주고받는 말).
- game/base.gd 추가: 비밀기지. game/leaf.gdshader 추가: 잎 그림자. cel.gdshader: worn(낡은 자국), back_to와 back_c(등 뒤 빛).
- tools/sound.py board(): snap, tadak, catch, drag.


## v1.1 · 같은 번개를 두른 둘 (2026-12-26)

- tools/thunder.py, giwa_ink.py, studio.ps1과 game/art/thunder.bin을 추가했다. 기존 뼈 좌표를 유지하며 솔이의 머리와 의상 장식, 파트너 1·2단계 몸 전체와 3·4단계 장비를 Blender에서 제작한다.
- game/shapes.gd, beast.gd, doll.gd, cel.gdshader에서 표정 키, 시선, 색 번짐과 밝은 부분의 노출을 다듬었다. hero.gd, fight.gd, main.gd에 발 접지, 교감, 지상 질주 탑승과 카메라 보정을 더했다. 놀이 시작과 감속 처리, 첫 화면의 이펙트와 세로 구도도 수정했다.
- game/art/oath.png는 이 게임의 솔이와 찌릿을 그린 전용 생성 원화다. cinema.gd와 hud.gd에서 진화와 필살기에 연결했다. tests/thunder.gd에 얼굴·교감·진화·탑승 및 필살기 복귀 검사를 추가했다. README, PATCH_NOTES, DEV_STATUS를 갱신했다.

## 2.0 · 번개동의 두 얼굴 (2026-12-26)

- 주행과 진화에서 실루엣과 표정이 흐려지는 문제를 줄이기 위해 tools/thunder.py와 game/art/thunder.bin, shapes.gd, beast.gd, doll.gd를 갱신했다. design에 설정화와 16방향 모델 시트를 추가했다.
- cel, ink, ink_pass에 재질별 빛과 시점 보정을 적용했다. motion, hero, fight, main에서 자세와 카메라, 잔상을 조정하고 하차 시 빈 메시 생성을 막았다.
- signal, cinema, hud, town과 roster 원화, 빛 입자로 적의 피해와 진화 단계, 거리의 분위기를 구분했다. tests/thunder.gd를 확장하고 turntable.gd와 제작 문서를 추가했다.

## 2.1 · 나란히 달리는 여름 (2026-12-26)

- 평상시 얼굴이 설정화와 달라 보이는 문제를 줄이기 위해 tools/acting.cjs에서 솔이와 찌릿의 얼굴을 그렸다. game/cels.gd와 셰이더, shapes, doll, beast에서 방향과 표정을 뼈에 연결했다. Blender의 tools/thunder.py와 game/art/thunder.bin에서 발, 꼬리와 의상을 정리했다.
- game/hero.gd, fight.gd, main.gd에서 휴식과 질주 자세의 박자를 분리하고 고글 손질, 앞질러 기다리기와 보드 동승 동작을 추가했다. 골목과 교감 카메라, 배경의 선·명암과 시간별 색, 접지 그림자, hud.gd 상태창과 터치 버튼을 다듬었다.
- tests/thunder.gd와 design/model*.png, README, PATCH_NOTES, DEV_STATUS에 재현과 검토 자료를 남겼다.

## 2.2 · 진짜로 달리는 두 사람 (2026-12-26)

- 얼굴 그림과 몸이 따로 놀고 인형처럼 보인다는 의견에 따라 솔이와 파트너 네 단계를 이음새 없는 몸으로 새로 만들었다(tools/cast, game/cast.gd, game/art/cast.bin, cast_*.png). 표정은 얼굴이 실제로 움직인다.
- 둥글게 고른 방향으로 그림자를 두 단계로 단순하게 만들고, 펜선을 따로 부풀린다(game/storm.gdshader, storm_ink.gdshader).
- hero.gd의 보드 자세와 손, 목도리, fight.gd의 네 발 걸음과 팔꿈치, 무릎, 말타기 자세를 고쳤다. 솔이의 고글을 헤드폰으로 바꿨다.
- 쓰지 않게 된 머리 그림, thunder.bin과 그 도구를 뺐다. cel.gdshader의 인물 얼굴 갈래도 지웠다. tests/thunder.gd는 새 얼굴과 관절에 맞게 고쳤다.

## 2.3 · 한 방의 무게 (2026-12-26)

- 엔진을 Godot 4.5.1에서 4.8로 올렸다. 웹과 휴대폰을 함께 지원하면서 지금 코드를 그대로 쓸 수 있는 가장 새 정식판이다. 언리얼 5는 공식 웹 내보내기가 없고, 유니티는 처음부터 다시 만들어야 한다. wasm이 38.0 MB에서 32.0 MB로 줄었다. tools/lan.cjs의 오디오 고침은 엔진이 스스로 처리해 뺐다. main.gd의 void 함수 반환 두 곳을 고쳤다.
- fight.gd: 파트너 공격을 세 박자와 다섯 동작 연속기로 바꾸고 몬스터에 뜬 높이(alt), 내리꽂힘(slam_), 찌그러짐(dent)을 넣었다. 보드 공격 upper, swat. 3, 4단계의 걸음 march.
- 새 파일 impact.gd(땅 갈라짐, 궤적, 바퀴 자국, 흔들림, 막타 카메라), duo.gd(합체 필살기 네 장면), tools/impact.py(타격음 여덟 개), tests/blow.gd.
- 동네 사람(tools/cast/people.py)과 몬스터(monsters.py)를 솔이와 같은 방식으로 다시 구웠다. 예전 몸을 쓰는 곳이 없어져 shapes.gd, shapes.bin, signal.gd, tools/shapes.py, tools/creatures.py를 뺐다. 필요하면 5d3facb에 있다.
- 구울 때 숫자 끝자리를 정리해 파일을 줄이고, 멀리서 쓸 성긴 면을 넣었다(tools/cast/pack.py).
- town.gd의 car와 트럭을 단면을 이은 차체로, props.gd의 물건을 모서리가 둥근 상자(kit.gd rbox)로 바꿨다.
- hero.gd 목도리와 자세를 직접 받는 staged, storm.gdshader의 옷자락 나부낌과 먹물 번짐.
