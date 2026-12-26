extends Node3D
# 파트너, 몬스터, 진화, 번개와 충격 고리. 보드를 타는 동안 파트너가 알아서 싸우고, 플레이어는 들이받고 밟고 진화시킨다.
const Motion=preload("res://motion.gd")
var recoil=0.
var ink_hit=0.
var ink_at=Vector3.ZERO
const Kit=preload("res://kit.gd")
var bun
var accent=0.
var saddle=0.
var paws=[0.,0.,0.,0.]
var stride=0.
var guard=0.
var sniff=0.
const Beast=preload("res://beast.gd")
const NAMES=["","찌릿","번개깨비","천둥깨비","온누리깨비"]
const REACH=[0.,15.,19.,26.,32.]
const WAIT=[0.,1.15,.8,.62,.5]
const HURT=[0.,1.,2.,3.,4.5]
const LAST=[0.,0.,45.,36.,24.]
# 검은 신호에 물든 동네 물건들. way는 움직이는 방식: hop 콩콩 fly 날기 rush 돌진 king 대왕
const HP={"box":3.,"light":3.,"phone":2.,"kick":6.,"vend":8.,"boss":90.}
const NAME={"box":"덥석상자","light":"깜빡눈","phone":"따르릉새","kick":"쌩쌩이","vend":"꿀꺽통","boss":"먹통대왕"}
const WAY={"box":"hop","light":"hop","phone":"fly","kick":"rush","vend":"hop","boss":"king"}
const GAIN={"box":14.,"light":14.,"phone":12.,"kick":24.,"vend":28.,"boss":100.}
const PRIZE={"box":200,"light":220,"phone":220,"kick":450,"vend":600,"boss":5000}
const MID={"box":.6,"light":1.,"phone":0.,"kick":.85,"vend":1.1,"boss":1.9}
const WIDE={"box":.75,"light":.75,"phone":.6,"kick":1.05,"vend":1.05,"boss":2.2}
var game
var pals=[null]
var stage=1
var gauge=20.
var power=0.        # 진화가 이어지는 남은 시간
var pal_at=Vector3.ZERO
var pal_v=Vector3.ZERO
var pal_yaw=0.
var outing=0.
var run_ahead=0.
var perch=0.
var worry=0.
var brake=0.
var prev_speed=0.
var lane_side=-1.
var look_back=false

# Only improvise while both friends are free. Keep attacks and authored scenes authoritative.
func companion_goal(dt,goal,cx):
	var r=game.rider
	var speed=r.v.length()
	outing=fposmod(outing+dt,14.)
	if prev_speed-speed>1.8: brake=minf(1.,prev_speed*.066)
	prev_speed=speed
	brake=move_toward(brake,0.,dt*2.4)
	worry=move_toward(worry,float(r.bail>0. or r.stun>.12),dt*6.)
	var lap=smoothstep(.8,2.6,outing)*(1.-smoothstep(3.65,5.4,outing))
	run_ahead=lerpf(run_ahead,lap*smoothstep(3.,6.5,speed),1.-exp(-dt*4.))
	look_back=run_ahead>.68
	var board_ride=speed>2. and speed<10. and outing>9. and outing<10.7 and r.spin<=0. and r.bail<=0.
	perch=move_toward(perch,float(board_ride),dt*3.2)
	var lead=run_ahead*2.1+brake*.86
	var sniff_walk=(.5+.5*sin(t*2.1))*(1.-smoothstep(.1,2.,speed))
	var to=goal+r.ahead*(lead+.27*sniff_walk)+cx*lane_side*.13*sin(t*2.)
	var quiet=1.-smoothstep(.3,2.,speed)
	if quiet>0.:
		var floor_y=clampf(floor_(to,r.pos.y),r.pos.y-.28,r.pos.y+.28)
		to.y=lerpf(to.y,floor_y+.023,quiet)
	to.y+=.075*absf(sin(t*9.))*smoothstep(3.,8.,speed)
	to=to.lerp(r.pos+cx*lane_side*.64+Vector3.UP*.14,worry)
	to=to.lerp(r.pos-r.ahead*.48+cx*lane_side*.17+Vector3.UP*(.14+.32*sin(perch*PI)),perch)
	var start=r.pos+Vector3.UP*.55
	if r.ray(start,to+Vector3.UP*.38)!=null:
		to=r.pos+cx*lane_side*.48+Vector3.UP*.46
	return to

var swing=0.
var wait=1.
var call_t=0.       # 공격 지시 쉬는 시간
var foes=[]
var spawn_t=4.
var kills=0
var boss_due=12
var boss=null
var beat=0
var bolts=[]        # [점들, 나이, 수명, 굵기, 색]
var rings=[]        # [자리, 방향, 나이, 수명, 크기, 색, 굵기]
var shots=[]        # 몬스터가 던진 먹물 [자리, 빠르기, 나이]
var zap=MeshInstance3D.new()
var lights=[]
var hurt_t=0.
var hits=0          # 이어서 때린 수
var hits_t=0.
var five=0.         # 하이파이브
var glad=0.
var wind=0.         # 때리기 직전 웅크림
var gaze=Vector2.ZERO
var pal_blink=2.
var ear=Vector3.ZERO   # 귀와 꼬리가 늦게 따라오는 정도
var ear_v=Vector3.ZERO
var evo_from=1
var puffy=0.
var frame=0.
var ult=0.          # 필살기 게이지
var fin=0.          # 필살기 장면 남은 시간
var fin_hit=false
const FIN=4.2
var road=null       # 번개 길 {rail, age}
var road_t=0.
var toss_t=0.
var mono_t=0.       # 흑백 번쩍임 쉬는 시간
var trip=0.         # 찌릿이 넘어진 시간
var trip_t=9.
var show_t=0.       # 번개깨비의 뽐내기
var step_t=0.
var sky_path=[]
var pal_flip=0.     # 주인공이 묘기를 하면 따라 돈다
var pal_hop=0.
var cut=0.          # 컷인 남은 시간
var cut_who=0
var t=0.
var chief: Variant=null      # 구역 대장
var parry_t=0.
var danger=0.       # 지금 누르면 딱 피한다
var tell_t=0.
const WEAK={"box":["stomp",2.2,.8,"밟기"],"light":["ram",2.2,.6,"박치기"],"phone":["pal",1.6,1.,"번개"],"kick":["wall",4.,.4,"벽으로"],"vend":["stomp",2.6,.4,"밟기"]}
const KIN=[["","",""],["","번개깨비 바람","번개깨비 바위"],["","천둥깨비 폭풍","천둥깨비 태산"],["","온누리깨비 하늘","온누리깨비 대지"]]
const EYES=[0.,.70,1.32,2.36,1.93]
const WAIST=[0.,.40,.95,1.45,1.1]
const HINT=3          # 온누리 진화에 필요한 딱!
var ding=0            # 천둥깨비로 성공한 딱!
var nap=0.            # 힘을 다 쓴 찌릿이 업혀 자는 시간
func title(): return NAMES[stage] if stage<2 or game.story.kin==0 else KIN[stage-1][game.story.kin]
func heavy(f): return f.k=="boss" or f.get("cap",false)

func setup(g):
	game=g
	var fish=Kit.new()
	fish.ball(Vector3.ZERO,Vector3(.106,.061,.042),"ed9b42")
	fish.tube(Vector3(-.06,0,0),Vector3(-.146,0,0),.016,.058,"bf6527",0,4)
	for d in [-1.,1.]:
		fish.ball(Vector3(.053,.012,.035*d),Vector3.ONE*.009,"442738")
		for i in 3:
			fish.tube(Vector3(-.04+.023*i,-.027,.034*d),Vector3(-.02+.023*i,.025,.034*d),.004,.004,"ac5522")
	bun=fish.node()
	bun.visible=false
	add_child(bun)
	for i in 4:
		var b=Beast.new()
		add_child(b)
		b.build("pal%d"%(i+1))
		b.visible=i==0
		pals.append(b)
	for q in [["box",3],["light",2],["phone",3],["kick",2],["vend",1],["boss",1]]:
		for i in q[1]:
			var b=Beast.new()
			add_child(b)
			b.build(q[0])
			b.visible=false
			foes.append({"o":b,"k":q[0],"on":false,"p":Vector3.ZERO,"v":Vector3.ZERO,"hp":0.,"t":0.,"yaw":0.,"dead":0.,"free":0.,"phase":0,"hit":0.,"act":0.,"cool":0.,"size":1.,"y":0.,"ramt":0.,"max":1.,"cap":false,"open":0.,"fly":0.,"alt":0.,"valt":0.,"slam_":false,"dk":0.,"dent":Vector3.FORWARD,"lit":Vector4.ZERO})
			crown(foes[-1])
	zap.mesh=ImmediateMesh.new()
	zap.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	zap.material_override=m
	zap.custom_aabb=AABB(Vector3(-500,-100,-500),Vector3(1000,400,1000))
	add_child(zap)
	pal_at=g.rider.pos+Vector3(-1.4,.8,0)

func crown(f):
	# 대장이 쓰는 먹빛 왕관
	if f.k=="boss": return
	var k=Beast.Kit.new()
	k.hard=false
	k.tube(Vector3(0,0,0),Vector3(0,.16,0),.30,.33,"ffd23f",0,10)
	for i in 5:
		var a=TAU*i/5.
		var o=Vector3(cos(a),0,sin(a))*.29
		k.tube(o+Vector3(0,.12,0),o*1.15+Vector3(0,.44,0),.10,.01,"ffd23f",0,6)
		k.ball(o*1.17+Vector3(0,.46,0),.055,"ff5a8a",0,6,5)
	var m=k.node()
	m.position=Vector3(0,{"box":1.25,"light":2.1,"phone":.62,"kick":1.75,"vend":2.25}[f.k],0)
	m.visible=false
	f.o.add_child(m)
	f.crown=m

func captain_up(k,p):
	for f in foes:
		if f.k==k and f.on and f.dead<=0.:
			f.on=false
			f.o.visible=false
	var f=wake(k,p)
	if f==null: return null
	chief=f
	f.cap=true
	f.size=1.9 if k!="phone" else 2.5
	f.max={"vend":48.,"kick":46.,"phone":40.}[k]*game.story.hard()
	f.hp=f.max
	f.crown.visible=true
	f.n=0
	f.open=0.
	f.cool=2.5
	f.dir=Vector3.FORWARD
	game.shout("대장 등장!","ff5a7a",1.8)
	game.audio.hit("roar",-3.)
	game.shake=1.
	return f

# 어떻게 때렸는지에 따라 잘 듣고 안 듣는다.
func force(f,n,how):
	var S=game.story
	if how=="pal": n*=S.pal_power()
	elif how=="ram": n*=S.BOARDS[S.board].ram
	if how in ["fin","card","clash"]: return n*(.8 if f.get("cap",false) else 1.)
	if how=="parry": return n
	if f.get("cap",false):
		if f.open>0. or f.k=="phone" and how=="stomp": return n*(1.8 if how=="stomp" else 1.2)
		if tell_t<=0.:
			tell_t=1.1
			game.pop(center(f)+Vector3(0,wide(f)*.8,0),"팅!","c8d0e8",1.3)
			game.audio.hit("clap",-12.,1.9)
		return n*.22
	if not WEAK.has(f.k): return n
	var w=WEAK[f.k]
	if how==w[0]:
		game.pop(center(f)+Vector3(0,wide(f)+.7,0),"약점!","ffe14a",1.5)
		return n*w[1]
	return n*w[2] if how=="pal" else n

func blast(o,r_,n,col,lift=false):
	rings.append([o+Vector3(0,.15,0),Vector3.UP,0.,.4,r_*1.15,col,.3])
	game.burst(o+Vector3(0,.4,0),r_*.5,Color(col))
	for f in foes:
		if f.on and f.dead<=0. and f.t>.5 and center(f).distance_to(o)<r_+wide(f):
			strike(f,n,(f.p-o)*Vector3(1,0,1),false,"card")
			if lift and f.dead<=0. and not heavy(f): f.fly=.6

func zap_at(o,f,n):
	bolts.append([jag(o,center(f),.5),0.,.2,.14,"7ff4ff"])
	game.audio.hit("zap",-12.,randf_range(1.,1.2))
	strike(f,n,(f.p-o)*Vector3(1,0,1),false,"card")

# 딱 맞춰 피하기: 맞기 직전인지 살핀다.
func threat() -> Variant:
	var R=game.rider
	var e=game.story.eye()
	var o=R.pos+Vector3(0,.7,0)
	for f in foes:
		if not f.on or f.dead>0. or f.t<.6: continue
		var c=center(f)
		var rush=WAY[f.k]=="rush" and f.act>0. and f.act<1.6 and f.get("go",false) or WAY[f.k]=="fly" and f.act>0.
		var to=o-c
		if rush and to.length()<(2.6+f.v.length()*.16)*e+wide(f) and f.v.dot(to)>0.: return [f,c]
	for s in shots:
		if s[0].distance_to(o)<3.4*e and s[1].dot(o-s[0])>0.: return [null,s[0]]
	for r in rings:
		if r.size()>7:
			var gap=Vector2(o.x-r[0].x,o.z-r[0].z).length()-r[4]*r[2]/r[3]
			if gap>-.4 and gap<3.4*e and R.state=="ground" and absf(o.y-r[0].y)<2.: return [chief if chief!=null else boss,r[0]]
	return null

func parry():
	if parry_t>0. or fin>0.: return false
	var q: Variant=threat()
	if q==null: return false
	var R=game.rider
	parry_t=.5
	hurt_t=1.
	game.slowmo=.75
	game.hero.dodge=1.
	game.hero.glad=.6
	game.shout("딱!","7ff4ff",1.9)
	game.audio.hit("ready",-5.,1.5)
	game.audio.hit("spin",-8.,1.4)
	game.burst(R.pos+Vector3(0,1,0),1.8,Color("7ff4ff"))
	for i in 2: rings.append([R.pos+Vector3(0,.9,0),(game.cam_at-R.pos).normalized(),-.06*i,.45,3.+i,"7ff4ff",.3])
	game.combo.append("딱 피하기")
	game.base+=250
	game.rest=0.
	R.spirit=minf(100.,R.spirit+20.)
	game.perfects+=1
	dinged()
	shots=shots.filter(func(s): return s[0].distance_to(R.pos)>5.)
	var f=q[0] if q[0]!=null else near(R.pos,16.)
	if f!=null:
		# 파트너가 바로 되갚는다.
		var a=pal_at+Vector3(0,.8,0)
		swing=1.
		bolts.append([jag(a,center(f),.5),0.,.3,.3,"7ff4ff"])
		if WAY[f.k]=="rush" and f.get("cap",false): stun_(f)
		strike(f,3.+stage,(center(f)-R.pos)*Vector3(1,0,1),false,"parry")
		if WAY[f.k]=="fly": f.act=0.
	return true

func dinged():
	if stage!=3: return
	ding+=1
	power+=6.
	game.audio.hit("lamp",-3.,1.+.12*ding)
	if ding==HINT: game.tell("온 동네의 빛이 모였어! 마지막 진화야!")
	elif ding<HINT: game.pop(pal_at+Vector3(0,2.8,0),"빛 %d/%d"%[ding,HINT],"fff0a0",1.5)

func stun_(f):
	f.open=3.4
	f.act=0.
	f.go=false
	f.cool=5.
	f.v=Vector3.ZERO
	game.shout("어질어질!","ffe14a",1.4)
	game.audio.hit("wall",-3.)
	game.shake=maxf(game.shake,.8)

func center(f): return f.p+Vector3(0,MID[f.k]*f.size+f.alt,0)
func wide(f): return WIDE[f.k]*f.size
func near(o,r,skip=[]):
	var best=null
	var d=r
	for f in foes:
		if f.on and f.dead<=0. and f.t>.5 and not f in skip:
			var q=center(f).distance_to(o)-wide(f)*.6
			if q<d:
				d=q
				best=f
	return best
func alive(): return foes.filter(func(f): return f.on and f.dead<=0.).size()

func fill(n):
	var was=gauge
	gauge=minf(100.,gauge+n*(1. if stage<3 else 0.))
	if was<100. and gauge>=100.:
		game.tell("%s로 진화할 수 있어!"%NAMES[stage+1])
		game.audio.hit("ready",-6.)

func evolve():
	# 달리는 중에 바로 진화한다. 처음 진화하는 모습은 이야기가 먼저 나온다.
	if fin>0. or nap>0.: return
	var last=stage==3 and ding>=HINT
	if not last and (gauge<100. or stage>=3):
		if ult>=100. and near(game.rider.pos,24.)!=null: return finisher()
		return command()
	evo_from=stage
	if stage==1: game.story.choose()
	stage+=1
	ding=0
	gauge=0.
	power=LAST[stage]*(1.+.03*(game.story.lv-1))
	dress_pals()
	wait=.3
	game.buzz(120)
	game.cinema.evolve(stage,evo_from)

func dress_pals():
	for i in [2,3,4]: pals[i].shade("hue",1. if game.story.kin==2 else 0.)

# 진화 장면이 끝나고 다시 달린다.
func landed_evo():
	glad=1.6
	game.hero.glad=1.2
	hurt_t=2.
	pal_flip=1.
	if stage==4: ult=100.
	for i in 3: rings.append([game.rider.pos,Vector3.UP,-.10*i,.6,7.+i*3.,["ffe14a","7ff4ff","ff5fa8"][i],.45])
	blast(game.rider.pos,7.,3.*stage,"ffe14a")
	game.shake=maxf(game.shake,.7)

# 단추 하나가 하는 일: 공중이면 던져 올리기, 몬스터가 있으면 공격, 없으면 번개 길
func duty():
	if nap>0.: return "쿨쿨"
	if stage==3 and ding>=HINT: return "온누리!"
	if gauge>=100. and stage<3: return "진화!"
	if ult>=100. and near(game.rider.pos,24.)!=null: return "필살!"
	if game.rider.state=="air" and toss_t<=0.: return "던져!"
	if can_play(): return "놀자!"
	if near(pal_at,REACH[stage]+8.)==null and road_t<=0.: return "번개길"
	return "공격"

func toss():
	# 합체 묘기: 파트너가 받쳐서 높이 던져 올린다.
	var R=game.rider
	toss_t=3.5
	R.pad(15.+1.5*stage)
	R.v+=R.ahead*3.
	pal_at=R.pos+Vector3(0,-.6,0)
	pal_flip=1.
	swing=.8
	glad=1.
	game.hero.shout=.8
	game.combo.append("합체 던지기")
	game.base+=200
	game.rest=0.
	game.shout("던져!","ffe14a",1.4)
	game.burst(R.pos,1.5,Color("ffe14a"))
	game.audio.hit("boing",-3.)
	game.audio.voice("pal%d"%stage,-6.)
	rings.append([R.pos,Vector3.UP,0.,.45,4.,"7ff4ff",.35])

func lay_road():
	# 합체 묘기: 파트너가 앞으로 번개 길을 그린다.
	var R=game.rider
	var f=Vector3(R.ahead.x,0,R.ahead.z).normalized()
	var x=f.cross(Vector3.UP)
	var o=R.pos+Vector3(0,.35,0)
	var pts=PackedVector3Array()
	for i in 25:
		var u=i/24.
		pts.append(o+f*u*46.+x*sin(u*TAU*1.15)*4.5*u+Vector3(0,.4+5.2*sin(u*PI*.80)+sin(u*TAU*2.)*.6,0))
	# 벽과 건물을 넘어간다.
	for pass_ in 6:
		for i in 24:
			if R.ray(pts[i],pts[i+1])!=null or R.ray(pts[i+1],pts[i])!=null:
				for j in range(maxi(1,i-3),25): pts[j].y+=1.6*clampf((j-i+4)/4.,.25,1.)
	for i in 25:
		pts[i].x=clampf(pts[i].x,-44.,44.)
		pts[i].z=clampf(pts[i].z,-77.,68.)
	var run=PackedFloat32Array([0.])
	var lo=pts[0]
	var hi=pts[0]
	for i in range(1,25):
		run.append(run[-1]+pts[i].distance_to(pts[i-1]))
		lo=lo.min(pts[i])
		hi=hi.max(pts[i])
	var rail={"pts":pts,"kind":"번개 길","run":run,"box":AABB(lo-Vector3.ONE*1.8,hi-lo+Vector3.ONE*3.6)}
	if road!=null: game.town.rails.erase(road.rail)
	road={"rail":rail,"age":0.}
	game.town.rails.append(rail)
	road_t=9.
	swing=1.
	glad=1.
	game.hero.play("cast")
	game.hero.shout=.6
	game.shout("번개 길!","7ff4ff",1.5)
	game.audio.hit("zap",-4.,.8)
	game.audio.voice("pal%d"%stage,-6.)
	game.base+=150
	R.mount(rail)

func command():
	if call_t>0. or nap>0.: return
	var todo=duty()
	if todo=="던져!": return toss()
	if todo=="놀자!": return play_with()
	if todo=="번개길": return lay_road()
	var f=near(pal_at,REACH[stage]+10.)
	game.hero.play("throw")
	game.hero.shout=.5
	if f==null:
		game.shout("찌릿?",["","7ff4ff","ffe14a","ff9ad0","fff0a0"][stage],.8)
		call_t=.8
		return
	call_t=2.6-.4*stage
	cut=.55
	cut_who=stage
	game.audio.voice("hero_go%d"%(randi()%2),-6.)
	game.shout(["","가라!","후려쳐!","천둥이다!","빛이여!"][stage],"ffe14a",1.2)
	throw_blow(f,2.4)
	game.audio.voice("pal%d"%stage,-5.)

# 마무리 필살기: 3초 동안 둘이 함께 날린다.
func finisher():
	ult=0.
	fin=FIN
	fin_hit=false
	fin_no=0
	cut=1.
	cut_who=0
	hurt_t=4.
	game.slowmo=FIN-.35
	game.hero.play("cast")
	game.hero.shout=2.6
	game.audio.voice("hero_evo",-3.)
	game.audio.hit("charge",-3.)
	game.audio.duck=3.4
	game.rider.v.y=maxf(game.rider.v.y,8.)
	game.rider.state="air"
	game.rider.spin=0.
	game.rider.cool=1.4
	game.words.clear()
	game.shout("동네 불빛, 모여라!","fff0a0",1.1)
	game.buzz(200)

func finale(real):
	if fin<=0.:
		if staged: backstage(false)
		return
	fin=maxf(0.,fin-real)
	var q=1.-fin/FIN
	if q>.28 and cut_who==0 and cut<=0.:
		cut=.55
		cut_who=stage
		game.audio.voice("pal%d"%stage,-2.)
	# 진화 단계마다 다른 배경 앞에서 힘을 모은다.
	backstage(q>.10 and q<.63,q)
	if q>.64 and not fin_hit:
		fin_hit=true
		game.impact.quake(game.rider.pos,2.)
		var P=game.rider.pos
		var mid=Vector3.ZERO
		var n=0
		for f in foes:
			if f.on and f.dead<=0. and center(f).distance_to(P)<(30. if stage<4 else 48.):
				mid+=center(f)
				n+=1
				var c=center(f)
				for i in 2: bolts.append([jag(c+Vector3(randf_range(-4,4),22,randf_range(-4,4)),f.p,1.6),0.,.30,.26,["ffffff","7ff4ff"][i]])
				strike(f,(14. if not heavy(f) else 20.)*(2. if stage==4 else 1.),(c-P)*Vector3(1,0,1),true,"fin")
		if stage==4: game.blaze=2.2
		if n>0: mid/=n
		else: mid=P
		if n>0: game.impact.crater(Vector3(mid.x,floor_(mid,mid.y)+.02,mid.z),3.2)
		for i in 4: rings.append([mid,Vector3.UP if i%2 else (game.cam_at-mid).normalized(),-.05*i,.7,10.+4.*i,["ffffff","ffe14a","7ff4ff","ff9ad0"][i],.9])
		game.burst(mid,6.,Color("ffe14a"))
		for i in 14: game.fling(mid+Vector3(randf_range(-3,3),randf_range(0,2),randf_range(-3,3)),Vector3(randf_range(-1,1),.6,randf_range(-1,1))*5.,1.1,randf_range(.7,1.5),Color("f0ecff"),0)
		game.mono=.34
		game.stop=.34
		game.audio.smash(2,"fin")
		game.audio.hit("glass",-7.)
		game.shake=1.8
		game.kick=1.
		game.audio.hit("final",0.)
		game.audio.hit("thunder",-3.)
		game.combo.append("번개동 합체 필살" if stage<4 else "온 동네 불 켜기")
		game.base+=3000
		game.rest=0.
		game.crowd.cheer()
		high_five()

var fin_no=0
var staged=false
var duo=preload("res://duo.gd").new()
const SAY_FIN=["","찌릿찌릿 회전 박치기!","도깨비 방망이 홈런!","천둥 북 연타!","온 동네 불 켜기!"]
func backstage(on,q=0.):
	if on:
		var B=game.cinema.backdrop
		B.position=game.cam_at
		var m=B.material_override
		var c=[[],["0f4a6a","2ad0e0","ffe14a"],["6a1a3a","ff7a3a","ffe14a"],["16246a","2f5cc8","ff9ad0"],["141a4a","7ff4ff","ffdf7a"]][stage]
		if game.story.kin==2 and stage==3: c=["5a1a20","e0502a","ffd23f"]
		m.set_shader_parameter("mode",[0,1,5,2,3][stage])
		m.set_shader_parameter("k",q*1.6)
		m.set_shader_parameter("asp",game.hud.size.x/maxf(1.,game.hud.size.y))
		for i in 3:
			var v=Color(c[i])
			m.set_shader_parameter(["a","b","c"][i],Vector3(v.r,v.g,v.b))
	if on==staged: return
	staged=on
	if on: duo.start(game)
	else:
		pal_at=game.rider.pos+duo.S.x*1.5
		game.hero.prev=null
		for r in game.hero.ribbons: r.fresh=true
		game.hero.board.transform=Transform3D.IDENTITY
		game.hero.board.visible=true
	game.cinema.backdrop.visible=on
	for o in [game.town,game.crowd,game.props,game.fires,game.sky,game.base_,game.story,game.shade]: o.visible=not on
	if on:
		for f in foes: f.o.visible=false
	else:
		for f in foes: f.o.visible=f.on

# ---------- 세 박자로 때리기
# 0 왼손 1 오른손 2 띄우기 3 쫓아가 치기 4 내려찍기
const TIMES=[.60,.60,.75,.75,1.7]
const HIT_AT=.17     # 웅크린 뒤 닿을 때까지
const BACK_AT=.46
var blow={}
var chain=0
var chain_t=0.
var chain_f=null

func throw_blow(f,mul=1.):
	if chain_t<=0. or chain_f!=f or not f.on or f.dead>0.: chain=0
	chain_f=f
	var m=chain%5
	if heavy(f): m=[0,1,0,1,4][m]
	elif m==3 and f.alt<.3: m=1
	blow={"f":f,"mul":mul*TIMES[m],"t":0.,"hit":false,"m":m,"from":pal_at}
	chain+=1
	chain_t=2.4
	var last=m==4
	game.audio.hit("suck" if last else "swing0",-9. if last else -13.,1. if last else randf_range(.9,1.15))
	return .02 if chain%5!=0 else WAIT[stage]

# 뻗는 동안의 자리와 몸. 돌려주는 값: [자리, 기울기, 비틀기, 늘어남]
func blowing(dt,home):
	chain_t-=dt
	if blow.is_empty(): return null
	var b=blow
	b.t+=dt
	var f=b.f
	if not b.hit and (not f.on or f.dead>0.):
		blow={}
		return null
	var c=center(f) if not b.hit else b.c
	var d=(c-home)*Vector3(1,0,1)
	d=d.normalized() if d.length()>.05 else game.rider.ahead
	var reach=wide(f)*.75+[0.,.50,.85,1.05,.8][stage]
	var to=c-d*reach-Vector3(0,WAIST[stage]*[.8,.8,.9,.7,.3][b.m],0)
	to.y=maxf(to.y,f.p.y+.02) if b.m<2 else to.y
	if b.m==4: to.y+=.5
	if not b.hit and b.t>=HIT_AT:
		b.hit=true
		b.c=c
		b.to=to
		b.home=home
		# 지나온 자리에 번개 자국이 남는다.
		var a=home+Vector3(0,WAIST[stage]*.8,0)
		if a.distance_to(c)>2.5: bolts.append([jag(a,c,.18),0.,.16,[0.,.16,.24,.3,.3][stage],["","7ff4ff","ffe14a","ff9ad0","fff0a0"][stage]])
		land_blow(f,b.mul,b.m,d)
	var k=b.t
	if b.t>BACK_AT: 
		blow={}
		return null
	if k<HIT_AT-.05:
		var w=smoothstep(0.,HIT_AT-.05,k)
		return [home-d*.38*w-Vector3(0,.06*w,0),-.38*w,[-1.,1.,.3,-.6,0.][b.m]*.55*w,1.-.16*w]
	if not b.hit:
		var w=smoothstep(HIT_AT-.05,HIT_AT,k)
		return [home.lerp(to,w*w),.35*w,[1.,-1.,0.,.6,0.][b.m]*.5*w,1.+.55*sin(w*PI*.5)]
	var w=smoothstep(HIT_AT+.09,BACK_AT,k)
	var held=1.-w
	return [b.to.lerp(home,w)+Vector3(0,.5*sin(w*PI),0),[.30,.30,-.55,.5,.95][b.m]*held,[1.,-1.,-.2,.7,0.][b.m]*.62*held,1.+.12*held]

func land_blow(f,mul,m,d):
	attack(f,mul)
	var c=center(f)
	var toward=(game.cam_at-c).normalized()
	var x=toward.cross(Vector3.UP).normalized()
	var col=["","7ff4ff","ffd23f","ff9ad0","fff0a0"][stage]
	var big=1.+.35*(stage-1)
	match m:
		0: game.impact.slash(c,(x+Vector3.UP*.5).normalized(),(Vector3.UP-x*.5).normalized(),wide(f)*1.25*big,col,1.)
		1: game.impact.slash(c,(-x+Vector3.UP*.5).normalized(),(Vector3.UP+x*.5).normalized(),wide(f)*1.25*big,col,1.)
		2:
			game.impact.slash(c,Vector3.UP,x,wide(f)*1.35*big,col,1.)
			lift_(f,9.4)
			game.push_cam=Vector3.UP*.35
		3:
			game.impact.slash(c,x,Vector3.UP,wide(f)*1.35*big,col,-1.)
			if f.alt>0.: f.valt=maxf(f.valt,4.6)
		4:
			game.impact.slash(c,Vector3.DOWN,x,wide(f)*1.6*big,"ffffff",1.)
			slam_(f)
			game.push_cam=Vector3.DOWN*.45

# 공중에 띄우기와 땅에 내리꽂기
func lift_(f,v):
	if heavy(f) or f.dead>0.: return false
	f.alt=maxf(f.alt,.05)
	f.valt=v
	f.fly=0.
	f.v*=.15
	return true

func slam_(f):
	if f.dead>0.:
		f.v=Vector3(f.v.x*.1,-26.,f.v.z*.1)
		f.slam_=true
	elif heavy(f):
		game.impact.crater(Vector3(f.p.x,f.y,f.p.z),1.5*f.size)
		game.audio.hit("crunch",-5.)
	elif f.alt>.25 or WAY[f.k]=="fly":
		f.alt=maxf(f.alt,.3)
		f.valt=-28.
		f.slam_=true
		f.v*=.1
	else:
		f.alt=0.
		f.valt=0.
		ground_(f,1.)

func ground_(f,s):
	f.slam_=false
	var o=Vector3(f.p.x,f.y,f.p.z)
	game.impact.crater(o,s*(1.+.2*f.size))
	rings.append([o+Vector3(0,.12,0),Vector3.UP,0.,.38,3.6*s,"ffffff",.3])
	game.audio.hit("crunch",-6.,randf_range(.9,1.08))
	game.audio.hit("thud",-3.,.9)
	game.stop=maxf(game.stop,.07)
	game.shake=maxf(game.shake,.75)
	game.buzz(35)
	for g in foes:
		if g!=f and g.on and g.dead<=0. and g.t>.6 and center(g).distance_to(o)<2.6*s+wide(g): strike(g,1.5,(g.p-o)*Vector3(1,0,1),false,"clash")

# 솔이가 보드로 직접 때리기
var swat_t=0.
func upper():
	# 몬스터 바로 옆에서 뛰어오르면 함께 띄운다.
	if swat_t>0. or fin>0.: return
	var f=near(game.rider.pos+Vector3(0,.6,0),2.3)
	if f==null or f.dead>0.: return
	swat_t=.5
	hurt_t=maxf(hurt_t,.5)
	strike(f,1.6,(f.p-game.rider.pos)*Vector3(.2,0,.2)+game.rider.ahead*.2,true,"board")
	if lift_(f,10.):
		game.shout("띄우기!","ffe14a",1.4)
		game.combo.append("올려치기")
	var c=center(f)
	game.impact.slash(c,Vector3.UP,(game.cam_at-c).normalized().cross(Vector3.UP).normalized(),wide(f)*1.5,"ff5fa8",1.)

func swat(f,dir):
	# 묘기로 도는 판에 맞는다.
	swat_t=.32
	f.ramt=.3
	hurt_t=maxf(hurt_t,.45)
	strike(f,2.6,dir,true,"board")
	var c=center(f)
	var x=(game.cam_at-c).normalized().cross(Vector3.UP).normalized()
	game.impact.slash(c,x,(game.cam_at-c).normalized()*.5+Vector3.UP*.2,wide(f)*1.7,"ff5fa8",1. if beat%2 else -1.)
	game.shout("판때기!","ff5fa8",1.4)
	game.combo.append("보드 치기")
	game.rest=0.
	fill(4.)
	if f.dead<=0.: f.alt=maxf(f.alt,.05); f.valt=maxf(f.valt,3.6)
	game.rider.v.y=maxf(game.rider.v.y,3.4)

func attack(f,mul=1.):
	swing=1.
	if mul>1. or heavy(f) or beat%4==0:
		accent=.24
		var p=center(f)
		var axis=Vector3(cos(game.yaw),.52,-sin(game.yaw)).normalized()
		for i in [-1.,1.]:
			var edge=axis*i
			bolts.append([[p-edge*.16,p+edge*.55+Vector3.UP*.18,p+edge*1.38],0.,.145,.086,"fff3b8"])
	beat+=1
	var a=pals[stage].position+Vector3(0,[0.,.6,1.2,1.9,1.5][stage],0)
	var list=[f]
	var n=[0,1,2,3,5][stage]+(1 if mul>1. else 0)+int(ceil(game.story.has(5)))+(1 if game.story.kin==1 and stage>1 else 0)
	for i in n-1:
		var g=near(center(f),9.,list)
		if g!=null: list.append(g)
	for g in list:
		var c=center(g)
		if stage>=3:
			bolts.append([jag(c+Vector3(randf_range(-3,3),17,randf_range(-3,3)),g.p,1.5),0.,.26,.4,"ffffff"])
			rings.append([g.p+Vector3(0,.12,0),Vector3.UP,0.,.4,3.6,"7ff4ff",.3])
		if stage>1:
			var mid=a.lerp(c,randf_range(.35,.65))
			bolts.append([jag(mid,mid+Vector3(randf_range(-2,2),randf_range(-.5,1.5),randf_range(-2,2)),.3),0.,.14,.07,"ffffff"])
		bolts.append([jag(a,c,.55),0.,.2,[0.,.13,.2,.24,.30][stage],["","7ff4ff","ffe14a","ff9ad0","fff0a0"][stage]])
		a=c
		strike(g,HURT[stage]*mul,(c-pal_at)*Vector3(1,0,1))
		if game.story.kin==2 and stage>1 and g==f:
			rings.append([g.p+Vector3(0,.12,0),Vector3.UP,0.,.35,4.4,"ffb04a",.4])
			game.shake=maxf(game.shake,.35)
	lights.append([pal_at+Vector3(0,1,0),9.,"9ff2ff",0.,.25])
	game.audio.hit(["","zap","zap","thunder","thunder"][stage],[0.,-9.,-7.,-6.,-7.][stage],randf_range(.92,1.1)*(1.12-.1*stage))

func strike(f,n,dir,ram=false,how=""):
	if not f.on or f.dead>0.: return
	if how=="": how="ram" if ram else "pal"
	n=force(f,n,how)
	f.hp-=n
	f.hit=1.
	hits+=1
	hits_t=2.4
	var c=center(f)
	var soft=.22 if f.alt>.2 or how=="board" and dir.length()<.5 else 1.   # 띄워 놓고 때릴 때는 멀리 밀지 않는다
	dir=dir.normalized() if dir.length()>.01 else Vector3.FORWARD
	f.dent=dir
	f.dk=1.
	# 0 톡, 1 쾅, 2 마지막 한 방
	var tier=2 if f.hp<=0. and (ram or n>=4. or (heavy(f) or f.k in ["vend","kick"])) else (1 if ram or n>=2. or f.hp<=0. else 0)
	if tier>0 and ink_hit<=0. and mono_t<=0.:
		ink_at=c
		ink_hit=.175 if tier==2 else .115
	if fin<=0.: ult=minf(100.,ult+minf(n,8.)*2.+(6. if f.hp<=0. else 0.))
	if not heavy(f):
		f.v+=dir*[3.5,13.,18.][tier]*soft
		if tier>0 and f.hp>0. and soft>=1.:
			f.fly=.55
			f.v.y=5. if WAY[f.k]=="fly" else 0.
	game.audio.smash(tier,how)
	if tier==0:
		game.stop=maxf(game.stop,.035)
		game.shake=maxf(game.shake,.22)
	elif tier==1:
		game.stop=maxf(game.stop,.085)
		game.push_cam=dir*.55
		game.kick=maxf(game.kick,.45)
		game.shake=maxf(game.shake,.45)
	elif mono_t<=0. or heavy(f):
		mono_t=1.6
		game.mono=.17
		game.stop=maxf(game.stop,.20)
		if fin<=0. and (f.hp<=0. or heavy(f) and n>=6.): game.impact.close(c,f.hp<=0. and heavy(f))
		game.push_cam=dir*.9
		game.kick=1.
		game.shake=maxf(game.shake,1.)
	game.pop(c+Vector3(randf_range(-.4,.4),wide(f)*.6,0),"%d"%int(ceil(n*10.+randf()*3.)),"ffe14a" if not ram else "ff7a5a",1.+minf(1.,.12*n))
	game.stars(c,5+mini(12,int(n*2)),dir)
	game.burst(c+(game.cam_at-c).normalized()*wide(f)*.8,1.1+.45*minf(n,6.),Color("ffffff") if not ram else Color("ffd0a0"))
	rings.append([c,(game.cam_at-c).normalized(),0.,.24,1.3+minf(n,7.)*.5,"ffffff",.3])
	lights.append([c,7.,"ffe9a0",0.,.2])
	if f.hp<=0.: down_(f,dir,ram)

func down_(f,dir,ram):
	f.dead=.001
	f.p.y+=f.alt
	f.alt=0.
	f.valt=0.
	f.v=dir*(21. if ram else 13.)+Vector3.UP*(6.5 if ram else 6.)
	f.pin=0.
	f.hitlist=[]
	game.crowd.thank(f.p)
	kills+=1
	f.free=0.
	glad=1.2
	game.hero.glad=.8
	var big=heavy(f)
	game.story.killed(f)
	fill(GAIN[f.k])
	game.base+=PRIZE[f.k] if not f.cap else 3000
	game.combo.append(("왕" if f.cap else "")+NAME[f.k]+(" 박치기" if ram else " 격파"))
	game.rest=0.
	game.rider.spirit=minf(100.,game.rider.spirit+18.)
	game.shout(["쾅!","펑!","빠악!"][randi()%3] if not big else "콰과광!","ffe14a" if not ram else "ff7a5a",1.3 if not big else 2.2)
	game.stop=maxf(game.stop,.11 if not big else .34)
	game.shake=maxf(game.shake,.6 if not big else 1.6)
	game.audio.hit("bam",-4.,randf_range(.92,1.08))
	game.audio.voice("die_"+f.k,-6.)
	game.buzz(40 if not big else 300)
	rings.append([center(f),Vector3.UP,0.,.45,4.5 if not big else 16.,"ff9ad0",.4])
	if big:
		if f.cap:
			f.crown.visible=false
			chief=null
			game.slowmo=1.2
			return
		boss=null
		boss_due=kills+16
		game.slowmo=1.2
		if game.timed: game.tell("먹통대왕을 물리쳤다! 대단해!")
		else: game.story.finished()
		game.crowd.cheer()
		game.crowd.cheer()
		high_five()

func clean(f,v):
	f.o.shade("clean",v)

func high_five():
	if five<=0.: five=1.2

func wake(k,p):
	for f in foes:
		if f.k==k and not f.on:
			f.on=true
			f.p=p
			f.y=p.y
			f.v=Vector3.ZERO
			f.max=HP[k]*(1. if game.timed else game.story.hard())
			f.hp=f.max
			f.cap=false
			f.size=1.
			f.open=0.
			f.go=false
			if f.has("crown"): f.crown.visible=false
			f.t=0.
			f.dead=0.
			f.hit=0.
			f.act=0.
			f.cool=1.5
			f.yaw=randf()*TAU
			f.o.visible=true
			game.audio.voice("cry_"+k,-13.) if k!="boss" else null
			f.o.shade("flash",0.)
			f.o.shade("stain",.66)
			clean(f,0.)
			f.phase=0
			f.fly=0.
			f.pin=0.
			f.alt=0.
			f.valt=0.
			f.slam_=false
			f.dk=0.
			f.hitlist=[]
			f.seen=false
			f.o.rotation=Vector3.ZERO
			game.ink(p+Vector3(0,.4,0),1.8 if k!="boss" else 6.)
			game.puff(p+Vector3(0,.3,0),8 if k!="boss" else 30,Color("6a4ac0"),3. if k!="boss" else 8.,.5)
			rings.append([p+Vector3(0,.1,0),Vector3.UP,0.,.6,3. if k!="boss" else 10.,"b08aff",.35])
			return f
	return null

func lair(p): return Vector3(16,0,30) if p.y<7. else Vector3(16,12,-56)
func spawns(dt):
	spawn_t-=dt
	var p=game.rider.pos
	var S=game.story
	if boss==null and (S.final and S.later<=0. or game.timed and kills>=boss_due) and spawn_t<1.:
		var o=lair(p)
		if o.distance_to(p)>7.:
			boss=wake("boss",o)
			spawn_t=6.
			game.tell("먹통대왕이 나타났다!")
			game.shout("크아앙!","ff5a7a",1.8)
			game.audio.hit("roar",-4.)
			game.shake=1.
			return
	if spawn_t>0. or alive()>=(5 if boss==null and chief==null else 3): return
	# 물든 구역과 한 판 놀이에서는 자주, 되찾은 동네에서는 드물게 나온다.
	var busy=game.timed or S.here>=0 and not S.zones[S.here].free
	if S.rest>0. and not game.timed and S.call==null:
		spawn_t=3.
		return
	spawn_t=randf_range(1.4,2.8) if busy else randf_range(3.,5.5)
	var zone=S.here if busy and not game.timed else -1
	var spots=game.town.dens.filter(func(q):
		var d=q.distance_to(p)
		return d>8. and d<44. and near(q,3.)==null and (zone<0 or S.zone_at(q)==zone))
	if spots.is_empty(): return
	spots.sort_custom(func(a,b): return a.distance_to(p)<b.distance_to(p))
	var q=spots[randi()%mini(4,spots.size())]+Vector3(randf_range(-2,2),0,randf_range(-2,2))
	var r=randf()
	var k="box" if r<.30 else ("light" if r<.52 or S.xp+S.lv*100<120. else ("phone" if r<.76 or S.xp+S.lv*100<140. else ("kick" if r<.91 or S.xp+S.lv*100<190. else "vend")))
	wake(k,q)

func floor_(p,y):
	var h=game.rider.ray(p+Vector3(0,2.2,0),p-Vector3(0,5,0))
	return h.position.y if h!=null and h.normal.y>.6 else y

func hurt_rider(from):
	if hurt_t>0. or game.mode!="play": return
	guard=.85
	recoil=.39
	hurt_t=1.6
	game.rider.knock(game.rider.pos-from)

func foe(f,dt,i):
	var o=f.o
	var R=game.rider
	f.t+=dt
	f.cool-=dt
	f.ramt-=dt
	f.hit=maxf(0.,f.hit-dt*6.)
	o.shade("fracture",Vector2(clampf(1.-f.hp/f.max,0.,1.),f.hit))
	o.shade("flash",f.hit*.7)
	if f.lit!=game.crowd.light:
		f.lit=game.crowd.light
		o.shade("wash",Vector3(f.lit.x,f.lit.y,f.lit.z))
		o.shade("lamp",f.lit.w)
	if f.dead>0.: return freed(f,dt)
	var d=R.pos-f.p
	var flat=Vector3(d.x,0,d.z)
	var l=flat.length()
	if d.length()>(62. if not f.cap else 48.) and f.k!="boss":
		f.on=false
		o.visible=false
		return
	if f.k=="boss":
		# 멀리 달아나면 땅속으로 스며 가까운 넓은 곳으로 따라온다.
		f.away=f.get("away",0.)+dt if d.length()>30. or absf(d.y)>7. else 0.
		var o2=lair(R.pos)
		if f.away>5. and o2.distance_to(f.p)>6. and o2.distance_to(R.pos)>6. and R.state=="ground":
			f.away=0.
			f.p=o2
			f.y=o2.y
			f.t=0.
			game.shout("크아앙!","ff5a7a",1.5)
			game.audio.hit("roar",-6.)
			rings.append([o2+Vector3(0,.1,0),Vector3.UP,0.,.6,10.,"b08aff",.35])
	# 처음 알아보면 펄쩍 놀란다.
	f.open=maxf(0.,f.open-dt)
	if f.t>.6 and not f.get("seen",false) and d.length()<17. and not heavy(f):
		f.seen=true
		f.jolt=1.
		game.pop(center(f)+Vector3(0,wide(f)+.5,0),"!","ff5a5a",1.7)
	f.jolt=maxf(0.,f.get("jolt",0.)-dt*2.4)
	var born=smoothstep(0.,.6,f.t)
	f.yaw=lerp_angle(f.yaw,atan2(d.x,d.z),1.-exp(-dt*4.))
	var way=WAY[f.k]
	var ph=f.t*({"box":5.6,"light":4.6,"phone":11.,"kick":9.,"vend":3.8,"boss":2.2}[f.k])
	var goal=Vector3.ZERO
	var chase=l<20. and absf(d.y)<6.
	match way if not f.cap else "cap":
		"hop":
			if chase: goal=flat.normalized()*(3.2 if f.k!="vend" else 2.)*maxf(0.,sin(ph))
		"fly":
			var a=f.t*.7+i
			var to=R.pos+Vector3(cos(a)*4.5,2.2+sin(f.t*2.)*.5,sin(a)*4.5)-f.p
			goal=to.limit_length(6.) if d.length()<26. else Vector3(cos(a)*2.,sin(f.t)*.4,sin(a)*2.)
			if f.cool<=0. and l<9.:
				f.act=1.
				f.cool=4.
				f.v+=(R.pos+Vector3(0,.6,0)-f.p).normalized()*11.
			f.act=maxf(0.,f.act-dt)
			if f.act>0.: goal=f.v
		"rush":
			f.act-=dt
			if f.cool<=0. and chase and l>3.:
				f.act=1.5
				f.cool=5.
				f.dir=flat.normalized()
				game.pop(center(f)+Vector3(0,1.4,0),"!","ff5a5a",2.2)
			if f.act>0.: goal=f.dir*(11. if f.act<1. else -1.)
			elif chase: goal=flat.normalized().rotated(Vector3.UP,1.2)*1.6
		"king":
			if chase and l>6.: goal=flat.normalized()*1.6
			f.act-=dt
			if f.cool<=0. and d.length()<30.:
				f.cool=2.7
				f.n=f.get("n",0)+1
				if int(f.n)%3==0: for j in 5: throw(center(f)+Vector3(0,1.2,0),R.pos+R.v*.55+Vector3((j-2)*2.6,0,randf_range(-1,1)))
				else: f.act=.75
				f.slam=int(f.n)%3!=0
			if f.act<.0 and f.get("slam",false):
				f.slam=false
				rings.append([f.p+Vector3(0,.25,0),Vector3.UP,0.,1.5,24.,"ff5a7a",.9,true])
				game.shake=maxf(game.shake,1.*clampf(1.-l/30.,0.,1.))
				game.audio.hit("land",-2.,.55)
				game.puff(f.p,18,Color("b8b0c8"),7.,.4)
	if f.cap: goal=lead(f,dt,d,flat,l)
	if f.k=="kick" and not f.cap: f.go=f.act>0. and f.act<1.
	if f.t<.6 or f.alt>.1: goal=Vector3.ZERO
	if f.alt>0. or f.valt>0.:
		# 떠 있을 때는 꼭대기에서 잠깐 머문다.
		f.valt-=(8. if absf(f.valt)<3.4 else 19.)*dt
		f.alt+=f.valt*dt
		f.v*=exp(-dt*3.)
		if f.alt<=0.:
			f.alt=0.
			if f.slam_:
				f.valt=5.2
				ground_(f,1.)
			else:
				f.valt=0.
				game.puff(Vector3(f.p.x,f.y+.1,f.p.z),6,Color("d8d0c8"),2.4,.3)
				game.audio.hit("thud",-12.,1.3)
	f.fly=maxf(0.,f.get("fly",0.)-dt)
	if f.fly>0.:
		if crash(f,dt):
			f.fly=0.
			f.t=maxf(f.t,.7)
			strike(f,1.5,Vector3.UP,false,"wall")
			if f.dead>0.: return
			f.cool=1.6
			f.v=Vector3(sin(f.face),0,cos(f.face))*7.5
			f.alt=maxf(f.alt,.05)
			f.valt=5.2
		f.v*=exp(-dt*2.2)
	elif f.cap and f.k=="phone": f.v=f.v.lerp(goal,1.-exp(-dt*6.))
	else: f.v=f.v.lerp(goal,1.-exp(-dt*(4. if way!="rush" else 5.)))
	var was=f.p
	f.p+=f.v*dt
	if way!="fly":
		f.p.x=clampf(f.p.x,-44.,44.)
		var h=floor_(f.p,f.y)
		if absf(h-f.y)>1.3: f.p=Vector3(was.x,f.y,was.z)
		else: f.y=h
		f.p.y=lerpf(f.p.y,f.y,1.-exp(-dt*14.))
	else: f.p.y=clampf(f.p.y,-2.,maxf(f.y+11.,R.pos.y+9.))
	# 모습
	o.position=f.p+Vector3(0,f.alt,0)
	o.rotation=Vector3(0,f.yaw+f.fly*14.,-.5*f.fly)
	if f.alt>0. and not f.slam_: o.rotation.x=-.9*smoothstep(0.,1.,f.alt)+.25*sin(f.t*9.)
	if f.slam_: o.rotation.x=1.5
	var sq=1.+f.hit*.3
	var Z=Vector3.ZERO
	var jo=sin(f.jolt*PI)
	sq-=.22*jo-.30*maxf(0.,sin(f.jolt*PI*2.))*float(f.jolt<.5)
	o.position.y+=.8*jo*float(way!="fly")
	o.scale=Vector3(sq,2.-sq,sq)*maxf(.02,born)*f.size
	match f.k:
		"box","light","vend":
			var h=maxf(0.,sin(ph))*float(chase)
			var q=sin(ph)*(.10 if f.k!="vend" else .05)
			o.position.y+=h*(.6 if f.k!="vend" else .3)
			o.put(0,Vector3(0,h*.08,0),Vector3(-.10*h,0,sin(ph*.5)*.09),Vector3(1.-q*.5,1.+q,1.-q*.5))
			var chomp=absf(sin(f.t*(6.5 if l<7. else 2.2)))
			if f.k=="box":
				o.put(1,Vector3(0,.04+h*.08+.05*chomp,0),Vector3(-.25-.55*chomp,0,sin(ph*.5)*.09))
				o.put(4,Vector3.ZERO,Vector3.ZERO,Vector3(1.+q*-.8,1.+q,1.-q*.8))
				o.put(5,Vector3(0,h*.08,0),Vector3(.12*sin(f.t*5.),.2*sin(f.t*3.1),0))
			elif f.k=="light":
				o.put(1,Vector3(sin(f.t*2.)*.06,h*.14,0),Vector3(.12*chomp-.08,sin(f.t*1.6)*.25,sin(ph*.5)*.16))
				o.put(4,Vector3.ZERO,Vector3.ZERO,Vector3(1.-q*.9,1.+q,1.-q*.9))
			else:
				o.put(1,Vector3(0,-.06*chomp,.0),Vector3(.25*chomp,0,0))
				o.put(4,Vector3.ZERO,Vector3.ZERO,Vector3(1.-q,1.+q,1.-q))
			for j in 2: o.put(2+j,Vector3(0,.25+h*.4+sin(ph+j*2.)*.12,0),Vector3(-h*1.2,0,0))
		"phone":
			o.rotation.x=clampf(-f.v.y*.06,-.6,.6)+.12
			o.rotation.z=sin(f.t*2.)*.2
			for j in 2: o.put(1+j,Z,Vector3(0,sin(ph+.8)*.2*(1. if j else -1.),sin(ph)*(.8 if j else -.8)))
			o.put(3,Z,Vector3(.35*sin(f.t*4.),0,.5*sin(f.t*3.1)))
			o.put(4,Z,Vector3(.15*sin(ph*.5),0,0))
		"kick":
			var go=f.v.length()
			var rear=float(f.act>1.)
			f.rear=lerpf(f.get("rear",0.),rear,1.-exp(-dt*9.))
			o.rotation.x=-.42*f.rear
			o.position.y+=.25*f.rear+absf(sin(ph*.7))*.05*minf(1.,go)
			o.rotation.z=sin(ph*.5)*.07
			for j in 2: o.put(1+j,Vector3(0,.10*sin(ph*.6+j*3.)+.35*f.rear,.15*float(f.act>0.)),Vector3(-.7*f.rear-.25*sin(ph*.6+j*3.),0,0))
			for j in 2: o.put(3+j,Z,Vector3(f.t*go*3.,0,0))
			o.put(5,Vector3(0,.03*sin(ph),0),Vector3(-.12*f.rear,0,0),Vector3(1.+.04*sin(ph),1.+.05*sin(ph+1.),1.))
		"boss":
			var up=clampf(f.act*2.4,0.,1.) if f.get("slam",false) else 0.
			var hurt_=1.-f.hp/f.max
			# 체력이 줄 때마다 화면이 깨지고 가시가 돋는다.
			var want=0 if hurt_<.34 else (1 if hurt_<.68 else 2)
			if want>f.phase:
				f.phase=want
				game.shout("콰직!" if want==1 else "크아아!","ff5a7a",1.9)
				game.audio.hit("roar",-5.,1.1+.15*want)
				game.audio.hit("stage",-4.)
				game.stop=maxf(game.stop,.14)
				game.shake=1.2
				game.ink(center(f)+Vector3(0,.6,0),7.)
				rings.append([center(f),(game.cam_at-center(f)).normalized(),0.,.6,8.,"ff5a7a",.8])
			f.g1=lerpf(f.get("g1",0.),float(f.phase>0),1.-exp(-dt*6.))
			f.g2=lerpf(f.get("g2",0.),float(f.phase>1),1.-exp(-dt*6.))
			var jit=Vector3(randf_range(-.03,.03),randf_range(-.03,.03),0)*(f.g1+f.g2)
			var B=Vector3(1.+sin(ph)*.03-up*.08,1.-sin(ph)*.03+up*.12,1.+sin(ph)*.03)
			o.put(0,Z,Vector3(-.1*up,0,sin(ph)*.03),B)
			var fm=Vector3(0,up*.3-sin(ph)*.05,0)+jit
			var fr=Vector3(-.2*up,sin(f.t)*.1,sin(f.t*1.3)*.05+.10*f.g2)
			var F=Basis.from_euler(fr)
			o.put(1,fm,fr)
			for j in [6,7,8,10]:
				var off=o.rest[j]-o.rest[1]
				var size_=[0.,0.,0.,0.,0.,0.,f.g1,1.-f.g2,1.-f.g2,0.,f.g2*(1.+.08*sin(f.t*9.))][j]
				var lid=1. if fmod(f.t,3.1)>.14 else .1
				o.put(j,fm+F*off-off,fr,Vector3(size_,size_*(lid if j!=6 else 1.),size_)+Vector3.ONE*.001)
			o.put(5,Z,Vector3(0,sin(f.t)*.06,0),B*maxf(.001,f.g1))
			o.put(9,Z,Vector3(0,-sin(f.t*1.4)*.08,0),B*maxf(.001,f.g2*(1.+.05*sin(f.t*12.))))
			for j in 2: o.put(2+j,Vector3(0,up*2.8+sin(ph+j*2.)*.18,up*.3),Vector3(-1.2*up,0,0))
			o.put(4,Vector3(0,up*.4+sin(ph+1.)*.09,0),Vector3(0,f.t*.3,sin(f.t*2.)*.05+.22*f.g2))
	# 맞은 쪽으로 찌그러지며 뒤로 젖혀지고, 멈춘 동안 부르르 떤다.
	f.dk=maxf(0.,f.dk-dt*2.6)
	if f.dk>0.:
		var s=f.dk*f.dk*cos((1.-f.dk)*13.)*(1. if not heavy(f) else .35)
		var n_=f.dent
		var tilt=Basis(Vector3.UP.cross(n_).normalized(),.62*s)
		var S=Basis(Vector3(1.+.16*s,0,0),Vector3(0,1.+.20*s,0),Vector3(0,0,1.+.16*s))
		for a_ in 3: for b_ in 3: S[a_][b_]-=n_[a_]*n_[b_]*.52*s
		o.basis=S*tilt*o.basis
		if game.stop>0.: o.position+=Vector3(randf_range(-1,1),randf_range(-.4,.4),randf_range(-1,1))*(.09 if not heavy(f) else .06)
	# 부딪힘
	if game.mode!="play" or f.t<.6: return
	var c=center(f)
	var gap=(R.pos+R.up*.7).distance_to(c)
	var sp=R.v.length()
	if gap<wide(f)+(.75 if R.spin<=0. or R.state!="air" else 1.25) and f.ramt<=0.:
		var dir=R.v if sp>1. else -d
		if R.state=="air" and R.spin>0. and swat_t<=0. and fin<=0.: swat(f,dir)
		elif hurt_t>0. and parry_t>-.6: pass
		elif R.boost>0. or sp>15. and not heavy(f):
			f.ramt=.45
			strike(f,5. if R.boost>0. else 3.,dir,true)
			game.stop=maxf(game.stop,.11 if R.boost>0. else .07)
			game.shake=maxf(game.shake,.7)
			game.kick=1.
			game.buzz(50)
			game.audio.hit("bam",-3.,1.15)
			fill(5.)
			game.shout("박치기!" if R.boost>0. else "퍽!","ff7a5a",1.4)
			if heavy(f): R.v=-R.v*.4+Vector3.UP*5.; R.state="air"; R.free=.3; R.cool=.3; R.boost=0.
		elif R.state=="air" and R.v.y<-1. and R.pos.y>c.y-.1:
			f.ramt=.4
			var up_=f.alt>.3
			strike(f,3. if not up_ else 4.5,Vector3(R.v.x,0,R.v.z)*.3,true,"stomp")
			if up_:
				slam_(f)
				game.combo.append("내려찍기")
			R.bounce(13.)
			game.story.stomped(f.p)
			game.stop=maxf(game.stop,.08)
			game.shout("콩!" if not up_ else "내려찍기!","ffe14a",1.3 if not up_ else 1.7)
			game.audio.hit("bam",-5.,1.3)
			fill(5.)
		elif way!="hop" or sp<9.: hurt_rider(f.p)
		else:
			f.ramt=.4
			strike(f,1.,dir,true)

# 구역 대장의 움직임. 저마다 틈이 생기는 때가 다르다.
func lead(f,dt,d,flat,l):
	var R=game.rider
	var goal=Vector3.ZERO
	f.act=maxf(0.,f.act-dt) if f.k!="kick" else f.act
	if f.open>0.:
		if randf()<dt*6.: game.spark(center(f)+Vector3(randf_range(-1,1),wide(f)*.8,randf_range(-1,1)),1,Color("ffe14a"))
		if f.k=="phone": goal=Vector3(0,(f.y+.9-f.p.y)*5.,0)
		return goal
	match f.k:
		"vend":
			if l>7. and l<30.: goal=flat.normalized()*2.6
			if f.cool<=0. and d.length()<32.:
				f.n+=1
				f.cool=1.7
				if f.n>=4:
					f.n=0
					f.open=4.
					f.cool=5.2
					game.shout("헥헥...","9af07a",1.4)
					game.tell("지금이야! 입이 벌어졌어!")
				else:
					var side=flat.normalized().cross(Vector3.UP)
					for j in 3+mini(3,game.story.round_): throw(center(f)+Vector3(0,.8,0),R.pos+R.v*.6+side*(j-(2+mini(3,game.story.round_))*.5)*2.3)
					game.audio.hit("cans",-6.)
					f.jolt=1.
		"kick":
			f.act-=dt
			if f.act>0.:
				f.go=f.act<1.7
				if f.go:
					goal=f.dir*17.
					var c=center(f)
					var h=R.ray(c,c+f.dir*(wide(f)+1.4))
					if h!=null and h.normal.y<.6 or f.act<.1 and f.n%3==0:
						if h!=null:
							game.burst(h.position,2.4,Color("ffffff"))
							game.puff(h.position,12,Color("e4dccc"),5.,.5)
						stun_(f)
				else: goal=-f.dir*1.5
			else:
				f.go=false
				if l>9.: goal=flat.normalized()*3.
				if f.cool<=0. and l<30. and absf(d.y)<5.:
					f.n+=1
					f.act=2.5
					f.cool=4.2
					f.dir=flat.normalized()
					game.pop(center(f)+Vector3(0,2.,0),"!","ff5a5a",3.)
					game.audio.hit("roar",-9.,1.4)
		"phone":
			var a=f.t*.55
			var to=R.pos+Vector3(cos(a)*7.,0,sin(a)*7.)
			to.y=f.y+5.2+sin(f.t*2.)*.4
			goal=(to-f.p).limit_length(8.)
			if f.act>0.:
				goal=f.dir*15.
				f.go=true
				if f.p.y<f.y+1.2:
					f.act=0.
					f.open=2.6
					f.cool=5.
					game.shake=maxf(game.shake,.7)
					game.puff(f.p,12,Color("d8d0ea"),5.,.45)
					game.audio.hit("land",-3.,.6)
			elif f.cool<=0. and l<16.:
				f.act=1.3
				f.cool=5.
				f.dir=(R.pos+R.v*.35-f.p).normalized()
				game.pop(center(f)+Vector3(0,1.,0),"!","ff5a5a",3.)
				game.audio.hit("roar",-9.,1.7)
	return goal

func throw(a,b):
	var tt=clampf(a.distance_to(b)/16.,.7,1.5)
	shots.append([a,(b-a)/tt+Vector3(0,6.*tt,0),0.,tt])

func jag(a,b,wild):
	var n=maxi(4,int(a.distance_to(b)/1.1))
	var out=[a]
	for i in range(1,n): out.append(a.lerp(b,float(i)/n)+Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*wild*minf(1.,a.distance_to(b)*.2))
	out.append(b)
	return out

func crash(f,dt):
	# 부딪힌 벽이 있으면 true
	var sp=f.v.length()
	if sp<5.: return false
	var c=center(f)
	var dir=f.v/sp
	game.props.smash(c-Vector3(0,.4,0),f.v)
	for g in foes:
		if g!=f and g.on and g.dead<=0. and g.t>.6 and not g in f.get("hitlist",[]) and center(g).distance_to(c)<wide(f)+wide(g):
			if not f.has("hitlist"): f.hitlist=[]
			f.hitlist.append(g)
			game.combo.append("연쇄 충돌")
			game.base+=150
			game.shout("우당탕!","ffb04a",1.2)
			strike(g,2.5,f.v*Vector3(1,0,1),false,"clash")
			game.audio.hit("wall",-7.,1.25)
	var h=game.rider.ray(c,c+dir*(sp*dt+wide(f)*.8))
	if h!=null and h.normal.y>.55 and h.normal.y<.97 and h.normal.dot(dir)<-.05:
		# 휘어진 벽은 타고 미끄러져 올라간다.
		f.v=(f.v-h.normal*f.v.dot(h.normal)).normalized()*sp*.96
		return false
	if h==null or h.normal.y>.55 or h.normal.dot(dir)>-.25: return false
	f.p+=h.position-c-dir*wide(f)*.45
	f.v=Vector3.ZERO
	f.face=atan2(h.normal.x,h.normal.z)
	game.shout("쿠웅!","ffffff",1.3)
	game.pop(h.position+Vector3(0,1.,0),"벽꿍","ff9a4a",1.4)
	game.burst(h.position+h.normal*.4,1.7,Color("ffffff"))
	game.puff(h.position+h.normal*.3,9,Color("e4dccc"),4.,.4)
	for i in 3: rings.append([h.position+h.normal*.06,h.normal,-.04*i,.8,1.5+i*.8,["ffffff","3a3040","ffffff"][i],.16])
	# 벽에 금이 간다.
	for i in 7:
		var x=h.normal.cross(Vector3.UP).normalized()
		var a=TAU*i/7.+randf()*.5
		var q=(x*cos(a)+h.normal.cross(x)*sin(a))
		bolts.append([[h.position+h.normal*.05,h.position+h.normal*.05+q*.7+x*randf_range(-.2,.2),h.position+h.normal*.05+q*randf_range(1.1,1.9)],0.,1.1,.045,"3a3040"])
	game.audio.hit("wall",-4.,randf_range(.9,1.05))
	game.audio.hit("glass",-9.,randf_range(.9,1.15))
	game.impact.quake(h.position,1.1)
	for i in 9: game.fling(h.position+h.normal*.25,h.normal*randf_range(2.,6.)+Vector3(randf_range(-3,3),randf_range(1.,6.),randf_range(-3,3)),randf_range(.45,.8),randf_range(.10,.24),Color(["c8f4ff","ffffff","8fe0ff"][i%3]),2,[2,4][i%2])
	game.stop=maxf(game.stop,.09)
	game.shake=maxf(game.shake,.7)
	return true

# 물리친 뒤: 날아가며 먹물이 벗겨지고, 원래 물건으로 제자리에 내려선다.
func freed(f,dt):
	var o=f.o
	var big=f.k=="boss"
	f.dead+=dt
	var a=.42 if not big else .9
	if f.free<=0.:
		if f.get("pin",0.)<=0. and not big and crash(f,dt): f.pin=.55
		if f.get("pin",0.)>0.:
			# 벽에 박혀 납작해졌다가 떨어진다.
			f.pin-=dt
			var k=f.pin/.55
			o.position=f.p
			o.rotation=Vector3(0,f.face,.25)
			o.scale=Vector3(1.25,1.15,.28+.2*(1.-k))
			o.shade("stain",.66*k)
			f.dead=minf(f.dead,.30)
			if f.pin>0.: return
			f.pin=-1.
			f.dead=9.
		f.v.y-=20.*dt
		f.p+=f.v*dt
		if f.slam_ and f.p.y<f.y+.1:
			f.p.y=f.y+.1
			ground_(f,1.35 if not big else 2.4)
			f.v=Vector3(randf_range(-2,2),9.,randf_range(-2,2))
		f.p.x=clampf(f.p.x,-44.,44.)
		o.position=f.p
		o.rotation+=Vector3(9,3,7)*dt*(1. if not big else .1)
		o.scale=Vector3.ONE
		o.shade("stain",maxf(0.,.66*(1.-f.dead/a)))
		if f.dead<a: return
		f.free=.001
		game.ink(center(f),2.6 if not big else 9.)
		game.puff(center(f),8 if not big else 30,Color("ff9ad0"),5.,.55)
		rings.append([center(f),(game.cam_at-center(f)).normalized(),0.,.4,3.4 if not big else 12.,"ffffff",.35])
		game.audio.hit("cure",-8.)
		o.shade("stain",0.)
		o.shade("flash",.6)
		clean(f,1.)
		for i in o.rest.size(): o.put(i)
		o.rotation=Vector3(0,f.yaw,0)
		var h=floor_(f.p,f.y)
		f.y=h+(.36 if f.k=="phone" else 0.)-(1.0 if big else 0.)
		f.v=Vector3(0,3.,0)
		return
	f.free+=dt
	f.v.y-=22.*dt
	f.p.y+=f.v.y*dt
	if f.p.y<f.y:
		f.p.y=f.y
		if f.v.y<-2.5: game.puff(f.p+Vector3(0,.1,0),4,Color("e8e4f4"),2.,.35)
		f.v.y=-f.v.y*.38 if f.v.y<-1.2 else 0.
	var end=3.2 if not big else 5.
	var s=1.+.25*exp(-f.free*5.)*sin(f.free*22.)
	o.position=f.p
	o.scale=Vector3(2.-s,s,2.-s)*clampf((end-f.free)*5.,.01,1.)
	o.shade("flash",maxf(0.,.6-f.free*3.))
	if randf()<dt*5.: game.spark(center(f)+Vector3(randf_range(-.7,.7),randf_range(-.2,.9),randf_range(-.4,.4)),1,Color("fff0a0"))
	if f.free>end:
		f.on=false
		o.visible=false
		game.puff(center(f),5,Color("ffffff"),2.,.35)

# The four contact probes affect the pose only. Physics stays with the rider.
func stride_pose(o,dt,sp,show):
	if o.held: return
	# 발이 놓이는 자리: 앞발 x, z, 뒷발 x, z, 걸음 폭, 드는 높이
	var G=[.110,.105,.135,-.165,.105,.085] if show==1 else [.246,.20,.215,-.46,.27,.24]
	var moving=sp if game.rider.state=="ground" else .1
	if moving<.04: moving=0.
	stride=fmod(stride+dt*((7. if show==1 else 5.)+(19. if show==1 else 15.)*moving),TAU)
	var gallop=moving>=.63
	for i in 4:
		var front_leg=i<2
		var sign_=1. if i%2 else -1.
		var phase=stride+([0.,.58,PI,PI+.58][i] if gallop else [0.,PI,PI,0.][i])
		var on=smoothstep(0.,.25,moving)
		var reach=cos(phase)*G[4]*(.55+.6*moving)*on
		var lift=maxf(0.,-sin(phase))*G[5]*(.6+.5*moving)*on
		var foot=Vector3((G[0] if front_leg else G[2])*sign_,0.,(G[1] if front_leg else G[3])+reach)
		var world=o.global_transform*foot
		var ground=0.
		if game.rider.state=="ground" and pal_flip<=0. and fun=="" and fin<=0.:
			var hit=game.rider.ray(world+Vector3.UP*.55,world-Vector3.UP*.55)
			if hit!=null and hit.normal.y>.58: ground=clampf(hit.position.y-world.y,-.26,.26)
		paws[i]=lerpf(paws[i],ground,1.-exp(-dt*22.))
		var amount=lift+paws[i]
		var bone=i+2
		var rest=o.rest[bone]
		var ankle=Vector3(foot.x,.05,foot.z-reach)
		var free=maxf(swing if front_leg else 0.,float(five>0. and i==0))
		var fold=0.
		var goal=ankle+Vector3(0,amount,reach)-rest
		var leg=ankle-rest
		if show==2:
			# 무릎을 접어 발을 든다.
			var long=leg.length()
			fold=2.*acos(clampf(goal.length()/long,.62,1.))*(1. if front_leg else -1.)
			o.bend[i]=lerpf(fold,-.5*free,free)
			var knee=o.rest[o.JOINT.pal2[i][0]]-rest
			leg=knee+Basis(Vector3.RIGHT,fold)*(leg-knee)
		var turn=atan2(-goal.z,-goal.y)-atan2(-leg.z,-leg.y)
		var angle=turn
		if front_leg: angle-=1.32*swing
		if five>0. and i==0: angle-=2.2*sin(PI*clampf(five/1.2,0.,1.))
		var tilt=Vector3(angle,0,sign_*.035)
		var stretch=Vector3(1.,clampf(goal.length()/maxf(leg.length(),.01),.72,1.22),1.)
		var correction=goal-Basis.from_euler(tilt)*(leg*stretch)
		o.put(bone,correction*(1.-free),tilt,stretch)

func pal(dt):
	var R=game.rider
	var H=game.hero
	var real=dt/maxf(.05,game.pace_now)
	var show=stage
	for i in range(1,5): pals[i].visible=i==show and (pal_at+Vector3(0,.6,0)).distance_to(game.cam_at)>[0.,1.2,1.5,2.4,1.9][show]
	var o=pals[show]
	var f=near(pal_at,REACH[stage]) if nap<=0. else null
	var swing_=pow(swing,1.5)
	swing=maxf(0.,swing-dt*3.4)
	five=maxf(0.,five-dt)
	glad-=dt
	pal_blink-=dt
	if pal_blink<-.1: pal_blink=randf_range(1.5,4.)
	var side=lane_side if show==1 else (-1. if sin(t*.23)>-.6 else 1.)
	# 화면에서 늘 주인공 옆에 보이게, 카메라를 가리지 않게
	var cx=Vector3(cos(game.yaw),0,-sin(game.yaw))
	var cz=Vector3(sin(game.yaw),0,cos(game.yaw))
	var tall=game.hud.size.y>game.hud.size.x   # 세로 화면은 폭이 좁다
	var goal=R.pos+cx*side*[0.,1.29,1.54,2.17,1.94][show]*(.65 if tall else 1.)-cz*[0.,.32,.63,1.47,1.26][show]*(1.6 if tall else 1.)+R.n*.3*float(R.on_wall())+Vector3(0,[0.,.28,.2,.7,.75+.15*sin(t*2.2)][show],0)
	if game.mode=="title": goal=R.pos+(Vector3(.31,.53,-1.69) if tall else Vector3(-.33,.05,-1.28))
	# 찌릿은 가끔 넘어졌다가 허겁지겁 뛰어온다.
	trip_t-=dt
	if show==1 and trip_t<=0. and trip<=0. and f==null and R.state=="ground" and R.v.length()>8. and fin<=0. and game.mode=="play":
		trip=1.7
		trip_t=randf_range(16.,28.)
		game.pop(pal_at+Vector3(0,1.4,0),"꽈당!","ff9ad0",1.4)
		game.puff(pal_at,7,Color("e8e4f4"),2.4,.3)
		game.audio.hit("land",-8.,1.4)
		game.audio.hit("skid",-10.,1.3)
	trip=maxf(0.,trip-dt)
	if trip>.55: goal=pal_at-R.v*dt*-.35
	# 번개깨비는 심심하면 앞질러 뽐낸다.
	if show==2 and f==null and fin<=0.:
		if show_t<=-9. and R.v.length()>10.: show_t=1.9
		if show_t>0.: goal=R.pos+R.ahead*(2.8*sin((1.9-show_t)/1.9*PI))+cx*cos((1.9-show_t)/1.9*TAU)*1.8+Vector3(0,.4+1.3*sin((1.9-show_t)/1.9*PI),0)
		if show_t>1.0 and show_t-dt<=1.0: pal_flip=1.
		show_t-=dt
	# 천둥깨비는 걸음마다 땅이 울린다.
	if show==3 and R.state=="ground" and R.v.length()>5.:
		step_t-=dt*R.v.length()/12.
		if step_t<=0.:
			step_t=.62
			rings.append([pal_at+Vector3(0,.08-.58*(1.-tread),0),Vector3.UP,0.,.4,2.4,"ffffff",.16])
			game.audio.hit("thud",-17.,.75)
			game.puff(pal_at+Vector3(0,.15-.55*(1.-tread),0),3,Color("dcd4c4"),1.6,.3)
			game.shake=maxf(game.shake,.13)
			game.audio.hit("land",-15.,.6)
	copying(dt)
	var front=(H.global_basis*Vector3(.68,0,-.73))*Vector3(1,0,1)
	front=front.normalized() if front.length()>.1 else R.ahead
	bun.visible=false
	if fun!="": goal=playing(dt,front)
	elif five<=0. and show==1 and nap<=0. and f==null and game.story.bond>=15. and H.rest_t>4. and game.mode=="play":
		# 친해지면 쉬는 동안 어깨에 올라앉는다.
		if ride_<=0.: game.story.chat("idle")
		ride_=1.
	ride_=maxf(0.,ride_-dt*4.) if H.off<.5 or fun!="" or f!=null else ride_
	if ride_>0. and fun=="": goal=H.top_at()-Vector3.UP*.34+H.global_basis.x*.31
	guard=maxf(guard-dt,0.)
	if guard>0. and f!=null and nap<=0. and fin<=0.:
		goal=R.pos+R.pos.direction_to(f.p)*1.1+Vector3.UP*.24
	var together=show==2 and R.boost>0. and R.state=="ground" and R.bail<=0. and fin<=0. and fun=="" and game.mode=="play" and R.spin<=0.
	saddle=move_toward(saddle,float(together),dt*5.)
	if show!=2: saddle=0.
	if show==2 and R.state=="ground" and fin<=0. and fun=="" and show_t<=0.:
		goal.y=clampf(floor_(goal,R.pos.y),R.pos.y-.48,R.pos.y+.48)
	# 천둥깨비와 온누리깨비도 땅에서는 제 발로 뛴다.
	var on_foot=show>=3 and game.mode=="play" and R.state=="ground" and not R.on_wall() and fin<=0. and nap<=0. and show_t<=0.
	if on_foot: goal.y=clampf(floor_(goal,R.pos.y),R.pos.y-1.2,R.pos.y+1.0)
	var was_tread=tread
	tread=move_toward(tread,float(on_foot),dt*(5. if on_foot else 3.))
	if was_tread<.6 and tread>=.6 and airy>.5:
		game.impact.crater(goal,1.25 if show==3 else .85)
		game.puff(goal+Vector3(0,.2,0),12,Color("d8d0c8"),4.5,.45)
		game.audio.hit("crunch",-9.,.9)
		game.audio.hit("thud",-7.,.8 if show==3 else 1.1)
		game.shake=maxf(game.shake,.5)
	airy=0. if on_foot else airy+dt
	if saddle>0.: goal=goal.lerp(R.pos+R.ahead*.44,saddle)
	if fin>0.:
		var qf=1.-fin/FIN
		goal=R.pos+cx*side*(1.6-1.*smoothstep(.3,.6,qf))+Vector3(0,1.2+1.4*smoothstep(.1,.6,qf),0)
	if five>0.:
		H.high=.1
		H.high_side=signf((H.global_basis.inverse()*(pal_at-R.pos)).z+.001)
		H.glad=.3
		goal=R.pos+cx*side*[0.,.85,.95,1.6,1.05][show]+Vector3(0,[0.,.55,.2,-.2,.1][show],0)
	if nap>0.:
		# 힘을 다 쓰고 등에 업혀 잔다.
		nap-=dt
		goal=R.pos+R.up*(.62+.02*sin(t*2.))-R.ahead*.34
		pal_at=goal
		if fmod(t,1.4)<dt: game.pop(R.pos+Vector3(0,1.9,0),"쿨쿨","bfe8ff",1.)
		if nap<=0.: game.tell("찌릿이 깼다! 다시 힘내 보자")
	if swing>0. and f!=null: goal=goal.lerp(f.p,.3*swing_)
	if pal_at.distance_to(goal)>14.: pal_at=goal
	if game.mode=="play" and R.state=="ground" and f==null and saddle<=0. and fun=="" and nap<=0. and ride_<=0.:
		goal+=R.v.limit_length(26.)*.038
	if show==1 and f!=null and R.v.length()<.45 and R.state=="ground" and fun=="" and fin<=0. and ride_<=0. and nap<=0. and swing<=0. and five<=0. and game.mode=="play":
		goal.y=clampf(floor_(goal,R.pos.y),R.pos.y-.28,R.pos.y+.28)+.02
	var solo=show==1 and game.mode=="play" and R.state=="ground" and f==null and fun=="" and nap<=0. and ride_<=0. and trip<=0. and five<=0. and fin<=0. and swing<=0. and not game.cinema.on
	if solo:
		goal=companion_goal(dt,goal,cx)
	else:
		look_back=false
		perch=0.
		run_ahead=0.
		worry=0.
		prev_speed=R.v.length()
	var was=pal_at
	pal_at=pal_at.lerp(goal,1.-exp(-dt*(9.+R.v.length()*.35+smoothstep(1.7,3.7,pal_at.distance_to(goal))*8.)))
	var vel=(pal_at-was)/maxf(dt,.0001)
	if saddle>0.: pal_at=pal_at.lerp(goal,saddle)
	var face=atan2(R.ahead.x,R.ahead.z) if R.v.length()>2. else pal_yaw
	var eye_=H.global_position+Vector3(0,1.3,0)
	if f!=null:
		face=atan2(f.p.x-pal_at.x,f.p.z-pal_at.z)
		eye_=center(f)
	elif solo and (look_back or worry>.1 or (R.v.length()<.45 and fmod(t,8.)<2.)):
		face=atan2(R.pos.x-pal_at.x,R.pos.z-pal_at.z)
	elif solo and R.v.length()<.45:
		face=atan2(game.cam_at.x-pal_at.x,game.cam_at.z-pal_at.z)+.17*sin(t*1.7)
		eye_=game.cam_at
	elif fun!="" or glad>0. or five>0.: face=atan2(R.pos.x-pal_at.x,R.pos.z-pal_at.z)
	if game.mode=="title":
		face=atan2(game.cam_at.x-pal_at.x,game.cam_at.z-pal_at.z)
		eye_=game.cam_at
	if saddle>0.: face=atan2(R.ahead.x,R.ahead.z)
	if ride_>0. and fun=="": face=atan2(front.x,front.z)
	pal_yaw=lerp_angle(pal_yaw,face,1.-exp(-real*11.))
	H.gaze_at=center(f) if f!=null else (pal_at+Vector3(0,EYES[show],0) if glad>0. or five>0. or sin(t*.5)>.6 else null)
	var sp=clampf(R.v.length()/18.,0.,1.)
	o.position=pal_at+Vector3(0,sin(t*3.)*(.0 if show==1 else .07)*(1.-ride_)*(1.-tread),0)
	o.rotation=Vector3(sp*.22,pal_yaw,R.lean*-.3)
	var happy=glad>0. or five>0. or look_back or perch>.4
	var hop=absf(sin(t*13.))*.16*float(glad>0. and f==null)
	o.position.y+=hop
	if fin>0.: wind=0.
	var whip=sin(minf(1.,swing)*PI*1.6)*swing
	o.scale=Vector3(1.+.20*wind-.20*whip,1.-.32*wind+.34*whip,1.+.20*wind-.20*whip)
	o.position.y-=.05*wind
	pal_flip=maxf(0.,pal_flip-dt*1.9)
	pal_hop=maxf(0.,pal_hop-dt*2.2)
	var fe=1.-pal_flip
	fe=fe*fe*(3.-2.*fe)
	var trick=[Vector3(1,0,0),Vector3(0,0,1),Vector3(0,1,0),Vector3(1,.4,0)][R.spins%4].normalized() if pal_flip>0. else Vector3.UP
	o.position.y+=.55*sin(pal_hop*PI)+.45*sin(pal_flip*PI)
	# 곧게 달릴 때는 좌우로 파도 타듯 누빈다.
	o.position+=cx*sin(t*2.6)*.16*sp*(1.-saddle)
	o.rotation.z+=cos(t*2.6)*-.20*sp
	o.rotation.x+=-.42*wind+.62*whip
	if trip>0.:
		var e=1.-trip/1.7
		if e<.35: o.transform=Transform3D(Basis(Vector3.UP,pal_yaw)*Basis(Vector3.RIGHT,TAU*1.25*smoothstep(0.,.35,e)),o.position+Vector3(0,.35*sin(e/.35*PI),0))
		elif e<.62: o.transform=Transform3D(Basis(Vector3.UP,pal_yaw)*Basis(Vector3.RIGHT,PI*.5),o.position+Vector3(0,.12,.0))
		else: o.position.y+=.35*absf(sin((e-.62)*32.))
	if pal_flip>0.:
		var mid=Vector3(0,WAIST[show],0)
		var B=Basis(trick,TAU*fe)*o.transform.basis
		o.transform=Transform3D(B,o.position+mid-B*mid)
	if nap>0.: o.transform=Transform3D(Basis(Vector3.UP,atan2(R.ahead.x,R.ahead.z))*Basis(Vector3.RIGHT,.35),pal_at-Vector3(0,.05,0))
	# 표정과 눈
	o.shade("cell",1. if happy or pal_blink<0. or nap>0. or ride_>0. and sin(t*.9)>.2 else (2. if f!=null or swing>0. else (3. if R.stun>0. or R.state=="air" and R.airtime>1. else 0.)))
	var g=(Basis(Vector3.UP,pal_yaw).inverse()*(eye_-pal_at-Vector3(0,EYES[show],0))).normalized()
	gaze=gaze.lerp(Vector2(g.x,-g.y),1.-exp(-real*8.))
	o.shade("gaze",gaze*.9)
	# 귀와 꼬리는 늦게 따라온다.
	var pull=(Basis(Vector3.UP,pal_yaw).inverse()*(vel-R.v*.6))*.05+Vector3(0,-vel.y*.02,-sp*.7)
	ear_v+=((pull.limit_length(1.)-ear)*90.-ear_v*8.)*minf(dt,.03)
	ear=(ear+ear_v*minf(dt,.03)).limit_length(1.4)
	o.joy=happy or fun!="" or glad>0. or ride_>0.
	if show<=2:
		o.rotation.x*=.24
		if show==2: o.position.y-=sin(t*3.)*.07*(1.-ride_)
	pose_pal(o,show,sp,swing_,happy)
	if show>=3 and tread>.01: march(o,show,dt,swing_)
	if show<=2 and (show==2 or (fun=="" and ride_<=0. and glad<=0. and trip<=0.)): stride_pose(o,minf(.09,maxf(dt,1./24.)),sp,show)
	var resting=game.mode=="play" and sp<.07 and f==null and fun=="" and nap<=0. and ride_<=0.
	sniff=move_toward(sniff,float(resting and fmod(t,8.)<1.65),dt*3.)
	var yawn=float(resting)*smoothstep(.45,.95,cos(t*.81))
	if show<=4:
		var close_eyes=maxf(float(nap>0.),maxf(yawn,1.-smoothstep(.01,.10,absf(pal_blink))))
		var jaw=maxf(swing_,maxf(yawn,.35+.28*sin(t*19.) if fun=="snack" else (.52 if happy else .06)))
		o.emote(close_eyes,maxf(jaw,worry),maxf(float(f!=null and swing>0.),wind))
		o.shade("gaze",gaze*.86)
		if not o.held:
			var head=o.sk.get_bone_pose_rotation(1)
			var tilt=Vector3(.21*sniff+.047*sin(t*19.)*sniff-.27*yawn,clampf(g.x,-1.,1.)*.21,.16*float(fun=="pet"))
			o.sk.set_bone_pose_rotation(1,head*Quaternion.from_euler(tilt))
			o.sk.set_bone_pose_position(1,o.sk.get_bone_pose_position(1)+Vector3(0,-.067*sniff+.012*sin(t*4.),.019*sniff))
			o.put(6,Vector3.ZERO,Vector3(.08*cos(t*3.),sin(t*(8. if happy else 3.))*.54-ear.x*.46,.1*sin(4.*t)))
	var reach_=blowing(dt,o.position) if game.mode=="play" and fin<=0. and nap<=0. else null
	if reach_!=null:
		o.position=reach_[0]
		var look_=blow.f.p-reach_[0] if not blow.is_empty() else Vector3.FORWARD
		if Vector2(look_.x,look_.z).length()>.2: o.rotation.y=atan2(look_.x,look_.z)
		o.rotation.x=reach_[1]*(1. if show>2 else .6)
		o.rotation.y+=reach_[2]
		o.scale=Vector3(1./sqrt(reach_[3]),1./sqrt(reach_[3]),reach_[3])
		move_pose(o,show)
	elif game.mode!="play" or fin>0.: blow={}
	var acting=Vector4.ZERO
	if fun!="" or ride_>.1:
		var track=fun if fun!="" else "perch"
		var pct=1.-fun_t/FUN[fun] if fun!="" else .5+.5*sin(t*2.)
		acting=Motion.sample(Motion.BOND[track],pct)
	elif recoil>0. or swing>0. and blow.is_empty():
		var hit=4 if recoil>0. else beat%4
		acting=Motion.IMPACT[(show-1)*5+hit]*sin(PI*clampf(recoil/.39 if hit==4 else swing,0.,1.))
		o.position+=o.basis.z*acting.w
		o.rotation.x+=acting.x*.6
		o.rotation.y+=acting.z*.78
	if not o.held:
		var head_q=o.sk.get_bone_pose_rotation(1)
		o.sk.set_bone_pose_rotation(1,head_q*Quaternion.from_euler(Vector3(acting.x,acting.z*.4,acting.z*.38)))
		var neck=o.sk.get_bone_pose_position(1)
		o.sk.set_bone_pose_position(1,neck+Vector3.UP*.085*acting.y)
		for b in ([8,9,10] if show<=2 else [11,12,10]):
			var q=o.sk.get_bone_pose_rotation(1)
			var rel=o.rest[b]-o.rest[1]
			var local=o.sk.get_bone_pose_position(b)-o.rest[b]
			o.sk.set_bone_pose_position(b,o.sk.get_bone_pose_position(1)+q*rel+local*.3)
			o.sk.set_bone_pose_rotation(b,q*o.sk.get_bone_pose_rotation(b))
		if show!=2:
			for arm in [2,3]:
				var flip=1. if arm==2 else -1.
				o.sk.set_bone_pose_rotation(arm,o.sk.get_bone_pose_rotation(arm)*Quaternion.from_euler(Vector3(-acting.y,0,flip*acting.w)))
	if fun=="snack":
		var bite=1.-fun_t/FUN.snack
		bun.visible=bite<.8
		bun.position=(R.pos+front*.41+Vector3.UP*1.09).lerp(pal_at+Vector3.UP*(EYES[show]-.14)-front*.28,smoothstep(.29,.54,bite))
		bun.rotation.y=game.yaw
		bun.scale=Vector3.ONE*(1.-.85*smoothstep(.50,.8,bite))
	o.shade("tint",Color(0,0,0,0))
	o.shade("flash",0.)
	if five>0. and five-dt<=.62 and five>.62:
		var p=(pal_at+H.global_position)*.5+Vector3(0,[0.,1.05,1.5,1.9,1.7][show],0)
		game.burst(p,.62,Color("ffe14a"))
		game.shout("짝!","ffe14a",1.1)
		game.audio.hit("clap",-5.)
	if game.mode!="play": return
	if stage>1:
		power-=dt
		if power<=0.:
			nap=9. if stage==4 else 0.
			stage=1
			ding=0
			power=0.
			game.tell("고생했어, 찌릿. 잠깐 자도 돼" if nap>0. else "찌릿으로 돌아왔다. 게이지를 다시 채우자!")
			game.puff(pal_at+Vector3(0,.8,0),24,Color("ffffff"),5.,.4)
			rings.append([pal_at,Vector3.UP,0.,.5,4.,"7ff4ff",.3])
	wait-=dt
	if nap>0.: wait=.5
	wind=clampf(1.-wait/.22,0.,1.) if f!=null and wait>0. else maxf(0.,wind-dt*9.)
	if wait<=0. and f!=null:
		if blow.is_empty(): wait=throw_blow(f)*(1. if f.k!="boss" else .85)*(game.story.pal_wait() if stage>1 else 1.)

# ---------- 같이 놀기
var fun=""
var fun_t=0.
var fun_last=""
var ride_=0.          # 머리 위에 올라간 정도
var copy_t=0.
var copy_k=0
var copy_n=0
var spin_=0.          # 찌릿 보드가 도는 정도
var clumsy=false
const FUN={"pet":2.8,"snack":2.8,"hug":3.0,"five":1.3}
func can_play(): return game.mode=="play" and game.rider.state=="ground" and game.rider.v.length()<.45 and game.rider.wish.length()<.1 and game.hero.off>.6 and fun=="" and nap<=0. and fin<=0. and game.rider.bail<=0. and near(game.rider.pos,16.)==null
func play_with():
	if not can_play(): return
	var list=["pet","five"]
	if game.story.coins>=2: list.append("snack")
	if game.story.bond>=12.: list.append("hug")
	list.erase(fun_last)
	fun=list[randi()%list.size()]
	fun_last=fun
	fun_t=FUN[fun]
	game.hero.act=""
	game.hero.rest_t=1.
	if fun=="five":
		high_five()
		game.story.bond_up("five",1.)
		return
	game.story.chat(fun,true)
	if fun=="snack":
		game.story.coins-=2
		game.audio.hit("snack",-6.)
	else: game.audio.voice("pal%d"%stage,-7.)

func playing(dt,front):
	# 놀이 하나가 흘러가는 동안의 자리와 손
	var H=game.hero
	fun_t-=dt/maxf(.05,game.pace_now)
	H.rest_t=1.
	glad=.3
	var k=1.-fun_t/FUN[fun]
	var goal=game.rider.pos+front*[0.,.66,.92,1.5,1.0][stage]
	var top=minf(1.32,[0.,.98,1.5,1.5,1.5][stage])
	H.touch=null
	H.glad=.2
	if fun=="pet":
		H.touch=pal_at+Vector3(0,top+.05*sin(t*9.),0)-front*.10+front.cross(Vector3.UP)*.10*sin(t*9.)
		if fmod(t,.45)<dt: game.fling(pal_at+Vector3(randf_range(-.3,.3),top+.3,0),Vector3(0,1.1,0),.8,.13,Color("ff8ab0"),2,5,.001)
	elif fun=="hug":
		goal=game.rider.pos+front*[0.,.40,.55,.95,.60][stage]+Vector3(0,.30 if stage==1 else 0.,0)
		H.touch=pal_at+Vector3(0,[0.,.55,1.05,1.2,1.2][stage],0)+front*.10
		H.both=true
		if fmod(t,.6)<dt: game.fling(pal_at+Vector3(randf_range(-.4,.4),top+.4,0),Vector3(0,.9,0),1.,.18,Color("ff6a9a"),2,5,.001)
	elif fun=="snack":
		H.touch=game.rider.pos+front*.46+Vector3(0,1.02,0) if k<.45 else null
		if k<.45: goal.y+=.35*absf(sin(t*9.))
		elif fmod(t,.28)<dt:
			game.puff(pal_at+Vector3(0,top*.7,0)-front*.2,2,Color("ffc27a"),1.2,.07)
			game.audio.hit("piece",-20.,1.6)
	if fun_t<=0. or (H.off<.25 and (game.rider.wish.length()>.1 or game.rider.bail>0. or game.rider.state!="ground")):
		if fun_t<=0. and fun!="five": game.story.bond_up(fun,{"pet":2.,"snack":4.,"hug":3.}[fun])
		fun=""
		H.touch=null
		H.both=false
	return goal

# 솔이의 묘기를 한 박자 늦게 따라 한다. 찌릿은 가끔 실패한다.
func copy(k):
	copy_t=.17
	copy_k=k
	copy_n+=1

func copying(dt):
	spin_=maxf(0.,spin_-dt*1.9)
	if copy_t>0.:
		copy_t-=dt
		if copy_t<=0.:
			pal_flip=1.
			if stage==1:
				spin_=1.
				clumsy=copy_n%6==5
	if clumsy and spin_<=0. and stage==1:
		clumsy=false
		trip=1.7
		trip_t=20.
		game.pop(pal_at+Vector3(0,1.4,0),"꽈당!","ff9ad0",1.4)
		game.audio.hit("land",-8.,1.4)

func fret():
	# 솔이가 넘어지면 달려온다.
	glad=-1.
	game.audio.voice("pal%d"%stage,-8.)

# 두 발로 뛰는 걸음. 간 거리로 발을 옮겨 미끄러지지 않고, 내딛는 순간 몸이 눌린다.
var tread=0.
var airy=0.
var march_p=0.
func march(o,show,dt,swing_):
	if o.held: return
	var v=game.rider.v.length()
	var long=[2.9,2.3][show-3]*(1.+minf(1.,v/22.))       # 빠르면 보폭이 길어진다
	march_p+=v*dt/long*PI
	var go=smoothstep(.4,5.,v)*tread
	var fast=smoothstep(6.,18.,v)
	var amp=lerpf(.42,.98,fast)
	var bob=absf(sin(march_p))
	var calm=tread*(1.-go)
	for i in 2:
		var p=march_p+PI*i
		var s=1. if i else -1.
		var thigh=-sin(p)*amp-.18*fast
		o.put(4+i,Vector3(0,0,0),Vector3(thigh*go-(.06 if i else -.10)*calm,0,s*(.05+.05*calm)))
		o.bend[2+i]=go*(.18+(1.15+.45*fast)*maxf(0.,cos(p)))+.10*calm
	var lift=(.05+.20*fast)*bob*go
	o.position.y+=lift*[1.15,1.][show-3]-.05*go*(1.-bob)-.02*calm*(1.+sin(t*2.2))
	o.rotation.x+=(.12+.16*fast)*go
	if swing_>.02 or not blow.is_empty(): return
	for i in 2:
		var p=march_p+PI*i
		var s=1. if i else -1.
		var a=Vector3(lerpf(-.05,sin(p)*amp*1.05+.25*fast,go),0,s*(.16+.10*go))*tread+(Vector3(.25,0,s*.2)*(1.-tread))
		o.put(2+i,Vector3.ZERO,a)
		o.bend[i]=-lerpf(.22,1.25,go)
		if show==4:
			o.put(13+i,Basis.from_euler(a)*(o.rest[13+i]-o.rest[2+i])-(o.rest[13+i]-o.rest[2+i]),a,o.sk.get_bone_pose_scale(13+i))
	var q=o.sk.get_bone_pose_rotation(0)
	o.sk.set_bone_pose_rotation(0,q*Quaternion(Vector3.UP,.20*sin(march_p)*go))

# 한 방마다 다른 몸짓. 웅크릴 때와 닿을 때의 팔 각도를 잇는다.
const ARMS=[
	[[.9,-1.75],[-.5,-.9]],[[-.5,-.9],[.9,-1.75]],[[.8,-2.9],[.7,-2.6]],[[-.9,-1.8],[.9,-1.6]],[[-3.1,-.75],[-3.1,-.75]]]
func move_pose(o,show):
	if o.held or blow.is_empty(): return
	var m=blow.m
	var k=blow.t
	var w=smoothstep(0.,HIT_AT-.05,k)*(1.-smoothstep(HIT_AT-.05,HIT_AT,k))
	var h=smoothstep(HIT_AT-.05,HIT_AT,k)*(1.-smoothstep(HIT_AT+.12,BACK_AT,k))
	for i in 2:
		var s=1. if i else -1.
		var a=ARMS[m][i][0]*w+ARMS[m][i][1]*h
		var out=s*(.35*w+.12*h)
		o.put(2+i,Vector3(0,0,.10*h),Vector3(a*(1. if show>2 else .72),0,out),Vector3.ONE*(1.+.16*h*float(ARMS[m][i][1]<-1.)))
		if show>2:
			o.bend[i]=-1.7*w-.25*h
			o.put(4+i,Vector3.ZERO,Vector3((.7 if i else -.5)*h+.35*w,0,s*.10))
			o.bend[2+i]=.9*w+(.2 if i else 1.1)*h
		else: o.put(4+i,Vector3.ZERO,Vector3(.75*h-.45*w,0,0))
	o.put(1,Vector3(0,-.05*w,.08*h),Vector3(.25*w-.25*h,0,.10*(1. if m==0 else -1.)*h),Vector3.ONE)

# 두 발로 선 몸의 팔꿈치와 무릎
func _limbs(o,sp,swing_,cheer,breath):
	for i in 2:
		o.bend[i]=-(.30+.06*breath+.75*sp+.55*cheer)*(1.-.85*absf(swing_)*float(i==1 or o.kind=="pal3"))
		o.bend[2+i]=.12+.55*sp+(.35 if i==0 else .10)+.05*breath

func pose_pal(o,show,sp,swing_,happy):
	var w=sin(t*11.)
	var Z=Vector3.ZERO
	var up=clampf(five*3.,0.,1.)*clampf((1.2-five)*6.,0.,1.)
	var cheer=float(happy)*(.6+.4*sin(t*14.))
	var e=ear
	if show==1:
		var br=sin(t*2.6)
		puffy=lerpf(puffy,1. if game.rider.bail>0. or trip>0. or game.rider.stun>0. else 0.,.22)
		var fat=1.+.16*puffy+.05*sin(t*38.)*puffy
		var bob=absf(sin(stride))*.035*sp
		var m=Vector3(0,bob,0)
		o.put(0,m,Vector3(.05*sin(stride)*sp-.10*swing_,.05*sin(t*1.7),0),Vector3(1.+br*.012,1.-br*.014,1.+br*.012)*fat)
		o.put(1,m+Vector3(0,.010*w*sp,.04*sp+.05*swing_),Vector3(-.06*sp-.30*swing_-.12*cheer,sin(t*1.3)*.10,sin(t*2.)*.05),Vector3.ONE*(1.+.04*puffy))
		for i in 2:
			var s=1. if i else -1.
			o.put(2+i,m,Vector3(-1.5*swing_-1.9*up*float(i==0)-.55*cheer*(.6+.4*sin(t*14.+i*PI)),0,s*(.03+.10*cheer)))
			o.put(4+i,m,Vector3(.10*cheer,0,s*.03))
			o.put(8+i,m,Vector3(e.z*.9+.05*w*sp,0,s*(.08*sin(t*2.6+i)+.22*cheer-e.y*.4)-e.x*.6))
		o.put(6,m,Vector3(.10-e.z*.4,sin(t*(5.+13.*float(happy)))*(.3+.45*cheer)-e.x*.5,0))
		o.put(7,m,Vector3(.10+.30*(1.-sp)+.12*sin(t*9.)-e.y*.3,sin(t*6.)*.18-e.x*.4,0))
		o.put(10,m)
	elif show==2:
		o.put(0,Vector3(0,.012*w,0),Vector3(.22*sp+.35*swing_,.5*sin(swing*PI),0))
		o.put(1,Vector3(0,.012*w,.05*sp),Vector3(-.2*sp,sin(t*1.1)*.12,0))
		o.put(2,Z,Vector3(-.65*maxf(up,cheer),0,-.035))
		o.put(3,Z,Vector3(-.75*swing_-.22*cheer,0,.035))
		for i in 2: o.put(4+i,Z,Vector3(.08*sp*sin(t*10.+PI*i),0,0))
		o.put(6,Z,Vector3(-e.z*.2,sin(t*(5.+10.*float(happy)))*.35,0))
		o.put(7,Z,Vector3(.10+.12*sin(t*9.)+.5*(1.-sp),sin(t*6.)*.15,0))
		for i in 2: o.put(8+i,Z,Vector3(e.z*.5,(1. if i else -1.)*.1*sin(t*3.),(1. if i else -1.)*(.10*sin(t*2.2+i)+.3*cheer-.35*float(stage==2 and power<8.)-e.y*.5)))
		o.put(10)
	elif show==4:
		# 떠 있는 수호자: 한쪽 다리를 접고, 때릴 때는 온몸을 던진다.
		var br=sin(t*2.2)
		var m=Vector3(0,.02*br,0)
		var fast_=game.story.kin!=2
		_limbs(o,sp,swing_,cheer,br)
		o.put(0,m,Vector3(.30*sp+.45*swing_,.55*sin(swing*PI),0),Vector3(1.+.010*br,1.,1.+.010*br))
		o.put(1,m+Vector3(0,0,.05*sp),Vector3(-.12*sp-.10*swing_,sin(t*.9)*.12,0))
		for i in 2:
			var s=1. if i else -1.
			var a=Vector3(.35*sp+.10*br-2.7*maxf(up*float(i==0),cheer),0,s*(.30+.06*br+.35*cheer+.3*sp))
			if i==1: a.x-=2.6*sin(swing*PI)*.9
			else: a.x+=1.0*swing_
			o.put(2+i,m,a)
			o.put(13+i,m+(Basis.from_euler(a)*(o.rest[13+i]-o.rest[2+i])-(o.rest[13+i]-o.rest[2+i]))+Vector3(0,.05*sin(t*3.+i*2.),.25*swing_),a,Vector3.ONE*(.001 if fast_ else 1.+.25*swing_))
			o.put(4+i,m,Vector3((.95 if i else -.25)*(.45+.55*sp)+.06*sin(t*2.+i),0,s*.05))
			o.put(7+i,m,Vector3(0,s*(.16+.22*sin(t*5.)),s*(.14*sin(t*5.)+.2*cheer-.2*swing_)),Vector3.ONE*(1. if fast_ else .001))
			o.put(11+i,m,Vector3(e.z*.5,0,s*(.08*sin(t*2.)+.2*cheer)))
		o.put(6,m,Vector3(-e.z*.2,sin(t*3.)*.3,0))
		o.put(9,m+Vector3(0,.03*sin(t*2.6),0),Vector3(0,t*1.1,0),Vector3.ONE*(1.+.15*swing_+.1*cheer))
		o.put(10,m)
		o.put(15,m,Vector3(0,0,t*.6),Vector3.ONE*(1.+.10*swing_+.05*br))
	else:
		var flap=sin(t*7.)
		var m=Vector3(0,.05*flap,0)
		o.put(0,m,Vector3(.25*sp,.0,0),Vector3(1.+.012*w,1.,1.+.012*w))
		o.put(1,m+Vector3(0,0,.06*sp),Vector3(-.22*sp-.15*swing_,sin(t*1.1)*.12,0))
		_limbs(o,sp,swing_,cheer,flap)
		for i in 2: o.put(2+i,m,Vector3(.25*sp-2.5*swing_-2.5*maxf(up*float(i==0),cheer),0,(1. if i else -1.)*(.10+.08*flap+.25*cheer)))
		for i in 2: o.put(4+i,m,Vector3((.45*sp+.08)*(1. if i else .3)+.12*sin(t*3.+i*2.),0,(1. if i else -1.)*.05))
		o.put(6,m,Vector3(0,sin(t*4.)*.3,0))
		for i in 2: o.put(7+i,m,Vector3(0,(1. if i else -1.)*(.2+.3*flap),(1. if i else -1.)*(.2*flap+.25*cheer)))
		o.put(9,m,Vector3(0,0,t*.7),Vector3.ONE*(1.+.12*swing_))
		o.put(10,m)
		for i in 2: o.put(11+i,m,Vector3(e.z*.4,0,(1. if i else -1.)*(.08*sin(t*2.)+.2*cheer)))

func run(dt):
	cut=maxf(0.,cut-dt/maxf(.05,game.pace_now))
	game.dim=lerpf(game.dim,0.74 if fin>FIN*.36 else 0.,1.-exp(-dt/maxf(.05,game.pace_now)*7.))
	t+=dt
	frame+=dt
	recoil=maxf(0.,recoil-dt)
	ink_hit=maxf(0.,ink_hit-dt/maxf(.05,game.pace_now))
	accent=maxf(0.,accent-dt/maxf(.05,game.pace_now))
	var period=game.acting_period() if trip<=0. and not look_back and perch<=0. else 1./24.
	var on_beat=frame>=period
	if on_beat: frame=fmod(frame,period)
	for f in foes: f.o.held=not on_beat and f.dead<=0.
	swat_t-=dt
	for i in range(1,5): pals[i].held=not on_beat
	call_t-=dt
	road_t-=dt
	toss_t-=dt
	mono_t-=dt
	finale(dt/maxf(.05,game.pace_now))
	if road!=null:
		road.age+=dt
		if road.age>7.5:
			game.town.rails.erase(road.rail)
			road=null
	# 온누리깨비가 보드 밑에 빛의 길을 깔아 준다.
	var R=game.rider
	R.sky=stage==4 and game.mode=="play"
	for q in sky_path: q[1]+=dt
	while sky_path.size() and (sky_path[-1][1]>.9 or sky_path.size()>44): sky_path.pop_back()
	if R.sky and R.state=="air": sky_path.push_front([R.pos-Vector3(0,.05,0),0.])
	hurt_t-=dt
	parry_t-=dt
	tell_t-=dt
	danger=1. if game.mode=="play" and parry_t<=0. and threat()!=null else maxf(0.,danger-dt*8.)
	hits_t-=dt
	if hits_t<0.: hits=0
	if game.mode=="play": spawns(dt)
	pal(dt)
	for i in foes.size():
		if foes[i].on: foe(foes[i],dt,i)
	for s in shots:
		s[2]+=dt
		s[1].y-=12.*dt
		s[0]+=s[1]*dt
		if s[0].distance_to(game.rider.pos+Vector3(0,.7,0))<1.05: hurt_rider(s[0]-s[1]*.1)
		if s[2]>s[3]+.05:
			game.ink(s[0],1.6)
			rings.append([s[0]+Vector3(0,.15,0),Vector3.UP,0.,.4,2.2,"b08aff",.3])
	shots=shots.filter(func(s): return s[2]<=s[3]+.05)
	# 땅을 훑는 충격 고리는 뛰어넘어야 한다.
	for r in rings:
		r[2]+=dt
		if r.size()>7 and r[2]>.05:
			var rad=r[4]*(r[2]/r[3])
			var d=game.rider.pos-r[0]
			if game.rider.state=="ground" and absf(d.y)<1.4 and absf(Vector2(d.x,d.z).length()-rad)<.8: hurt_rider(r[0])
	rings=rings.filter(func(r): return r[2]<r[3])
	for b in bolts: b[1]+=dt
	bolts=bolts.filter(func(b): return b[1]<b[2])
	for l in lights: l[3]+=dt
	lights=lights.filter(func(l): return l[3]<l[4])
	var a=[]
	var c=[]
	for i in 3:
		if i<lights.size():
			var l=lights[lights.size()-1-i]
			var k=1.-l[3]/l[4]
			var q=Color(l[2])
			a.append(Vector4(l[0].x,l[0].y,l[0].z,l[1]*(.6+.4*k)))
			c.append(Vector4(q.r,q.g,q.b,1.)*k)
		else:
			a.append(Vector4.ZERO)
			c.append(Vector4.ZERO)
	Beast.Kit.CEL.set_shader_parameter("spark",a)
	Beast.Kit.CEL.set_shader_parameter("spark_c",c)
	draw()

func strip(im,pts,w,col,eye_,taper=true):
	var beat_=floorf(t*12.)*float(taper)
	for i in pts.size()-1:
		var d=(pts[i+1]-pts[i]).normalized()
		var s=d.cross((eye_-pts[i]).normalized()).normalized()
		var n=pts.size()-1.
		var w0=w*(1. if not taper else (1.-.65*i/n)*(.62+.76*fposmod(sin(i*12.7+beat_*3.1)*43.7,1.)))
		var w1=w*(1. if not taper else (1.-.65*(i+1)/n)*(.62+.76*fposmod(sin((i+1)*12.7+beat_*3.1)*43.7,1.)))
		var q=[pts[i]+s*w0-d*w0*.4,pts[i]-s*w0-d*w0*.4,pts[i+1]-s*w1+d*w1*.4,pts[i+1]+s*w1+d*w1*.4]
		im.surface_set_color(col)
		for m in [0,1,2,0,2,3]: im.surface_add_vertex(q[m])

func draw():
	var im=zap.mesh
	im.clear_surfaces()
	var eye_=game.cam_at
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(Color(0,0,0,0))
	for i in 3: im.surface_add_vertex(Vector3.ZERO)
	var ink=Color("120b20")
	for b in bolts:
		var k=1.-b[1]/b[2]
		var up=[]
		for q in b[0]: up.append(q+(q-eye_).normalized()*.15)
		strip(im,up,b[3]*(.5+k)+.07,ink,eye_)
		strip(im,b[0],b[3]*(.5+k),Color(b[4]),eye_)
		var inn=[]
		for q in b[0]: inn.append(q-(q-eye_).normalized()*.1)
		strip(im,inn,b[3]*.42*(.5+k),Color.WHITE,eye_)
	for r in rings:
		if r[2]<0.: continue
		var k=r[2]/r[3]
		var rad=r[4]*(1.-pow(1.-k,2.2) if r.size()<8 else k)
		var x=r[1].cross(Vector3.RIGHT if absf(r[1].x)<.8 else Vector3.UP).normalized()
		var y=r[1].cross(x)
		var w=r[6]*(1.-k) if r.size()<8 else r[6]*(1.-.4*k)
		for part in [[w+.09,ink,0.],[w,Color(r[5]),.02]]:
			im.surface_set_color(part[1])
			var h=r[1]*part[2]
			var tall=Vector3.UP*(.55*(1.-k)+.15) if r.size()>7 else Vector3.ZERO
			for i in 28:
				var a=TAU*i/28.
				var c=TAU*(i+1)/28.
				var u=(x*cos(a)+y*sin(a))*(1.+.035*sin(i*2.7+floorf(t*12.)))
				var v=(x*cos(c)+y*sin(c))*(1.+.035*sin(((i+1)%28)*2.7+floorf(t*12.)))
				var q=[r[0]+h+u*maxf(0.,rad-part[0]),r[0]+h+u*rad+tall,r[0]+h+v*rad+tall,r[0]+h+v*maxf(0.,rad-part[0])]
				for m in [0,1,2,0,2,3]: im.surface_add_vertex(q[m])
	for s in shots:
		for part in [[.34,ink],[.27,Color("6a3ac8")],[.12,Color("ff9ad0")]]:
			var z=(eye_-s[0]).normalized()
			var x=z.cross(Vector3.UP).normalized()
			var y=z.cross(x)
			im.surface_set_color(part[1])
			for i in 10:
				im.surface_add_vertex(s[0]+z*(.34-part[0]))
				for a in [TAU*i/10.,TAU*(i+1)/10.]: im.surface_add_vertex(s[0]+z*(.34-part[0])+(x*cos(a)+y*sin(a))*part[0])
	if sky_path.size()>2:
		var part=[]
		for q in sky_path: part.append(q[0])
		var low=[]
		for q in part: low.append(q+(q-eye_).normalized()*.12)
		strip(im,low,.34,ink,eye_)
		strip(im,part,.27,Color("ffe14a"),eye_)
		var top=[]
		for q in part: top.append(q-(q-eye_).normalized()*.08)
		strip(im,top,.11,Color.WHITE,eye_)
	if road!=null:
		var P=road.rail.pts
		var born=minf(1.,road.age*3.2)
		var fade=clampf((7.5-road.age)*1.5,0.,1.)
		var part=[]
		for i in P.size(): if float(i)/(P.size()-1)<=born and (P[i].distance_to(eye_)>2. or part.size()>0): part.append(P[i]-Vector3(0,.06,0))
		if part.size()>1 and (fade>=1. or int(t*16.)%2):
			var low=[]
			for q in part: low.append(q+(q-eye_).normalized()*.12)
			strip(im,low,.27,ink,eye_,false)
			strip(im,part,.20,Color("7ff4ff"),eye_,false)
			var top=[]
			for q in part: top.append(q-(q-eye_).normalized()*.08)
			strip(im,top,.08,Color.WHITE,eye_,false)
			for i in range(0,part.size()-1,2):
				var o=part[i]+Vector3(0,.9+.12*sin(t*5.+i),0)
				var x=(eye_-o).cross(Vector3.UP).normalized()*.10
				im.surface_set_color(Color("ffe14a"))
				for v in [o+Vector3(0,.16,0),o+x,o-x,o-Vector3(0,.16,0),o-x,o+x]: im.surface_add_vertex(v)
	if staged and duo.orb_r>0.:
		# 온 동네 창문의 불빛이 둘에게 모여든다.
		var q=(1.-fin/FIN)/.66
		var c1=duo.orb
		for i in 90:
			var h=fposmod(sin(i*51.7)*437.5,1.)
			var u=fposmod(h+q*1.8,1.)
			var a=i*2.399
			var away=(1.-u*u)*(4.+h*6.)
			var o=c1+Vector3(cos(a+u*2.)*away,(h-.35)*away*.9,sin(a+u*2.)*away)
			if o.distance_to(eye_)<1.7: continue
			var z=(eye_-o).normalized()
			var x=z.cross(Vector3.UP).normalized()*(.04+.05*u)
			var y=x.cross(z)
			im.surface_set_color([Color("fff2a8"),Color("ffffff"),Color("7ff4ff")][i%3])
			for v in [-x-y,x-y,x+y,-x-y,x+y,-x+y]: im.surface_add_vertex(o+v)
		var big=duo.orb_r
		for layer in [[big+.10,Color("ffe14a")],[big,Color.WHITE]]:
			for i in 14:
				var z_=(eye_-c1).normalized()
				var x_=z_.cross(Vector3.UP).normalized()
				var y_=x_.cross(z_)
				im.surface_set_color(layer[1])
				for v in [Vector2.ZERO,Vector2(cos(TAU*i/14.),sin(TAU*i/14.)),Vector2(cos(TAU*(i+1)/14.),sin(TAU*(i+1)/14.))]: im.surface_add_vertex(c1+(x_*v.x+y_*v.y)*layer[0]*.78+z_*(.02 if layer[1]==Color.WHITE else 0.))
			var z=(eye_-c1).normalized()
			var x=z.cross(Vector3.UP).normalized()
			var y=x.cross(z)
			im.surface_set_color(layer[1])
			for i in 14:
				var a0=TAU*i/14.+q*9.
				var a1=TAU*(i+.42)/14.+q*9.
				im.surface_add_vertex(c1+(x*cos(a0)+y*sin(a0))*layer[0]*.75)
				im.surface_add_vertex(c1+(x*cos(a1)+y*sin(a1))*layer[0]*.75)
				im.surface_add_vertex(c1+(x*cos((a0+a1)*.5)+y*sin((a0+a1)*.5))*layer[0]*(1.35+.25*(i%2)))
	# 스쳐 가는 바람
	var R=game.rider
	var sp=R.v.length()
	var f=clampf((sp-12.)/12.,0.,1.) if game.mode=="play" else 0.
	if f>0.:
		var d=R.v/sp
		var x=d.cross(Vector3.UP).normalized()
		var y=x.cross(d)
		for i in 20:
			var h=fposmod(sin(i*78.23)*437.5,1.)
			var a=TAU*(i*.618)
			var z=fposmod(h*30.-t*sp*1.6,30.)-12.
			var o=R.pos+Vector3(0,1.2,0)+(x*cos(a)+y*sin(a)*.8)*(2.6+h*4.5)+d*z
			var l=d*(1.2+2.6*f)
			var s=l.normalized().cross((eye_-o).normalized()).normalized()*.025
			im.surface_set_color(Color(1,1,1,.75*f))
			for q in [o+s,o-s,o+l]: im.surface_add_vertex(q)
	im.surface_end()

func clear():
	saddle=0.
	guard=0.
	ink_hit=0.
	recoil=0.
	ride_=0.
	accent=0.
	bun.visible=false
	fun=""
	game.hero.mount=0.
	game.hero.touch=null
	game.hero.both=false
	game.hero.board.visible=true
	if staged: backstage(false)
	for f in foes:
		f.on=false
		f.o.visible=false
	boss=null
	chief=null
	for f in foes:
		f.cap=false
		f.open=0.
		if f.has("crown"): f.crown.visible=false
	shots.clear()
	spawn_t=3.
