extends Node3D
# 파트너, 몬스터, 진화, 번개와 충격 고리. 보드를 타는 동안 파트너가 알아서 싸우고, 플레이어는 들이받고 밟고 진화시킨다.
const Beast=preload("res://beast.gd")
const NAMES=["","찌릿","번개깨비","천둥깨비"]
const REACH=[0.,15.,19.,26.]
const WAIT=[0.,1.15,.8,.62]
const HURT=[0.,1.,2.,3.]
const LAST=[0.,0.,45.,32.]
# 검은 신호에 물든 동네 물건들. way는 움직이는 방식: hop 콩콩 fly 날기 rush 돌진 king 대왕
const HP={"box":3.,"light":3.,"phone":2.,"kick":6.,"vend":8.,"boss":70.}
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
const EVO=2.6
var evo=0.          # 진화 장면 남은 시간
var grown=0         # 진화하며 돋아난 부분 수
var five=0.         # 하이파이브
var glad=0.
var wind=0.         # 때리기 직전 웅크림
var gaze=Vector2.ZERO
var pal_blink=2.
var ear=Vector3.ZERO   # 귀와 꼬리가 늦게 따라오는 정도
var ear_v=Vector3.ZERO
var evo_from=1
var frame=0.
var pal_flip=0.     # 주인공이 묘기를 하면 따라 돈다
var pal_hop=0.
var cut=0.          # 컷인 남은 시간
var cut_who=0
var t=0.

func setup(g):
	game=g
	for i in 3:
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
			foes.append({"o":b,"k":q[0],"on":false,"p":Vector3.ZERO,"v":Vector3.ZERO,"hp":0.,"t":0.,"yaw":0.,"dead":0.,"free":0.,"phase":0,"hit":0.,"act":0.,"cool":0.,"size":1.,"y":0.,"ramt":0.})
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

func center(f): return f.p+Vector3(0,MID[f.k]*f.size,0)
func wide(f): return WIDE[f.k]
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
		game.tell("%s(으)로 진화할 수 있어!"%NAMES[stage+1])
		game.audio.hit("ready",-6.)

func evolve():
	# 달리는 중에 바로 진화한다.
	if evo>0.: return
	if gauge<100. or stage>=3: return command()
	evo_from=stage
	stage+=1
	gauge=0.
	power=LAST[stage]
	evo=EVO
	cut=1.0
	cut_who=0
	game.audio.voice("hero_evo",-4.)
	game.audio.jingle()
	wait=.3
	game.slowmo=2.25
	game.hero.play("cast")
	game.hero.shout=1.6
	grown=0
	game.audio.hit("evolve",-3.)
	game.buzz(120)
	for i in 3: rings.append([pal_at,Vector3.UP,-.18*i,.7,5.+i*2.,["ffe14a","7ff4ff","ff5fa8"][i],.35])

func command():
	if call_t>0.: return
	var f=near(pal_at,REACH[stage]+10.)
	game.hero.play("throw")
	game.hero.shout=.5
	if f==null:
		game.shout("찌릿?",["","7ff4ff","ffe14a","ff9ad0"][stage],.8)
		call_t=.8
		return
	call_t=2.6-.4*stage
	cut=.55
	cut_who=stage
	game.audio.voice("hero_go%d"%(randi()%2),-6.)
	game.shout(["","가라!","후려쳐!","천둥이다!"][stage],"ffe14a",1.2)
	attack(f,2.)
	game.audio.voice("pal%d"%stage,-5.)

func attack(f,mul=1.):
	swing=1.
	beat+=1
	var a=pal_at+Vector3(0,[0.,.9,1.5,2.6][stage],0)
	var list=[f]
	var n=[0,1,2,3][stage]+(1 if mul>1. else 0)
	for i in n-1:
		var g=near(center(f),9.,list)
		if g!=null: list.append(g)
	for g in list:
		var c=center(g)
		if stage==3:
			bolts.append([jag(c+Vector3(randf_range(-3,3),17,randf_range(-3,3)),g.p,1.5),0.,.26,.4,"ffffff"])
			rings.append([g.p+Vector3(0,.12,0),Vector3.UP,0.,.4,3.6,"7ff4ff",.3])
		if stage>1:
			var mid=a.lerp(c,randf_range(.35,.65))
			bolts.append([jag(mid,mid+Vector3(randf_range(-2,2),randf_range(-.5,1.5),randf_range(-2,2)),.3),0.,.14,.07,"ffffff"])
		bolts.append([jag(a,c,.55),0.,.2,[0.,.13,.2,.24][stage],["","7ff4ff","ffe14a","ff9ad0"][stage]])
		a=c
		strike(g,HURT[stage]*mul,(c-pal_at)*Vector3(1,0,1))
	lights.append([pal_at+Vector3(0,1,0),9.,"9ff2ff",0.,.25])
	game.audio.hit(["","zap","zap","thunder"][stage],[0.,-9.,-7.,-6.][stage],randf_range(.92,1.1)*(1.12-.1*stage))

func strike(f,n,dir,ram=false):
	if not f.on or f.dead>0.: return
	f.hp-=n
	f.hit=1.
	hits+=1
	hits_t=2.4
	var c=center(f)
	dir=dir.normalized() if dir.length()>.01 else Vector3.FORWARD
	if f.k!="boss": f.v+=dir*(10. if ram else 3.5)
	game.pop(c+Vector3(randf_range(-.4,.4),wide(f)*.6,0),"%d"%int(ceil(n*10.+randf()*3.)),"ffe14a" if not ram else "ff7a5a",1.+.25*n)
	game.stars(c,5+int(n*2),dir)
	game.burst(c+(game.cam_at-c).normalized()*wide(f)*.8,1.1+.45*n,Color("ffffff") if not ram else Color("ffd0a0"))
	rings.append([c,(game.cam_at-c).normalized(),0.,.24,1.3+n*.5,"ffffff",.3])
	lights.append([c,7.,"ffe9a0",0.,.2])
	if f.hp<=0.: down_(f,dir,ram)
	elif ram or n>=3.: game.stop=maxf(game.stop,.05)

func down_(f,dir,ram):
	f.dead=.001
	f.v=dir*(17. if ram else 9.)+Vector3.UP*(9. if ram else 7.)
	kills+=1
	f.free=0.
	glad=1.2
	game.hero.glad=.8
	var big=f.k=="boss"
	fill(GAIN[f.k])
	game.base+=PRIZE[f.k]
	game.combo.append(NAME[f.k]+(" 박치기" if ram else " 격파"))
	game.rest=0.
	game.rider.spirit=minf(100.,game.rider.spirit+18.)
	game.shout(["쾅!","펑!","빠악!"][randi()%3] if not big else "콰과광!","ffe14a" if not ram else "ff7a5a",1.3 if not big else 2.2)
	game.stop=maxf(game.stop,.09 if not big else .3)
	game.shake=maxf(game.shake,.6 if not big else 1.6)
	game.audio.hit("bam",-4.,randf_range(.92,1.08))
	game.audio.voice("die_"+f.k,-6.)
	game.buzz(40 if not big else 300)
	rings.append([center(f),Vector3.UP,0.,.45,4.5 if not big else 16.,"ff9ad0",.4])
	if big:
		boss=null
		boss_due=kills+16
		game.slowmo=1.2
		game.tell("먹통대왕을 물리쳤다! 번개동에 불이 돌아왔다!")
		game.crowd.cheer()
		game.crowd.cheer()
		high_five()

func clean(f,v):
	for i in 2: f.o.body.get_surface_override_material(i).set_shader_parameter("clean",v)

func high_five():
	if five<=0. and evo<=0.: five=1.2

func wake(k,p):
	for f in foes:
		if f.k==k and not f.on:
			f.on=true
			f.p=p
			f.y=p.y
			f.v=Vector3.ZERO
			f.hp=HP[k]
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
	if boss==null and kills>=boss_due and spawn_t<1.:
		var o=lair(p)
		if o.distance_to(p)>7.:
			boss=wake("boss",o)
			spawn_t=6.
			game.tell("먹통대왕이 나타났다!")
			game.shout("크아앙!","ff5a7a",1.8)
			game.audio.hit("roar",-4.)
			game.shake=1.
			return
	if spawn_t>0. or alive()>=(5 if boss==null else 3): return
	spawn_t=randf_range(1.6,3.4)
	var spots=game.town.dens.filter(func(q):
		var d=q.distance_to(p)
		return d>9. and d<44. and near(q,4.)==null)
	if spots.is_empty(): return
	spots.sort_custom(func(a,b): return a.distance_to(p)<b.distance_to(p))
	var q=spots[randi()%mini(4,spots.size())]+Vector3(randf_range(-2,2),0,randf_range(-2,2))
	var r=randf()
	var k="box" if r<.30 else ("light" if r<.52 or kills<2 else ("phone" if r<.76 or kills<4 else ("kick" if r<.91 or kills<7 else "vend")))
	wake(k,q)

func floor_(p,y):
	var h=game.rider.ray(p+Vector3(0,2.2,0),p-Vector3(0,5,0))
	return h.position.y if h!=null and h.normal.y>.6 else y

func hurt_rider(from):
	if hurt_t>0. or game.mode!="play": return
	hurt_t=1.6
	game.rider.knock(game.rider.pos-from)

func foe(f,dt,i):
	var o=f.o
	var R=game.rider
	f.t+=dt
	f.cool-=dt
	f.ramt-=dt
	f.hit=maxf(0.,f.hit-dt*6.)
	o.shade("flash",f.hit*.7)
	if f.dead>0.: return freed(f,dt)
	var d=R.pos-f.p
	var flat=Vector3(d.x,0,d.z)
	var l=flat.length()
	if d.length()>62. and f.k!="boss":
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
	if f.t>.6 and not f.get("seen",false) and d.length()<17. and f.k!="boss":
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
	match way:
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
	if f.t<.6: goal=Vector3.ZERO
	f.v=f.v.lerp(goal,1.-exp(-dt*(4. if way!="rush" else 5.)))
	var was=f.p
	f.p+=f.v*dt
	if way!="fly":
		f.p.x=clampf(f.p.x,-44.,44.)
		var h=floor_(f.p,f.y)
		if absf(h-f.y)>1.3: f.p=Vector3(was.x,f.y,was.z)
		else: f.y=h
		f.p.y=lerpf(f.p.y,f.y,1.-exp(-dt*14.))
	else: f.p.y=clampf(f.p.y,-2.,R.pos.y+9.)
	# 모습
	o.position=f.p
	o.rotation=Vector3(0,f.yaw,0)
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
			var hurt_=1.-f.hp/HP.boss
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
	# 부딪힘
	if game.mode!="play" or f.t<.6: return
	var c=center(f)
	var gap=(R.pos+R.up*.7).distance_to(c)
	var sp=R.v.length()
	if gap<wide(f)+.75 and f.ramt<=0.:
		var dir=R.v if sp>1. else -d
		if R.boost>0. or sp>15. and f.k!="boss":
			f.ramt=.45
			strike(f,5. if R.boost>0. else 3.,dir,true)
			game.stop=maxf(game.stop,.11 if R.boost>0. else .07)
			game.shake=maxf(game.shake,.7)
			game.kick=1.
			game.buzz(50)
			game.audio.hit("bam",-3.,1.15)
			fill(5.)
			game.shout("박치기!" if R.boost>0. else "퍽!","ff7a5a",1.4)
			if f.k=="boss": R.v=-R.v*.4+Vector3.UP*5.; R.state="air"; R.free=.3; R.cool=.3; R.boost=0.
		elif R.state=="air" and R.v.y<-1. and R.pos.y>c.y-.1:
			f.ramt=.4
			strike(f,3.,Vector3(R.v.x,0,R.v.z)*.3,true)
			R.bounce(13.)
			game.stop=maxf(game.stop,.08)
			game.shout("콩!","ffe14a",1.3)
			game.audio.hit("bam",-5.,1.3)
			fill(5.)
		elif way!="hop" or sp<9.: hurt_rider(f.p)
		else:
			f.ramt=.4
			strike(f,1.,dir,true)

func throw(a,b):
	var tt=clampf(a.distance_to(b)/16.,.7,1.5)
	shots.append([a,(b-a)/tt+Vector3(0,6.*tt,0),0.,tt])

func jag(a,b,wild):
	var n=maxi(4,int(a.distance_to(b)/1.1))
	var out=[a]
	for i in range(1,n): out.append(a.lerp(b,float(i)/n)+Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*wild*minf(1.,a.distance_to(b)*.2))
	out.append(b)
	return out

# 물리친 뒤: 날아가며 먹물이 벗겨지고, 원래 물건으로 제자리에 내려선다.
func freed(f,dt):
	var o=f.o
	var big=f.k=="boss"
	f.dead+=dt
	var a=.42 if not big else .9
	if f.free<=0.:
		f.v.y-=20.*dt
		f.p+=f.v*dt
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

func pal(dt):
	var R=game.rider
	var H=game.hero
	var real=dt/maxf(.05,game.pace_now)
	var show=stage
	var q=1.
	if evo>0.:
		evo=maxf(0.,evo-real)
		q=1.-evo/EVO
		show=stage if q>.24 else evo_from
	for i in range(1,4): pals[i].visible=i==show and (evo>0. or (pal_at+Vector3(0,.6,0)).distance_to(game.cam_at)>[0.,1.2,1.5,2.4][show])
	var o=pals[show]
	var f=near(pal_at,REACH[stage])
	var swing_=pow(swing,1.5)
	swing=maxf(0.,swing-dt*3.4)
	five=maxf(0.,five-dt)
	glad-=dt
	pal_blink-=dt
	if pal_blink<-.1: pal_blink=randf_range(1.5,4.)
	var side=-1. if sin(t*.23)>-.6 else 1.
	# 화면에서 늘 주인공 옆에 보이게, 카메라를 가리지 않게
	var cx=Vector3(cos(game.yaw),0,-sin(game.yaw))
	var cz=Vector3(sin(game.yaw),0,cos(game.yaw))
	var tall=game.hud.size.y>game.hud.size.x   # 세로 화면은 폭이 좁다
	var goal=R.pos+cx*side*[0.,1.4,1.75,2.9][show]*(.72 if tall else 1.)-cz*[0.,.3,.6,1.8][show]*(2. if tall else 1.)+R.n*.3*float(R.on_wall())+Vector3(0,[0.,.28,.2,.7][show],0)
	if game.mode=="title": goal=R.pos+(Vector3(.62,.02,-1.35) if tall else Vector3(-.35,.02,-1.45))
	if five>0.:
		H.high=.1
		H.high_side=signf((H.global_basis.inverse()*(pal_at-R.pos)).z+.001)
		H.glad=.3
		goal=R.pos+cx*side*[0.,.85,.95,1.6][show]+Vector3(0,[0.,.55,.2,-.2][show],0)
	if swing>0. and f!=null: goal=goal.lerp(f.p,.3*swing_)
	if pal_at.distance_to(goal)>14.: pal_at=goal
	var was=pal_at
	pal_at=pal_at.lerp(goal,1.-exp(-dt*(9.+R.v.length()*.35)))
	var vel=(pal_at-was)/maxf(dt,.0001)
	var face=atan2(R.ahead.x,R.ahead.z) if R.v.length()>2. else pal_yaw
	var eye_=H.global_position+Vector3(0,1.3,0)
	if f!=null:
		face=atan2(f.p.x-pal_at.x,f.p.z-pal_at.z)
		eye_=center(f)
	elif glad>0. or five>0.: face=atan2(R.pos.x-pal_at.x,R.pos.z-pal_at.z)
	if game.mode=="title":
		face=atan2(game.cam_at.x-pal_at.x,game.cam_at.z-pal_at.z)
		eye_=game.cam_at
	if evo>0.:
		face=atan2(game.cam_at.x-pal_at.x,game.cam_at.z-pal_at.z)
		eye_=game.cam_at
	pal_yaw=lerp_angle(pal_yaw,face,1.-exp(-real*11.))
	H.gaze_at=center(f) if f!=null else (pal_at+Vector3(0,[0.,.7,1.3,2.2][show],0) if glad>0. or five>0. or sin(t*.5)>.6 else null)
	var sp=clampf(R.v.length()/18.,0.,1.)
	o.position=pal_at+Vector3(0,sin(t*3.)*.07,0)
	o.rotation=Vector3(sp*.22*float(evo<=0.),pal_yaw+(TAU*2.*smoothstep(.0,.55,q) if evo>0. else 0.),R.lean*-.3)
	var happy=glad>0. or five>0. or evo>0. and q>.8
	var hop=absf(sin(t*13.))*.16*float(glad>0. and f==null)
	o.position.y+=hop
	var whip=sin(minf(1.,swing)*PI*1.6)*swing
	o.scale=Vector3(1.+.12*wind-.14*whip,1.-.20*wind+.22*whip,1.+.12*wind-.14*whip)
	o.position.y-=.05*wind
	pal_flip=maxf(0.,pal_flip-dt*1.9)
	pal_hop=maxf(0.,pal_hop-dt*2.2)
	var fe=1.-pal_flip
	fe=fe*fe*(3.-2.*fe)
	var trick=[Vector3(1,0,0),Vector3(0,0,1),Vector3(0,1,0),Vector3(1,.4,0)][R.spins%4].normalized() if pal_flip>0. else Vector3.UP
	o.position.y+=.55*sin(pal_hop*PI)+.45*sin(pal_flip*PI)
	# 곧게 달릴 때는 좌우로 파도 타듯 누빈다.
	o.position+=cx*sin(t*2.6)*.16*sp
	o.rotation.z+=cos(t*2.6)*-.20*sp
	o.rotation.x+=-.28*wind+.40*whip
	if pal_flip>0.:
		var mid=Vector3(0,[0.,.55,1.,1.6][show],0)
		var B=Basis(trick,TAU*fe)*o.transform.basis
		o.transform=Transform3D(B,o.position+mid-B*mid)
	# 표정과 눈
	o.shade("cell",1. if happy or pal_blink<0. else (2. if f!=null or swing>0. else (3. if R.stun>0. or R.state=="air" and R.airtime>1. else 0.)))
	var g=(Basis(Vector3.UP,pal_yaw).inverse()*(eye_-pal_at-Vector3(0,[0.,.65,1.35,2.2][show],0))).normalized()
	gaze=gaze.lerp(Vector2(g.x,-g.y),1.-exp(-real*8.))
	o.shade("gaze",gaze*.9)
	# 귀와 꼬리는 늦게 따라온다.
	var pull=(Basis(Vector3.UP,pal_yaw).inverse()*(vel-R.v*.6))*.05+Vector3(0,-vel.y*.02,-sp*.7)
	ear_v+=((pull.limit_length(1.)-ear)*90.-ear_v*8.)*minf(dt,.03)
	ear=(ear+ear_v*minf(dt,.03)).limit_length(1.4)
	pose_pal(o,show,sp,swing_,happy)
	# 진화 장면: 빛 속의 그림자에서 뿔, 팔, 귀, 날개가 차례로 돋고 마지막에 자세를 잡는다.
	if evo>0.:
		var glow=Color("bff8ff")
		if q<=.24:
			o.shade("tint",Color(glow.r,glow.g,glow.b,smoothstep(0.,.10,q)))
			o.scale*=1.-.55*smoothstep(.10,.24,q)
		else:
			o.shade("tint",Color(glow.r,glow.g,glow.b,1.-smoothstep(.78,.84,q)))
			o.shade("flash",maxf(0.,1.-absf(q-.80)*14.))
			o.scale*=lerpf(.45,1.,smoothstep(.24,.42,q))*(1.+.18*maxf(0.,1.-absf(q-.82)*9.))
			var order=[[],[],[[10],[2,3],[8,9],[4,5],[6,7]],[[10],[2,3],[11,12,4,5],[6,9],[7,8]]][show]
			for n in order.size():
				var at_=.38+n*.075
				var k=clampf((q-at_)/.06,0.,1.)
				if n>=grown and q>at_:
					grown=n+1
					rings.append([pal_at+Vector3(0,.4+.35*show,0),Vector3.UP,0.,.35,2.2+.5*show,["ffe14a","7ff4ff","ff9ad0","ffffff","ffe14a"][n],.3])
					game.audio.hit("zap",-15.,.8+.15*n)
				var e=k*(1.+.35*sin(k*PI))
				for i in order[n]: o.sk.set_bone_pose_scale(i,Vector3.ONE*maxf(.001,e))
			if q>.80 and grown<9:
				grown=9
				game.stars(pal_at+Vector3(0,1.,0),16,Vector3.UP*.4)
				game.burst(pal_at+Vector3(0,.4+.45*show,0)-(game.cam_at-pal_at).normalized()*(1.+.5*show),1.6+.7*show,Color("ffe14a"))
				game.audio.hit("thunder",-9.,1.2)
				game.audio.voice("pal%d"%stage,-2.)
				game.shake=maxf(game.shake,.6)
				glad=1.4
	else:
		o.shade("tint",Color(0,0,0,0))
		o.shade("flash",0.)
	if five>0. and five-dt<=.62 and five>.62:
		var p=(pal_at+H.global_position)*.5+Vector3(0,[0.,1.05,1.5,1.9][show],0)
		game.burst(p,.62,Color("ffe14a"))
		game.shout("짝!","ffe14a",1.1)
		game.audio.hit("clap",-5.)
	if game.mode!="play": return
	if stage>1 and evo<=0.:
		power-=dt
		if power<=0.:
			stage=1
			power=0.
			game.tell("찌릿으로 돌아왔다. 게이지를 다시 채우자!")
			game.puff(pal_at+Vector3(0,.8,0),24,Color("ffffff"),5.,.4)
			rings.append([pal_at,Vector3.UP,0.,.5,4.,"7ff4ff",.3])
	wait-=dt
	wind=clampf(1.-wait/.22,0.,1.) if f!=null and wait>0. and evo<=0. else maxf(0.,wind-dt*9.)
	if wait<=0. and f!=null and evo<=0.:
		wait=WAIT[stage]*(1. if f.k!="boss" else .85)
		attack(f)

func pose_pal(o,show,sp,swing_,happy):
	var w=sin(t*11.)
	var Z=Vector3.ZERO
	var up=clampf(five*3.,0.,1.)*clampf((1.2-five)*6.,0.,1.)
	var cheer=float(happy)*(.6+.4*sin(t*14.))
	if evo>0. and 1.-evo/EVO>.78: cheer=1.
	var e=ear
	if show==1:
		o.put(0,Z,Vector3(.1*sp,0,0),Vector3(1.+w*.015,1.-w*.02,1.+w*.015))
		o.put(1,Vector3(0,.012*w,.03*sp-.10*swing_),Vector3(-.10-.45*swing_,sin(t*1.3)*.12,sin(t*2.)*.06),Vector3(1.-w*.01,1.+w*.012,1.))
		for i in 2:
			var s=1. if i else -1.
			o.put(2+i,Z,Vector3(-.3*sp-2.2*swing_-2.4*maxf(up*float(i==0),cheer*.9),0,s*(.25+.4*sp+.12*sin(t*7.+i))))
			o.put(8+i,Z,Vector3(e.z*1.1+.1*w*.4,0,s*(.10*sin(t*2.6+i)+.35*cheer-e.y*.5)-e.x*.8))
		for i in 2: o.put(4+i)
		o.put(6,Z,Vector3(.15-e.z*.2,sin(t*(6.+14.*float(happy)))*(.3+.4*cheer),0))
		o.put(7,Z,Vector3(-.12*sp,0,0))
		o.put(10,Z,Vector3(.05*w,0,0))
	elif show==2:
		o.put(0,Vector3(0,.012*w,0),Vector3(.22*sp+.35*swing_,.5*sin(swing*PI),0))
		o.put(1,Vector3(0,.012*w,.05*sp),Vector3(-.2*sp,sin(t*1.1)*.12,0))
		o.put(2,Vector3(0,0,0),Vector3(.35+.3*sp-2.5*maxf(up,cheer),0,-.25-.1*w))
		o.put(3,Vector3(0,0,0),Vector3(.2+.15*sin(t*3.)-3.1*sin(swing*PI)*.9-2.3*cheer,0,.18))
		for i in 2: o.put(4+i,Z,Vector3((.55*sp+.12)*(1. if i else -.5)+.18*sin(t*4.+i*2.5),0,(1. if i else -1.)*.06))
		o.put(6,Z,Vector3(-e.z*.2,sin(t*(5.+10.*float(happy)))*.35,0))
		o.put(7,Z,Vector3(.10+.12*sin(t*9.)+.5*(1.-sp),sin(t*6.)*.15,0))
		for i in 2: o.put(8+i,Z,Vector3(e.z*.5,(1. if i else -1.)*.1*sin(t*3.),(1. if i else -1.)*(.10*sin(t*2.2+i)+.3*cheer-.35*float(stage==2 and power<8.)-e.y*.5)))
		o.put(10)
	else:
		var flap=sin(t*7.)
		var m=Vector3(0,.05*flap,0)
		o.put(0,m,Vector3(.25*sp,.0,0),Vector3(1.+.012*w,1.,1.+.012*w))
		o.put(1,m+Vector3(0,0,.06*sp),Vector3(-.22*sp-.15*swing_,sin(t*1.1)*.12,0))
		for i in 2: o.put(2+i,m,Vector3(.25*sp-2.5*swing_-2.5*maxf(up*float(i==0),cheer),0,(1. if i else -1.)*(.10+.08*flap+.25*cheer)))
		for i in 2: o.put(4+i,m,Vector3((.45*sp+.08)*(1. if i else .3)+.12*sin(t*3.+i*2.),0,(1. if i else -1.)*.05))
		o.put(6,m,Vector3(0,sin(t*4.)*.3,0))
		for i in 2: o.put(7+i,m,Vector3(0,(1. if i else -1.)*(.2+.3*flap),(1. if i else -1.)*(.2*flap+.25*cheer)))
		o.put(9,m,Vector3(0,0,t*.7),Vector3.ONE*(1.+.12*swing_))
		o.put(10,m)
		for i in 2: o.put(11+i,m,Vector3(e.z*.4,0,(1. if i else -1.)*(.08*sin(t*2.)+.2*cheer)))

func run(dt):
	cut=maxf(0.,cut-dt/maxf(.05,game.pace_now))
	game.dim=lerpf(game.dim,.74 if evo>.25 else 0.,1.-exp(-dt/maxf(.05,game.pace_now)*7.))
	t+=dt
	frame+=dt
	var on_beat=frame>=1./22.
	if on_beat: frame=0.
	for f in foes: f.o.held=not on_beat and f.dead<=0.
	for i in range(1,4): pals[i].held=not on_beat and evo<=0.
	call_t-=dt
	hurt_t-=dt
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
	for i in pts.size()-1:
		var d=(pts[i+1]-pts[i]).normalized()
		var s=d.cross((eye_-pts[i]).normalized()).normalized()
		var n=pts.size()-1.
		var w0=w*(1. if not taper else 1.-.65*i/n)
		var w1=w*(1. if not taper else 1.-.65*(i+1)/n)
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
				var u=x*cos(a)+y*sin(a)
				var v=x*cos(c)+y*sin(c)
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
	if evo>0.:
		var q=1.-evo/EVO
		var c0=pal_at+Vector3(0,.4+.45*stage,0)
		var z=(c0-eye_).normalized()
		var x=z.cross(Vector3.UP).normalized()
		var y=x.cross(z)
		var o=c0+z*(2.6+stage)
		var big=26.*smoothstep(.04,.22,q)*smoothstep(0.,.08,1.-q)
		var spin=Time.get_ticks_msec()*.0009
		var P=[["7ff4ff","2f6fd8"],["ffe14a","ff8a3a"],["ff9ad0","7a4ae0"]][stage-1]
		for i in 32:
			var a0=TAU*i/32.+spin
			var a1=TAU*(i+.55+.3*(i%3)/3.)/32.+spin
			var col=Color(P[i%2])
			im.surface_set_color(col)
			im.surface_add_vertex(o)
			im.surface_set_color(Color(col.r,col.g,col.b,.55 if i%4==3 else 1.))
			im.surface_add_vertex(o+(x*cos(a0)+y*sin(a0))*big)
			im.surface_add_vertex(o+(x*cos(a1)+y*sin(a1))*big)
		# 떠오르는 네모 불빛들: 동네 창문이 힘을 보태 준다.
		for i in 40:
			var h=fposmod(sin(i*51.7)*437.5,1.)
			var a=i*2.399
			var u=fposmod(h+q*2.2,1.)
			var at_=o-z*(.8+h)+x*cos(a)*(1.5+h*5.)+y*(u*9.-4.)
			var s=.07+.10*h
			im.surface_set_color(Color("fff2a8") if i%3 else Color("ffffff"))
			for v in [-x-y,x-y,x+y,-x-y,x+y,-x+y]: im.surface_add_vertex(at_+v*s)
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
	for f in foes:
		f.on=false
		f.o.visible=false
	boss=null
	shots.clear()
	spawn_t=3.
