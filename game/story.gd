extends Node3D
# 놀이의 흐름: 물든 구역 되찾기, 이웃 의뢰, 파트너 성장, 딱지와 보드, 3분 한 판, 저장.
const Kit=preload("res://kit.gd")
const SAVE="user://save.json"
# 구역: 가운데, 반지름, 대장이 나오는 자리, 되찾으면 받는 보드
const ZONES=[
{"name":"별별시장","at":Vector3(-20,0,57),"r":16.,"lair":Vector3(-14,0,57),"boss":"vend","title":"왕꿀꺽통","board":1,"tip":"캔을 다 쏘면 입을 벌려! 그때 때리자"},
{"name":"고가 밑","at":Vector3(20,0,43),"r":15.,"lair":Vector3(12,0,34),"boss":"kick","title":"왕쌩쌩이","board":2,"tip":"돌진을 피하면 벽에 박고 어질어질!"},
{"name":"윗마을","at":Vector3(4,12,-57),"r":21.,"lair":Vector3(16,12,-56),"boss":"phone","title":"왕따르릉","board":3,"tip":"높이 올라가서 위에서 밟자!"}]
const NEED=6
const FOES=[Vector3(-14,0,38),Vector3(-10,0,56),Vector3(-20,0,56),Vector3(20,0,42),Vector3(12,0,30),Vector3(12,0,36)]
# 딱지: 이름, 설명, 색, 그림
const CARDS=[
["벽번개","벽을 타는 동안 번개가 나간다","7ff4ff","bolt"],
["쿵착지","높이서 내려오면 둘레가 터진다","ffb04a","down"],
["불꽃질주","질주한 자리에 불길이 남는다","ff6a4a","fire"],
["자석","도깨비불과 캔이 끌려온다","ff5fa8","magnet"],
["삼단뛰기","공중에서 한 번 더 뛴다","9af07a","up"],
["연쇄번개","파트너 번개가 더 많이 옮아간다","ffe14a","chain"],
["딱눈","딱 맞춰 누르기가 쉬워진다","b8a0ff","eye"],
["전깃밥","난간을 타면 진화 게이지가 찬다","7fc8ff","rail"],
["회오리","공중 묘기가 몬스터를 띄운다","7fe0c0","spin"],
["간식주머니","기운이 빨리 찬다","ff9ad0","snack"],
["고무공","밟으면 더 높이 튀고 둘레를 친다","ffd84a","ball"],
["물벼락","물웅덩이를 지나면 전기가 퍼진다","5fa8ff","drop"]]
# 함께 끼우면 더 세지는 짝
const PAIRS=[[1,10,"지진공"],[0,5,"번개 그물"],[2,8,"불회오리"],[11,3,"자석 물벼락"]]
const BOARDS=[
{"name":"동네판","say":"무난해서 믿음직한 첫 보드","top":18.,"jump":9.6,"cost":22.,"ram":1.,"fall":1.,"col":["2a2f58","ffe14a","ff5fa8"]},
{"name":"토끼판","say":"높이 뛰고 천천히 내려온다","top":17.5,"jump":12.,"cost":22.,"ram":1.,"fall":.84,"col":["f4f0ff","ff9ad0","ffffff"]},
{"name":"황소판","say":"박치기가 세고 질주가 싸다","top":17.,"jump":9.,"cost":14.,"ram":1.7,"fall":1.05,"col":["7a2a2a","ff7a3a","ffd23f"]},
{"name":"번개판","say":"가장 빠르다. 멈추기는 어렵다","top":22.5,"jump":9.6,"cost":24.,"ram":1.15,"fall":1.,"col":["1f6a8a","7ff4ff","ffe14a"]}]
const NAMES=["여우","곰돌이","토끼","고양이","너구리","오리","다람쥐","펭귄"]
const KIN=["","날쌘","힘센"]
var game
# ---- 저장되는 것
var round_=1
var zones=[{"left":NEED,"free":false},{"left":NEED,"free":false},{"left":NEED,"free":false}]
var xp=0.
var lv=1
var coins=0
var cards={}         # 딱지 번호 -> 별 1~3
var worn=[]          # 끼운 딱지, 셋까지
var board=0
var owned=[0]
var done=0           # 끝낸 의뢰
var who=randi()%8
var id=""
var seen={}          # 본 이야기: 진화 단계와 오프닝
var record={"score":0,"ghost":""}
# ---- 지금
var chief_zone=-1
var wash=[1.,1.,1.]  # 화면에 물든 정도
var final=false
var rest=0.          # 모두 되찾은 뒤 다시 물들 때까지
var tricks=0.
var fights=0.
var kin=0            # 진화 갈래: 1 날쌘 2 힘센
var show_card=null   # [딱지, 남은 시간, 새로 얻었는지]
var call=null        # 의뢰
var test=false
var call_t=16.
var last_call=""
var marks=[]
var fire=[]
var bolt_t=0.
var puddle_t=0.
var extra=false
var dirty=0.
var here=-1
var chime=0.

func setup(g):
	game=g
	load_()
	for i in 3:
		var o=Node3D.new()
		add_child(o)
		var m=MeshInstance3D.new()
		var c=CylinderMesh.new()
		c.top_radius=.9
		c.bottom_radius=.9
		c.height=13.
		c.radial_segments=18
		c.cap_top=false
		c.cap_bottom=false
		m.mesh=c
		m.position.y=6.5
		var a=StandardMaterial3D.new()
		a.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		a.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		a.cull_mode=BaseMaterial3D.CULL_DISABLED
		a.albedo_color=Color(1.,.88,.3,.30)
		m.material_override=a
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.add_child(m)
		var k=Kit.new()
		k.hard=false
		k.tube(Vector3(0,0,0),Vector3(0,.7,0),.02,.42,"ffe14a",9,10)
		k.tube(Vector3(0,.7,0),Vector3(0,1.3,0),.18,.18,"ffe14a",9,8)
		var n=k.node()
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.add_child(n)
		o.visible=false
		marks.append([o,n,a])
	for i in 3: wash[i]=0. if zones[i].free else 1.
	ride(board)

func load_():
	if DisplayServer.get_name()=="headless" and not test or not FileAccess.file_exists(SAVE):
		fresh_id()
		return
	var d=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary: return fresh_id()
	round_=maxi(1,int(d.get("round",1)))
	var z=d.get("zones",[])
	if z is Array and z.size()==3: for i in 3: zones[i]={"left":clampi(int(z[i].left),0,NEED),"free":bool(z[i].free)}
	xp=float(d.get("xp",0))
	lv=clampi(int(d.get("lv",1)),1,20)
	coins=maxi(0,int(d.get("coins",0)))
	var c=d.get("cards",{})
	for i in c: if int(i)<CARDS.size(): cards[int(i)]=clampi(int(c[i]),1,3)
	worn=d.get("worn",[]).map(func(i): return int(i)).filter(func(i): return cards.has(i)).slice(0,3)
	owned=d.get("owned",[0]).map(func(i): return clampi(int(i),0,3))
	board=int(d.get("board",0)) if int(d.get("board",0)) in owned else 0
	done=int(d.get("done",0))
	who=clampi(int(d.get("who",0)),0,7)
	id=str(d.get("id",""))
	var sn=d.get("seen",{})
	if sn is Dictionary: for i in sn: seen[str(i)]=true
	bond=maxf(0.,float(d.get("bond",0.)))
	var r=d.get("record",{})
	record={"score":int(r.get("score",0)),"ghost":str(r.get("ghost",""))}
	if id.length()!=12: fresh_id()
	if zones.all(func(q): return q.free): rest=20.

func fresh_id():
	id=""
	for i in 12: id+="abcdefghijkmnpqrstuvwxyz23456789"[randi()%32]

func save(): dirty=.6

# ---------- 둘 사이
const BOND=["아직 서먹","친구","단짝","가족 같은 사이","둘도 없는 사이"]
const STEP=[0.,15.,45.,90.,160.]
var bond=0.
var bond_t={}
func close(): 
	var n=0
	for i in 5: if bond>=STEP[i]: n=i
	return n
func bond_up(kind,n):
	# 같은 놀이만 되풀이하면 조금만 오른다.
	var was=close()
	bond+=n if bond_t.get(kind,0.)<=0. else n*.15
	bond_t[kind]=25.
	if close()>was:
		game.shout(BOND[close()]+"!","ff9ac0",1.6)
		game.tell("찌릿과 더 친해졌다! 파트너의 힘이 세진다")
		game.audio.hit("evolve",-8.,1.25)
	save()

# [솔이, 파트너] 한마디씩. 파트너의 말은 단계마다 성격이 다르다: 장난꾸러기, 허세 부리는 형, 말수 적은 보호자, 신비로운 수호자
const CHAT={
"win":[["봤어? 봤지?","또 해! 또 해!"],["나 좀 멋있었다!","흥, 내가 더 멋져!"],["해냈다!","...잘했다."],["우리 최고지?","별들도 보았다."]],
"perfect":[["완벽해!","우와아!"],["딱 맞았어!","내가 가르쳤지!"],["느낌 왔어!","...음, 좋아."],["방금 그거!","바람이 웃었다."]],
"bail":[["아야야... 안 아파!","코피 나! 진짜야?"],["이, 일부러 그런 거야!","푸하하! 다시 해 봐!"],["괜찮아, 진짜로.","...손 잡아."],["으... 하늘이 도네.","넘어진 만큼 강해진다."]],
"벚꽃":[["벚꽃이다!","먹어도 돼?"],["예쁘다...","꽃보다 나지?"],["봄이네.","...따뜻하군."],["소원 빌자!","꽃잎이 길을 알려 준다."]],
"소나기":[["으악, 비다!","첨벙첨벙!"],["머리 다 젖어!","번개는 내 친구야!"],["우산 없는데!","...내 뒤로 와."],["그날 같다.","우리가 처음 만난 비다."]],
"첫눈":[["눈이다!","하얀 거 뭐야?"],["눈싸움 할래?","봐주기 없기다!"],["춥다...","...갈기 덮어."],["조용하네.","온 동네가 숨을 쉰다."]],
"base":[["우리 기지다!","소파 내 거!"],["좀 쉬자.","난 안 지쳤는데?"],["여기 오면 편해.","...지키고 있겠다."],["별 잘 보인다.","저 별이 너다."]],
"pet":[["옳지, 옳지.","더! 거기 더!"],["귀여운데?","귀, 귀엽다니!"],["갈기 폭신해.","...나쁘지 않군."],["따뜻하다.","네 손이 더 따뜻하다."]],
"snack":[["떡꼬치 먹을래?","냠냠냠!"],["하나만 줄게.","두 개 줘!"],["많이 먹어.","...맛있군."],["이거 좋아하지?","그 맛이 그리웠다."]],
"hug":[["안아 줄게!","찌이릿!"],["가끔은 괜찮지?","오늘만이다!"],["든든해.","...언제까지나."],["고마워.","나야말로 고맙다."]],
"idle":[["안 무서워, 하나도.","나는 조금 무서워!"],["다음엔 어디 갈까?","제일 높은 데!"],["조용하네.","...좋은 날이다."],["같이 있으니까 좋다.","늘 곁에 있다."]]}
var chat_t=0.
var reply=null
func chat(kind,force=false):
	if game.mode!="play" or game.cinema.on or not CHAT.has(kind) or chat_t>0. and not force: return
	chat_t=9.
	var F=game.fight
	var w=CHAT[kind][F.stage-1]
	var H=game.hero
	game.bubble(func(): return H.global_position+H.global_basis.y*1.95,w[0],"fff6dc",1.25)
	reply=[1.2,w[1]]
func talk(dt):
	chat_t-=dt
	for k in bond_t: bond_t[k]-=dt
	if reply!=null:
		reply[0]-=dt
		if reply[0]<=0.:
			var F=game.fight
			game.bubble(func(): return F.pal_at+Vector3(0,[0.,1.5,2.35,3.3,2.8][F.stage],0),reply[1],["","c8f0ff","ffe8a0","e0e4ff","fff3c0"][F.stage],2.0)
			game.audio.voice("pal%d"%F.stage,-14.)
			F.glad=maxf(F.glad,1.)
			reply=null
func save_tick(real):
	if dirty>0.:
		dirty-=real
		if dirty<=0.: save_now()
	if show_card!=null:
		show_card[1]-=real
		if show_card[1]<=0.: show_card=null
func save_now():
	dirty=0.
	if DisplayServer.get_name()=="headless": return
	var f=FileAccess.open(SAVE,FileAccess.WRITE)
	if f!=null: f.store_string(JSON.stringify({"round":round_,"zones":zones,"xp":xp,"lv":lv,"coins":coins,"cards":cards,"worn":worn,"board":board,"owned":owned,"done":done,"who":who,"id":id,"record":record,"seen":seen,"bond":bond}))

# ---------- 구역
func timed(): return game.timed
func zone_at(p):
	for i in 3:
		var z=ZONES[i]
		if Vector2(p.x-z.at.x,p.z-z.at.z).length()<z.r and absf(p.y-z.at.y)<11.: return i
	return -1
func stained(p):
	if timed(): return false
	var i=zone_at(p)
	return i>=0 and wash[i]>.5
func all_free(): return zones.all(func(z): return z.free)
func hard(): return 1.+.35*(round_-1)+.045*(lv-1)

func killed(f):
	fights+=1.
	tricks*=.97
	var n=int(ceil(f.max/6.))
	coins+=mini(3,n)
	gain(4.+f.max*1.6)
	if timed(): return
	if call!=null and call.state==2 and call.type=="chase" and f.p.distance_to(game.rider.pos)<40.: step_call()
	if f.get("cap",false): return freed(chief_zone)
	var i=zone_at(f.p)
	if i<0: i=zone_at(game.rider.pos)
	if i<0 or zones[i].free or chief_zone>=0: return
	zones[i].left=maxi(0,zones[i].left-1)
	if zones[i].left>0: game.pop(f.p+Vector3(0,2.4,0),"정화 %d/%d"%[NEED-zones[i].left,NEED],"b8f0a0",1.2)
	save()

func freed(i):
	chief_zone=-1
	if i<0: return
	zones[i].free=true
	zones[i].left=0
	coins+=20
	gain(80.)
	game.slowmo=1.4
	game.tell("%s에 색이 돌아왔다! 이웃들도 돌아왔어"%ZONES[i].name)
	game.shout("되찾았다!","b8f0a0",1.9)
	game.audio.hit("cure",-2.)
	game.audio.jingle()
	var b=ZONES[i].board
	if not b in owned:
		owned.append(b)
		board_news=b
	game.crowd.cheer()
	game.fight.high_five()
	if all_free():
		final=true
		later=9.
	trailer=4.5
	save()
var board_news=-1
var trailer=0.
const NEXT=[["별별시장의 배고픈 자판기","캔을 다 쏠 때까지 버텨야 해!"],["고가 밑의 질주자","벽을 등지고 기다리자, 찌릿!"],["윗마을을 덮은 날개","높이, 더 높이 올라가자!"],["마지막 신호, 먹통대왕","우리 동네는 우리가 지켜!"]]
var later=0.

func finished():
	# 먹통대왕까지 물리쳤다.
	final=false
	rest=50.
	coins+=50
	round_+=1
	game.tell("번개동을 모두 되찾았다! 최고의 콤비!")
	draw_card(true)
	save()

func again():
	for z in zones:
		z.free=false
		z.left=NEED
	game.tell("검은 신호가 더 세져서 돌아왔다! (%d번째)"%round_)
	game.audio.hit("roar",-6.)
	save()

# ---------- 성장
func need(): return 50.+lv*35.
func gain(n):
	xp+=n
	while xp>=need() and lv<20:
		xp-=need()
		lv+=1
		game.shout("레벨 %d!"%lv,"ffe14a",1.5)
		game.audio.hit("ready",-4.,1.15)
		game.fight.glad=1.6
		game.fight.rings.append([game.fight.pal_at,Vector3.UP,0.,.6,4.,"ffe14a",.35])
	if lv>=20: xp=minf(xp,need())
	save()
func trick():
	tricks+=1.
	fights*=.97
func choose(): kin=1 if tricks>fights*2.2 else 2
func pal_power(): return (1.+.06*(lv-1)+.04*close())*[1.,.85,1.55][kin]
func pal_wait(): return [1.,.62,1.12][kin]

func has(i):
	if not i in worn: return 0.
	var k=[0.,1.,1.5,2.][cards.get(i,1)]
	for p in PAIRS: if i in p.slice(0,2) and p[0] in worn and p[1] in worn: k*=1.5
	return k

func draw_card(free=false):
	if not free:
		if coins<10: return false
		coins-=10
	var i=randi()%CARDS.size()
	# 처음 세 장은 겹치지 않는다.
	while cards.size()<3 and cards.has(i): i=randi()%CARDS.size()
	var new_=not cards.has(i)
	if cards.get(i,0)>=3: coins+=5
	cards[i]=mini(3,cards.get(i,0)+1)
	if worn.size()<3 and not i in worn: worn.append(i)
	show_card=[i,2.6,new_]
	game.audio.hit("capsule",-3.)
	game.audio.hit("ready",-7.,1.3)
	save()
	return true

func wear(i):
	if i in worn: worn.erase(i)
	elif cards.has(i):
		if worn.size()>=3: worn.pop_front()
		worn.append(i)
	save()

func ride(i):
	board=i
	var b=BOARDS[i]
	var R=game.rider
	R.TOP=b.top
	R.JUMP=b.jump
	R.COST=b.cost
	R.fall=b.fall
	game.hero.deck(b.col)
	save()

# ---------- 딱지가 하는 일
func landed(hard_):
	extra=false
	var k=has(1)
	if k>0. and hard_>.42:
		game.fight.blast(game.rider.pos,3.2+1.2*k,1.6*k,"ffb04a")
		game.audio.hit("bam",-9.,.8)
func stomped(p):
	var k=has(10)
	if k>0.:
		game.rider.v.y+=2.5*k
		game.fight.blast(p,3.+k,1.3*k,"ffd84a")
func flipped():
	var k=has(8)
	if k>0. and game.rider.state=="air": game.fight.blast(game.rider.pos,3.2+k,1.1*k,"7fe0c0",true)
func splashed():
	var k=has(11)
	if k>0. and puddle_t<=0.:
		puddle_t=.9
		var o=game.rider.pos
		game.fight.rings.append([o+Vector3(0,.1,0),Vector3.UP,0.,.4,4.+2.*k,"5fa8ff",.25])
		for f in game.fight.foes: if f.on and f.dead<=0. and f.t>.5 and f.p.distance_to(o)<5.+2.*k: game.fight.zap_at(o+Vector3(0,.4,0),f,1.1*k)
func again_jump():
	# 삼단뛰기: 두 번째 도약 뒤에 한 번 더
	if has(4)>0. and not extra:
		extra=true
		game.rider.twice=true
func reach(): return 2.4 if has(3)<=0. else 2.4+14.*has(3)
func eye(): return 1.+.4*has(6)

func sticks(dt):
	var R=game.rider
	var F=game.fight
	bolt_t-=dt
	puddle_t-=dt
	if has(9)>0.: R.spirit=minf(100.,R.spirit+dt*4.*has(9))
	if has(7)>0. and R.state=="rail": F.fill(dt*4.5*has(7))
	if has(0)>0. and R.on_wall() and bolt_t<=0.:
		var f=F.near(R.pos,14.)
		if f!=null:
			bolt_t=.45
			F.zap_at(R.pos+R.n*.8,f,1.2*has(0))
	if has(2)>0. and R.boost>0. and R.state=="ground" and (fire.is_empty() or fire[-1][0].distance_to(R.pos)>1.1): fire.append([R.pos,2.4,0.])
	for q in fire:
		q[1]-=dt
		q[2]-=dt
		if randf()<dt*9.: game.fling(q[0]+Vector3(randf_range(-.3,.3),.2,randf_range(-.3,.3)),Vector3(0,2.6,0),.4,randf_range(.2,.4),Color(["ff6a3a","ffb03a","ffe14a"][randi()%3]),0)
		if q[2]<=0.:
			q[2]=.4
			for f in F.foes: if f.on and f.dead<=0. and f.t>.5 and f.p.distance_to(q[0])<1.8: F.strike(f,.7*has(2),(f.p-q[0])*Vector3(1,0,1),false,"card")
	fire=fire.filter(func(q): return q[1]>0.)

# ---------- 의뢰
const ASK={
"send":[["떡볶이 식기 전에 배달 좀 해 줘!","떡볶이"],["빌린 비디오 오늘까지래. 대신 반납해 줘!","비디오 테이프"],["만화책 다음 권, 친구한테 전해 줘!","만화책"],["교환 일기 전해 줘. 절대 보지 말고!","교환 일기"],["도시락 두고 갔어! 빨리 갖다 줘!","도시락"]],
"find":[["딱지 세 장 떨어뜨렸어. 찾아 줘!","딱지"],["구슬이 다 굴러갔어! 주워 줘!","구슬"]],
"show":[["요즘 보드가 유행이라며? 묘기 보여 줘!","묘기 5번 잇기"],["우울해... 신나는 거 보여 줘!","묘기 5번 잇기"]],
"chase":[["집 앞에 이상한 게 돌아다녀! 쫓아 줘!","몬스터 쫓기"]],
"sign":[["손님이 없네. 세움 간판 좀 돌려 줘!","간판 돌리기"]],
"wash":[["빨래가 안 말라. 바람 좀 일으켜 줘!","빨래 가르기"]],
"vend":[["목말라! 자판기 좀 쳐 줄래?","자판기 치기"]]}
const COUNT={"send":1,"find":3,"show":5,"chase":3,"sign":3,"wash":3,"vend":2}

func people(): return range(game.crowd.all.size()).filter(func(i):
	var d=game.crowd.all[i]
	return d.mode=="stand" and not stained(d.pos))

func new_call(force=""):
	var p=game.rider.pos
	var list=people()
	list.sort_custom(func(a,b): return game.crowd.all[a].pos.distance_to(p)<game.crowd.all[b].pos.distance_to(p))
	list=list.filter(func(i): return game.crowd.all[i].pos.distance_to(p)>8.)
	if list.size()<3: return
	var g=list[randi()%mini(4,list.size())]
	var kinds=ASK.keys().filter(func(k): return k!=last_call)
	var type=force if force!="" else kinds[[0,0,1,2,3,4,5,6][randi()%8]%kinds.size()]
	last_call=type
	var q=ASK[type][randi()%ASK[type].size()]
	call={"type":type,"who":g,"text":q[0],"item":q[1],"state":1,"left":75.,"n":0,"need":COUNT[type],"spots":[game.crowd.all[g].pos],"to":-1}
	game.tell(q[0],["민지","동수","하늘이","보람이","슬기","재범이","나래","아름이"][g%8])

func begin_call():
	var at=game.crowd.all[call.who].pos
	call.state=2
	var far=0.
	match call.type:
		"send":
			var list=people().filter(func(i): return i!=call.who and game.crowd.all[i].pos.distance_to(at)>22.)
			if list.is_empty(): list=people().filter(func(i): return i!=call.who)
			call.to=list[randi()%list.size()]
			call.spots=[game.crowd.all[call.to].pos]
			far=call.spots[0].distance_to(at)*1.25+absf(call.spots[0].y-at.y)*3.
		"find":
			var w=Array(game.town.wisps).filter(func(o): return o.distance_to(at)<34. and o.distance_to(at)>5. and not stained(o))
			w.shuffle()
			call.spots=[]
			for o in w: if call.spots.size()<3 and call.spots.all(func(s): return s.distance_to(o)>6.): call.spots.append(o)
			call.need=call.spots.size()
			far=70.
		"sign","wash","vend":
			var w=game.props.list.filter(func(o): return o.k==call.type)
			w.sort_custom(func(a,b): return a.p.distance_to(at)<b.p.distance_to(at))
			call.spots=w.slice(0,1 if call.type=="wash" else call.need).map(func(o): return o.p-Vector3(0,1.4 if o.k=="wash" else 0.,0))
			call.need=mini(call.need,w.size())
			far=40.+at.distance_to(call.spots[-1])*1.5
		_:
			call.spots=[]
			far=170. if call.type=="chase" else 150.
	call.left=24.+far/5.5
	game.shout("부탁 접수!","ffe9a0",1.2)
	game.audio.hit("ready",-7.)
	game.crowd.react(game.crowd.all[call.who],"yes")
	if call.type=="chase": game.fight.spawn_t=.1

func step_call(at=null):
	call.n+=1
	if at!=null: call.spots.erase(at)
	game.audio.wisp(call.n)
	if call.n<call.need:
		game.pop(game.rider.pos+Vector3(0,2.2,0),"%d/%d"%[call.n,call.need],"ffe14a",1.4)
		return
	var c=call
	call=null
	call_t=randf_range(9.,16.)
	done+=1
	coins+=8+2*mini(6,round_)
	gain(35.)
	game.combo.append("의뢰 성공")
	game.base+=600
	game.rest=0.
	var i=c.to if c.to>=0 else c.who
	var d=game.crowd.all[i]
	game.crowd.react(d,"yes")
	if d.o.visible: game.crowd.say(d,["고마워! 최고야!","역시 너야!","덕분에 살았다!"],"b8f0a0")
	game.crowd.befriend(i)
	game.shout("의뢰 성공!","b8f0a0",1.7)
	game.audio.hit("evolve",-8.,1.3)
	game.tell("고마워! 동전 %d개랑 딱지 한 장 보낼게"%(8+2*mini(6,round_)))
	draw_card(true)

func touched(kind):
	if call!=null and call.state==2 and call.type==kind:
		var p=game.rider.pos
		var best=null
		for s in call.spots: if best==null or s.distance_to(p)<best.distance_to(p): best=s
		step_call(best if kind!="wash" else null)

func calls(dt):
	if call==null:
		call_t-=dt
		if call_t<=0. and chief_zone<0 and game.fight.boss==null: new_call()
		return
	call.left-=dt
	var p=game.rider.pos
	if call.state==1:
		if p.distance_to(call.spots[0])<4.6: begin_call()
	elif call.type in ["send","find"]:
		for s in call.spots:
			if p.distance_to(s)<(4.6 if call.type=="send" else 2.4):
				step_call(s)
				break
	elif call.type=="show":
		call.n=mini(4,game.combo.size())
		if game.combo.size()>=5:
			call.n=4
			step_call()
	if call!=null and call.left<=0.:
		if call.state==2: game.tell("괜찮아, 다음에 또 부탁할게!")
		call=null
		call_t=14.

# 지금 가야 할 곳 [자리, 색, 이름]
func goals():
	if timed() or game.mode!="play": return []
	if call!=null:
		var c="ffe14a" if call.state==1 else "7ff4ff"
		return call.spots.map(func(s): return [s,c,"부탁" if call.state==1 else call.item])
	if final or rest>0. or chief_zone>=0: return []
	var best=-1
	var d=1e9
	for i in 3:
		var l=ZONES[i].at.distance_to(game.rider.pos)
		if not zones[i].free and l<d:
			d=l
			best=i
	if best<0 or here==best: return []
	return [[ZONES[best].at,"b08aff",ZONES[best].name]]

func headline():
	if timed(): return ""
	var F=game.fight
	if call!=null: return ("부탁한 친구에게 가자" if call.state==1 else "%s %s"%[call.item,"" if call.need<2 else "%d/%d"%[call.n,call.need]])+"  %d초"%ceili(maxf(0.,call.left))
	if chief_zone>=0: return ZONES[chief_zone].tip
	if final: return "먹통대왕이 온다!" if F.boss==null else "먹통대왕을 물리치자!"
	if here>=0 and not zones[here].free: return "%s 정화 %d/%d"%[ZONES[here].name,NEED-zones[here].left,NEED]
	if rest>0.: return "번개동의 평화로운 한때" if seen.has("base") else "옥상 어딘가에 비밀기지가 있대"
	return "물든 구역을 되찾자"

func run(dt,real):
	save_tick(real)
	var a=[]
	for i in 3:
		var goal=0. if zones[i].free or timed() else 1.
		wash[i]=move_toward(wash[i],goal,real*(.45 if goal<.5 else .7))
		a.append(Vector4(ZONES[i].at.x,ZONES[i].at.z,ZONES[i].r,wash[i]))
	Kit.CEL.set_shader_parameter("zone",a)
	if game.mode!="play":
		for m in marks: m[0].visible=false
		return
	if not seen.has("fun") and game.fight.can_play() and game.note_t<=0. and not timed():
		seen["fun"]=true
		save()
		game.tell("멈춰 서면 찌릿과 놀 수 있어! 보라색 단추나 찌릿을 눌러 보자" if game.hud.seen_touch else "멈춰 서면 찌릿과 놀 수 있어! K를 눌러 보자")
	talk(dt)
	sticks(dt)
	if trailer>0. and game.slowmo<=0.:
		trailer-=dt
		if trailer<=0. and not timed():
			var n=-1
			for i in [1,0,2]: if not zones[i].free and n<0: n=i
			if all_free(): n=3
			if n>=0: game.cinema.preview(n,NEXT[n])
	if board_news>=0 and game.slowmo<=0. and game.note_t<=0.:
		game.tell("새 보드 '%s'을 얻었다! 가방에서 바꿔 타자"%BOARDS[board_news].name)
		board_news=-1
	var was=here
	here=zone_at(game.rider.pos)
	if not timed():
		if here>=0 and here!=was and not zones[here].free and chief_zone<0 and game.note_t<=0.: game.tell("%s이 물들었어! 몬스터를 물리치면 색이 돌아와"%ZONES[here].name if ZONES[here].name!="고가 밑" else "고가 밑이 물들었어! 몬스터를 물리치면 색이 돌아와")
		calls(dt)
		var F=game.fight
		# 구역의 몬스터를 다 물리치면 대장이 나온다.
		if chief_zone<0 and here>=0 and not zones[here].free and zones[here].left<=0 and F.boss==null and F.fin<=0.:
			var z=ZONES[here]
			var f=F.captain_up(z.boss,z.lair)
			if f!=null:
				chief_zone=here
				game.tell("%s"%z.tip)
				game.cinema.intro(f,"%s 대장"%z.name,z.title)
		elif chief_zone>=0 and (F.chief==null or not F.chief.on):
			F.chief=null
			chief_zone=-1
		if later>0.:
			later-=dt
			if later<=0.: F.spawn_t=.5
		if rest>0.:
			rest-=dt
			if rest<=0. and all_free() and not final: again()
	# 갈 곳 표시
	var g=goals()
	for i in 3:
		var m=marks[i]
		m[0].visible=i<g.size()
		if i<g.size():
			m[0].position=g[i][0]
			m[1].position=Vector3(0,2.7+.25*sin(game.t*4.),0)
			m[1].rotation.y=game.t*2.
			var c=Color(g[i][1])
			m[2].albedo_color=Color(c.r,c.g,c.b,.22+.06*sin(game.t*5.))
