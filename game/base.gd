extends Node3D
# 옥상 비밀기지: 둘이 쉬는 곳. 얻은 보드와 딱지가 저절로 걸리고, 머무르면 기운이 차오른다.
const Kit=preload("res://kit.gd")
const AT=Vector3(-14.6,10.34,-1.6)
var game
var inside=false
var shelf=null
var sign_=""
var stay=0.
var twinkle=[]

func setup(g):
	game=g
	position=AT
	var k=Kit.new()
	k.hard=false
	# 알록달록한 천막
	for x in [-2.1,2.1]:
		k.tube(Vector3(x,0,.9),Vector3(x,2.35,.9),.045,.045,"8a5a3a",5,6)
		k.tube(Vector3(x,0,-1.9),Vector3(x,2.75,-1.9),.045,.045,"8a5a3a",5,6)
	for i in 6:
		var a=-2.25+i*.75
		k.begin()
		k.grid(func(u,v): return Vector3(a+u*.75,lerpf(2.80,2.28,v)-.16*sin(v*PI)-.10*sin(u*PI)*v,lerpf(-2.05,1.15,v)),4,6,["ff6a5a","fff3dc"][i%2],0)
		k.done()
		k.tube(Vector3(a+.375,2.34,1.13),Vector3(a+.375,2.10,1.16),.36,.02,["ff6a5a","fff3dc"][i%2],0,3)
	# 주워 온 소파
	k.box(Vector3(-.75,0,-1.25),Vector3(2.0,.42,.85),"3f7f8a",0)
	k.box(Vector3(-.75,.30,-1.62),Vector3(2.0,.72,.24),"357078",0)
	for x in [-1.82,.32]: k.box(Vector3(x,.1,-1.25),Vector3(.22,.62,.9),"357078",0)
	k.box(Vector3(-1.2,.40,-1.40),Vector3(.52,.42,.18),"ffd23f",0)
	k.box(Vector3(-.35,.40,-1.42),Vector3(.46,.40,.16),"f03a30",0)
	# 찌릿 방석과 밥그릇
	k.ball(Vector3(1.25,.11,-.95),Vector3(.52,.15,.46),"ff9ab8",0,14,6)
	k.ball(Vector3(1.25,.20,-.95),Vector3(.34,.08,.30),"fff0dc",0,12,5)
	k.tube(Vector3(1.85,0,-.55),Vector3(1.85,.14,-.55),.17,.21,"5fb8f0",0,12)
	# 나무 상자 탁자, 라디오, 컵라면
	k.box(Vector3(-.7,0,-.10),Vector3(.95,.34,.55),"c08a52",5)
	k.box(Vector3(-.95,.34,-.12),Vector3(.44,.26,.16),"e8503f",0)
	k.box(Vector3(-.95,.40,-.03),Vector3(.34,.12,.02),"fff0c0",9)
	k.tube(Vector3(-.78,.60,-.12),Vector3(-.62,.98,-.12),.008,.008,"c8c8d0",0,4,false)
	for q in [[-.48,-.02,"f4ecd8"],[-.40,-.24,"ffb84a"]]: k.tube(Vector3(q[0],.34,q[1]),Vector3(q[0],.50,q[1]),.065,.085,q[2],0,10)
	# 만화책 더미
	for i in 7: k.box(Vector3(.10+.02*sin(i*2.),.0+i*.055,.02),Vector3(.30,.055,.40),["ff6a5a","5fb8f0","ffd24a","7fd08a"][i%4],0)
	# 보드 거치대와 딱지 판
	k.box(Vector3(2.62,0,-1.5),Vector3(.10,1.7,.10),"8a5a3a",5)
	k.box(Vector3(2.62,0,.1),Vector3(.10,1.7,.10),"8a5a3a",5)
	for y in [.35,.85,1.35]: k.box(Vector3(2.60,y,-.7),Vector3(.12,.07,1.8),"8a5a3a",5)
	k.box(Vector3(.05,1.12,-1.98),Vector3(2.3,1.05,.06),"b88a5a",5)
	k.box(Vector3(.05,1.17,-1.94),Vector3(2.16,.95,.03),"e8c48a",0)
	# 색색 전구
	for i in 13:
		var u=i/12.
		var p=Vector3(lerpf(-2.1,2.1,u),2.33-.34*sin(u*PI),1.0)
		k.ball(p-Vector3(0,.07,0),.06,["ffe14a","ff8ac0","7ff4ff","9af07a"][i%4],9,7,5)
		if i>0:
			var v=(i-1)/12.
			k.tube(Vector3(lerpf(-2.1,2.1,v),2.33-.34*sin(v*PI),1.0),p,.012,.012,"3a3448",0,4,false)
	add_child(k.node())
	fill()

# 얻은 보드와 딱지를 건다.
func fill():
	var S=game.story
	var now=str(S.owned)+str(S.cards)
	if now==sign_: return
	sign_=now
	if shelf!=null: shelf.queue_free()
	var k=Kit.new()
	k.hard=false
	for n in S.owned.size():
		var c=S.BOARDS[S.owned[n]].col
		var y=.50+n*.40
		k.box(Vector3(2.44,y,-.7),Vector3(.20,.05,1.15),c[0],0)
		k.box(Vector3(2.40,y+.05,-.7),Vector3(.12,.012,1.0),c[1],0)
		for z in [-1.05,-.35]: k.tube(Vector3(2.30,y-.03,z),Vector3(2.40,y-.03,z),.05,.05,c[2],0,8)
	for i in S.CARDS.size():
		var p=Vector3(-.80+(i%6)*.34,1.87-(i/6)*.42,-1.90)
		var got=S.cards.has(i)
		k.ink=1. if got else 0.
		k.tube(p,p+Vector3(0,0,.03),.135,.135,S.CARDS[i][2] if got else "cfa870",0,14)
		if got: k.tube(p+Vector3(0,0,.03),p+Vector3(0,0,.04),.075,.075,"fffaf0",0,10)
	shelf=k.node()
	add_child(shelf)

func run(dt):
	visible=game.rider.pos.distance_to(AT)<60.
	if game.mode!="play" or game.timed:
		inside=false
		return
	var p=game.rider.pos-AT
	var was=inside
	inside=absf(p.x)<3.6 and absf(p.z)<3.2 and absf(p.y)<2.5
	if not inside:
		stay=0.
		return
	if not was:
		fill()
		if not game.story.seen.has("base"):
			game.story.seen["base"]=true
			game.story.coins+=10
			game.story.save()
			game.tell("옥상 비밀기지를 찾았다! 모은 보드와 딱지가 여기 걸린다")
			game.shout("비밀기지!","ffe14a",1.8)
			game.audio.hit("evolve",-8.,1.2)
		else: game.story.chat("base")
	stay+=dt
	game.rider.spirit=minf(100.,game.rider.spirit+dt*14.)
	if game.rider.v.length()<1.: game.fight.fill(dt*3.)
