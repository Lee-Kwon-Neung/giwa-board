# 개발 현황

## 지금 상태 (2026-12-26, v2.3, Claude)

- 엔진은 Godot 4.8 정식판이다. 웹 템플릿도 4.8.stable을 쓴다. 4.5.1로 열거나 내보내지 않는다.
- 타격, 합체 필살기, 동네 사람과 몬스터, 자동차, 옷자락을 새로 했다. 구조는 README의 "타격과 합체 필살기", "솔이, 파트너, 몬스터, 동네 사람"에 있다.
- 저장소에서 뺀 파일: game/shapes.gd, signal.gd, art/shapes.bin, tools/shapes.py, creatures.py. 소유자 PC 폴더에는 남아 있을 수 있다. v2.1 때 뺀 파일(cels.gd, cels.gdshader, art의 sol_acting, jjirrit_acting, thunder.bin, hero.png, faces.png, tools의 acting.cjs, thunder.py, giwa_ink.py, studio.ps1, faces.py, tests/turntable.gd, design/model*.png)도 마찬가지다. PC 폴더에서 그대로 내보내면 이 파일들까지 웹에 섞이거나 오류가 날 수 있으니, GitHub main을 새로 받아 작업하는 것이 안전하다.
- PC 폴더에는 tools/cast/make.py가 없다(원격 쓰기 도구가 막는 이름). GitHub main에는 있다. 게임 실행에는 필요 없다.
- 테스트: Godot 4.8에서 ride, play, thunder, blow 통과. Chrome 390×844 터치와 960×600 키보드 흉내로 타이틀과 달리기 확인. 노을(비)과 밤(눈)에서 솔이, 파트너, 몬스터 색 확인. 그래픽 카드 없는 시험 환경의 휴대폰 화면 속도는 초당 8.0~8.5장(v2.2는 6.8~7.5장).
- 미완료: Tomcat에 파일은 넣었으나 PC 브라우저에서 주소가 열리지 않아 실제 화면 확인을 못 함(Tomcat이 꺼져 있었을 수 있음). 실제 휴대폰과 PC에서의 속도와 소리, 힘센 갈래(kin 2)의 필살기 장면, 타격음을 실제 스피커로 듣기.

## 이전 상태 (2026-12-26, v2.2)

- 솔이와 파트너 네 단계의 몸, 얼굴, 색칠을 모두 새로 만들었다. v2.1의 머리 그림과 thunder.bin은 49bd054에 있다.

## 이전 상태 (2026-12-26, v2.1)

- 출발점은 main 069810f. 다음 담당자는 git fetch origin 후 HEAD와 origin/main 및 미반영 변경을 확인한다. 캐릭터 제작 방법과 16방향 검토표는 README 참조.
- 솔이와 찌릿은 game/cels.gd 및 cels.gdshader에서 표정별 그림을 머리에 정렬한다. tools/acting.cjs 원본과 *_acting.png 두 파일은 함께 유지한다. 팔이나 목도리와 겹칠 때 anchor와 ray 방향 오프셋을 조정한다. 급한 위아래 시점, 잔상, 상위 진화체는 기존 입체 모델을 쓴다. tools/thunder.py에서 몸과 발을 수정한 뒤 Blender 4.5.9로 thunder.bin 재생성.
- game/main.gd의 acting_period, game/hero.gd의 goggles와 시선, game/fight.gd의 companion_goal, game/hud.gd의 device가 평상시 연출 진입점이다. 동작 박자만 조절하고 저장 형식, DB, 점수 규칙은 유지했다.
- 테스트 중 중속에서 앞서기 후 뒤돌아보기가 누락돼 가속 구간을 수정했다. Godot 4.5.1 thunder, ride, play 최종 통과. 두 그림의 16방향과 높은 시점 전환, 속도별 박자, 앞질러 보기와 보드 타기, 교감, 진화, 3분 주행과 테스트 저장 복원 확인. Chrome 1024×640 키보드 및 390×844 터치 에뮬레이션에서 콘솔 오류 0건. Tomcat c88fdab5cdff7360 서비스 파일 9개 일치, LAN HTTP 200.
- 미검증 및 다음 작업. 실제 Android/iPhone 연속 플레이, 급경사·밀착 시 표정과 목도리 경계, 모든 시간대의 색과 전체 리플레이 시각 검수. 별도 검사 프로젝트에는 tools/lan.cjs와 tools/icon.png를 같이 복사한다.

## 이전 상태 (2026-12-26, v2.0)

- 인수인계 기준 main v1.1 ae7545c에서 작업. 다음 담당자는 git fetch origin 후 HEAD와 origin/main 및 로컬 변경을 먼저 확인한다. 아래 v1.1의 상위 진화체 얼굴 관련 미완료 사항은 해결했다.
- design/ 설정화와 16방향 시트 참조. Blender tools/thunder.py → game/art/thunder.bin → shapes.gd와 beast.gd로 네 단계 입체 모델을 처리한다. 기존 솔이 몸 리그와 shapes.bin 유지. 16방향 시점 보정은 Godot에서 상대 키 세 개를 혼합한다. 재질 분기는 ink_pass.gdshaderinc 참조.
- motion.gd의 102개 동작 목표는 기존 관절 동작과 혼합하는 값이다. 개별 클립 102개가 아니다. signal.gd는 적 장식, cinema.gd와 hud.gd는 진화와 초상화 담당.
- Godot thunder, ride(3분), play 통과. tests/turntable.gd로 5종 × 16방향 캡처. Chrome PC 키보드와 390×844 터치 에뮬레이션에서 오류 0건. Tomcat acb03cc521760530 파일 9개 일치 및 LAN HTTP 200 확인. DB와 세이브 형식 변경 없음.
- 다음 검증은 실제 Android/iOS 장시간 성능과 사운드, 경사 탑승 시 손과 발의 접촉, 전체 동작 전환 육안 점검이다. 이 항목들은 미완료.

## 이전 상태 (2026-12-26, v1.1)

- 클로드 인수인계. 기준은 giwa-board main의 v1.0 642e00d다. PC에서 작업할 폴더 이름은 GiwaBoard 하나로 맞춘다. 작업 전에 git status -sb, git fetch origin, git rev-parse HEAD origin/main으로 비교한다. 변경이 없고 원격만 앞서면 git pull --ff-only를 쓴다. 다른 AI의 미반영 수정이 있으면 덮어쓰지 않는다.
- 모델 수정은 README의 Blender 절차를 따른다. game/art/thunder.bin은 필수이고 기존 shapes.bin도 계속 필요하다. 솔이 몸과 상위 진화체는 기존 리그를 재사용한다. game/shapes.gd가 정점과 표정 변위를 읽고, game/beast.gd가 1·2단계 Blink, Call, Focus, TrackX, TrackY를 적용한다. 솔이 얼굴 세 키는 game/shapes.gd의 cheeks에서 생성한다.
- game/fight.gd의 stride_pose는 네 발 지면 높이를 샘플링해 기존 뼈 위치와 길이를 보정한다. saddle은 2단계 지상 질주의 시각 연출이고 이동은 rider가 처리한다. game/cinema.gd의 oath와 e_pose, game/hud.gd의 oath_frame은 새 원화 및 진화 연출이다. 기존 공격 판정과 세이브, 서버, DB 스키마 변경 없음.
- Godot 4.5.1 headless에서 ride, play, thunder 모두 통과. 간식 교감 실패 1건 뒤 시작 조건과 시간 처리를 고치고 재검사했다. 테스트 뒤 타이틀 세로 카메라만 추가 조정했다. Blender 4.5.9 재생성 시 thunder.bin 해시 동일. Tomcat 빌드 ffe23d1d5f76963a의 서비스 파일 9개 일치. Chrome 960×580 키보드, 390×844 터치 에뮬레이션에서 타이틀과 이야기 진입 확인. 별도 연출 확인용 빌드에서 원화와 2~4단계 장면을 캡처했다.
- 미검증 및 다음 작업. 실제 Android/iPhone 장시간 프레임·소리·진동, 경사로에서의 네 발 접지와 탑승 자세를 직접 확인한다. 간식은 붕어빵을 건네는 연출이다. 상위 두 단계의 얼굴은 기존 그림 방식이며 1·2단계처럼 입체 표정으로 바꾸려면 추가 모델링이 필요하다. 전체 모션은 기존 관절 애니메이션과 실시간 보정을 함께 쓴다. Blender 편집 화면에서 수동 편집 후 내보내기는 미검증.

## 이전 상태 (2026-12-26, v1.0)

- 목표: 2000~2010년대 한국 동네의 모든 지형을 보드로 타면서, 파트너가 싸우고 달리는 중에 진화하는 게임. 소유자가 그 시절 TV 애니메이션 같은 그림과 움직임, 2000~2010년대 동네, 강한 속도감과 타격감을 골랐다. 파트너와 몬스터는 모두 직접 지은 모습과 이름이다.
- 된 것: 번개동(광장, 고가 전철, 반원 스케이트장, 언덕, 빌라와 상가, 무지개 계단, 윗마을 포장마차, 네온 노선), 파트너 4단계(번개 호랑이 도깨비: 찌릿, 번개깨비, 천둥깨비, 온누리깨비), 물든 동네 물건 5종과 먹통대왕(3단계 변화), 진화, 들이받기와 밟기, 동네 사람 33명, 표정과 시선, 젖은 바닥 반사, 손그림 효과, 낮과 밤, 컷인, 목소리와 새 음악 세 곡, 만지는 물건 7종, 방방, 날씨 3종, 합체 묘기 2종, 세 단계 타격과 필살기, 기억하는 이웃, 물든 구역 3곳과 대장 3종, 의뢰 7종, 파트너 레벨과 두 갈래 진화, 딱지 12장, 보드 4장, 딱 맞춰 누르기, 3분 한 판과 유령 기록, 각도별 얼굴, 첫 진화 이야기 셋, 진화 장면, 오프닝, 다음 이야기, 대장 소개, 보드 묘기 9종과 난간 자세 5종, 매뉴얼, 넘어지기 3종, 같이 놀기와 친한 정도, 주고받는 말, 옥상 비밀기지.

- 모습의 기준: 솔이는 남색 머리에 노란 번개 가닥, 금빛 눈, 노란 점퍼, 빨간 목도리, 번개 무늬 헤드폰(고글은 쓰지 않는다). 파트너는 푸른 털, 남색 줄무늬, 번개 뿔과 꼬리, 빨간 천. 새 그림도 이 색을 지킨다.

### 파일

- game/rider.gd: 움직임. 발밑 면의 방향 n을 따라 붙으므로 땅, 벽, 옥상이 같은 코드다. 손맛 숫자는 맨 위 상수(G, TOP, FAST, JUMP)와 ground()의 밀기.
- game/fight.gd: 전투 전부. 맨 위 표가 파트너의 거리, 간격, 세기, 진화 시간과 몬스터 체력이다. 번개, 고리, 바람 줄기는 draw()가 한 덩어리로 그린다.
- game/cast.gd: 구워 둔 몸(art/cast.bin)을 읽는다. 솔이, 파트너, 동네 사람, 몬스터 모두 tools/cast에서 고친 뒤 다시 굽는다.
- game/beast.gd: 파트너와 몬스터. 앞은 +z. 몬스터 뼈 번호는 tools/cast/monsters.py의 각 Mon() 옆, 파트너는 tools/cast/pal*.py의 rig. game/doll.gd: 사람 몸. fit()이 동작 자료를 이 비율로 옮긴다. 앞은 +x, 동작은 art/moves.bin. game/crowd.gd: 동네 사람. game/hero.gd: 주인공(보드, 판, 두 발을 따로 계산하고 상체에 동작을 섞는다).
- game/town.gd: 동네. villa, shop, conv, stall, bank, stairs, vent, light_road로 짓는다. rail()로 넣은 선은 저절로 탈 수 있다. walks, stands, dens가 사람과 몬스터 자리.
- game/cinema.gd: 모든 연출 장면.
- game/story.gd: 놀이의 흐름과 저장. 구역, 의뢰, 딱지, 보드, 레벨의 숫자가 모두 맨 위 표에 있다. game/menu.gd: 가방과 결과. game/ghost.gd: 유령 기록. server/record.jsp: 기록 보관함(Tomcat에 넣는다).
- game/props.gd: 만지는 물건과 튀는 조각, 이웃의 간식. game/weather.gdshader: 비, 벚꽃, 눈.
- game/kit.gd: 도형을 모아 면, 먹선, 부딪히는 면, 뼈대를 만든다. 무늬 번호는 cel.gdshader와 같다.
- game/main.gd: 카메라, 입력, 점수, 멈칫과 느린 장면. game/hud.gd, game/sound.gd.
- tools/face.py와 art/face.png는 0.1에서 쓰던 것으로 지금 게임은 쓰지 않는다.
- 주의: Compatibility 렌더러는 셰이더 색을 그대로 내보낸다. 그림자를 끄면 해 세기가 달라져 speed_watch()에서 2.6배로 맞춘다. bin 파일은 export_presets.cfg의 include_filter에 있어야 웹에 들어간다.

### 테스트

- tests/play.gd 모두 통과: 구역 셋과 대장의 틈, 먹통대왕 뒤 다시 물들기, 의뢰 일곱, 딱지 열두 장, 보드, 레벨과 진화 갈래, 딱 착지와 딱 피하기, 가방 멈춤, 한 판과 유령, 저장, 온누리깨비, 연출 여덟 가지를 끝까지 틀기와 넘기기, 없는 글자 검사, 묘기 9종, 매뉴얼, 넘어졌다 일어나기, 같이 놀기, 비밀기지.
- 흉내 놀이꾼이 한 바퀴(구역 셋과 대왕)를 약 6분 30초에 마쳤다. 사람에게 맞는 난이도인지는 테스트 미완료.
- record.jsp는 Tomcat 10.1에서 읽기, 쓰기, 잘못된 글 막기, 여덟 개 제한을 확인했다.
- tests/ride.gd 모두 통과: 언덕, 옥상, 벽, 계단, 스케이트장, 환풍구 6개, 네온 노선 끝까지, 전깃줄, 파트너 공격, 들이받기, 밟기, 튕겨 나기, 두 번 진화, 먹통대왕, 진화 풀림, 사람과 몬스터 자리, 번개 길, 던지기, 방방, 물건 7종, 벽에 박히기, 연쇄 충돌, 필살기, 기억하는 이웃, 날씨, 무작위 입력 3분.
- 크롬 390×844 터치와 960×600에서 실행 오류 없음. 그래픽 카드 없는 환경에서 초당 7장 안팎. 느린 기기에서는 speed_watch()가 그림자와 바닥 반사를 끈다. 게임 파일 13 MB(엔진 38 MB).
- 소리: 크롬에서 192.168 주소와 듀오식 틀을 흉내 내 소리 크기를 쟀다. 0.4는 0, 0.5는 계속 나온다.
- 테스트 미완료: 1.0을 소유자 PC에서 열어 보기, 실물 휴대폰의 속도, 조작감과 진동, 소유자 PC의 일반 크롬 속도, 소리를 귀로 듣기.
- PNG와 WAV는 PC로 옮길 때 꼬리표가 붙어 바이트가 달라질 수 있다. 내용은 같다.

### 다음 할 일

- 소유자 의견으로 의뢰 간격, 대장 체력, 딱지 세기를 맞춘다.
- 소유자가 타 본 의견으로 빠르기, 타격감, 난이도 조정. 이름 '기와보드'는 지금 무대와 맞지 않아 소유자가 바꿀지 정한다.
