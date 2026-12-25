# 기와보드 (Giwa Board)

**v0.1 시험판** 달빛 아래 한옥 골목을 스케이트보드로 누비는 3D 게임. 길, 담, 벽, 기와지붕, 전깃줄, 하늘의 빛길까지 모두 탄다.

## 조작

| | PC | 휴대폰 |
|---|---|---|
| 달리기 | 방향키, WASD | 왼쪽 화면 끌기 |
| 뛰기, 공중 도약 | 스페이스 (공중에서 한 번 더) | 빨간 단추 |
| 묘기(공중), 질주(땅) | Shift, J, E | 파란 단추 |
| 둘러보기 | 마우스 끌기 | 오른쪽 화면 끌기 |
| 처음 자리로, 소리 | R, M | 오른쪽 위 단추 |

벽은 빠르게 부딪히면 저절로 타고 오른다. 난간, 담장, 처마, 전깃줄은 위로 뛰어내리면 저절로 붙는다. 장승 앞 빛나는 원을 밟으면 높이 솟는다.

## 만들고 넣기

필요한 것: Godot 4.5.1과 웹 내보내기 템플릿, Node.js

```
godot --headless --path game --import
godot --headless --path game --script tests/ride.gd      (절대 경로로)
godot --headless --path game --export-release Web 절대경로/build/index.html
node tools/lan.cjs
```

build 폴더의 파일을 Tomcat webapps/giwa에 넣는다. 주소는 /giwa/ 이고 듀오 오락실에서도 열린다.

얼굴 그림은 `python tools/face.py`, 음악과 효과음은 `python tools/sound.py`로 다시 만든다. 나머지 모양은 모두 게임 안에서 코드로 짓는다.

## 출처

- 글꼴: Black Han Sans, East Sea Dokdo (SIL Open Font License, game/fonts에 원문)
- 음악 악기: MuseScore General SoundFont (MIT). 가락과 효과음은 이 게임을 위해 새로 만들었다.
- 엔진: Godot Engine (MIT)
