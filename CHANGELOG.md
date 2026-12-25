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
