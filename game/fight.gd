extends Node3D
# 파트너, 몬스터, 진화, 번개와 충격 고리. 보드를 타는 동안 파트너가 알아서 싸우고, 플레이어는 들이받고 밟고 진화시킨다.
const Beast=preload("res://beast.gd")
const NAMES=["","찌릿","번개깨비","천둥깨비"]
const REACH=[0.,15.,19.,26.]
const WAIT=[0.,1.15,.8,.62]
const HURT=[0.,1.,2.,3.]
const LAST=[0.,0.,45.,32.]
const HP={"blob":3.,"bird":2.,"crab":7.,"boss":70.}
const NAME={"blob":"먹통이","bird":"삐딱새","crab":"고철게","boss":"먹통대왕"}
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
var evo=0.          # 진화 장면 남은 시간
var evo_from=1
var shotmesh
var t=0.

func setup(g):
	game=g
	for i in 3:
		var b=Beast.new()
		add_child(b)
		b.build("pal%d"%(i+1))
		b.visible=i==0
		pals.append(b)
	for q in [["blob",5],["bird",3],["crab",2],["boss",1]]:
		for i in q[1]:
			var b=Beast.new()
			add_child(b)
			b.build(q[0])
			b.visible=false
			foes.append({"o":b,"k":q[0],"on":false,"p":Vector3.ZERO,"v":Vector3.ZERO,"hp":0.,"t":0.,"yaw":0.,"dead":0.,"hit":0.,"act":0.,"cool":0.,"size":1.,"y":0.,"ramt":0.})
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

func center(f): return f.p+Vector3(0,{"blob":.6,"bird":0.,"crab":.9,"boss":1.9}[f.k]*f.size,0)
func wide(f): return {"blob":.75,"bird":.6,"crab":1.2,"boss":2.2}[f.k]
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
	evo=1.7
	wait=.3
	game.slowmo=1.45
	game.hero.play("cast")
	game.hero.shout=1.2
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
	game.shout(["","가라!","후려쳐!","천둥이다!"][stage],"ffe14a",1.2)
	attack(f,2.)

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
	game.stars(c,7+int(n*3),dir)
	rings.append([c,(game.cam_at-c).normalized(),0.,.24,1.3+n*.5,"ffffff",.3])
	lights.append([c,7.,"ffe9a0",0.,.2])
	if f.hp<=0.: down_(f,dir,ram)
	elif ram or n>=3.: game.stop=maxf(game.stop,.05)

func down_(f,dir,ram):
	f.dead=.001
	f.v=dir*(17. if ram else 9.)+Vector3.UP*(9. if ram else 7.)
	kills+=1
	var big=f.k=="boss"
	fill({"blob":14.,"bird":12.,"crab":26.,"boss":100.}[f.k])
	game.base+={"blob":200,"bird":220,"crab":500,"boss":5000}[f.k]
	game.combo.append(NAME[f.k]+(" 박치기" if ram else " 격파"))
	game.rest=0.
	game.rider.spirit=minf(100.,game.rider.spirit+18.)
	game.shout(["쾅!","펑!","빠악!"][randi()%3] if not big else "콰과광!","ffe14a" if not ram else "ff7a5a",1.3 if not big else 2.2)
	game.stop=maxf(game.stop,.09 if not big else .3)
	game.shake=maxf(game.shake,.6 if not big else 1.6)
	game.audio.hit("bam",-4.,randf_range(.92,1.08))
	game.buzz(40 if not big else 300)
	rings.append([center(f),Vector3.UP,0.,.45,4.5 if not big else 16.,"ff9ad0",.4])
	if big:
		boss=null
		boss_due=kills+16
		game.slowmo=1.2
		game.tell("먹통대왕을 물리쳤다! 번개동에 불이 돌아왔다!")
		game.crowd.cheer()
		game.crowd.cheer()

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
			f.o.shade("flash",0.)
			game.puff(p+Vector3(0,.3,0),12 if k!="boss" else 40,Color("3a2478"),3. if k!="boss" else 8.,.4)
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
	var k="blob" if r<.55 or kills<2 else ("bird" if r<.82 or kills<5 else "crab")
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
	if f.dead>0.:
		f.dead+=dt
		f.v.y-=20.*dt
		f.p+=f.v*dt
		o.position=f.p
		o.rotation+=Vector3(9,3,7)*dt*(1. if f.k!="boss" else .15)
		o.scale=Vector3.ONE*maxf(.01,1.-f.dead/(.75 if f.k!="boss" else 1.4))
		if f.dead>(.7 if f.k!="boss" else 1.3):
			game.puff(f.p+Vector3(0,.5,0),16 if f.k!="boss" else 60,Color("ff9ad0"),6.,.3)
			game.puff(f.p+Vector3(0,.5,0),10,Color("ffffff"),4.,.2)
			rings.append([f.p,Vector3.UP,0.,.4,3.,"ffffff",.3])
			f.on=false
			o.visible=false
			o.rotation=Vector3.ZERO
		return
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
	var born=smoothstep(0.,.6,f.t)
	f.yaw=lerp_angle(f.yaw,atan2(d.x,d.z),1.-exp(-dt*4.))
	var ph=f.t*({"blob":5.,"bird":11.,"crab":9.,"boss":2.2}[f.k])
	var goal=Vector3.ZERO
	var chase=l<20. and absf(d.y)<6.
	match f.k:
		"blob":
			if chase: goal=flat.normalized()*3.2*maxf(0.,sin(ph))
		"bird":
			var a=f.t*.7+i
			var to=R.pos+Vector3(cos(a)*4.5,2.2+sin(f.t*2.)*.5,sin(a)*4.5)-f.p
			goal=to.limit_length(6.) if d.length()<26. else Vector3(cos(a)*2.,sin(f.t)*.4,sin(a)*2.)
			if f.cool<=0. and l<9.:
				f.act=1.
				f.cool=4.
				f.v+=(R.pos+Vector3(0,.6,0)-f.p).normalized()*11.
			f.act=maxf(0.,f.act-dt)
			if f.act>0.: goal=f.v
		"crab":
			f.act-=dt
			if f.cool<=0. and chase and l>3.:
				f.act=1.5
				f.cool=5.
				f.dir=flat.normalized()
				game.pop(center(f)+Vector3(0,1.4,0),"!","ff5a5a",2.2)
			if f.act>0.: goal=f.dir*(11. if f.act<1. else -1.)
			elif chase: goal=flat.normalized().rotated(Vector3.UP,1.2)*1.6
		"boss":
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
	f.v=f.v.lerp(goal,1.-exp(-dt*(4. if f.k!="crab" else 5.)))
	var was=f.p
	f.p+=f.v*dt*(1. if f.k=="bird" else 1.)
	if f.k!="bird":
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
	o.scale=Vector3(sq,2.-sq,sq)*maxf(.02,born)*f.size
	match f.k:
		"blob":
			var h=maxf(0.,sin(ph))*float(chase)
			var s=sin(ph*1.)*.12
			o.position.y+=h*.55
			o.put(0,Z,Vector3(0,0,sin(ph*.5)*.07),Vector3(1.-s,1.+s*1.2,1.-s))
			o.put(1,Vector3(0,s*.3+h*.05,0),Vector3(-.1,sin(f.t*1.7)*.12,sin(f.t*3.)*.06))
			for j in 2: o.put(2+j,Vector3(0,.25+h*.4+sin(ph+j*2.)*.12,0),Vector3(-h*1.2,0,0))
		"bird":
			o.rotation.x=clampf(-f.v.y*.06,-.6,.6)+.12
			o.rotation.z=sin(f.t*2.)*.2
			for j in 2: o.put(1+j,Z,Vector3(0,0,sin(ph)*(.75 if j else -.75)))
		"crab":
			var go=f.v.length()
			o.put(0,Vector3(0,absf(sin(ph*maxf(.4,go*.25)))*.08,0),Vector3(0,0,sin(ph)*.05))
			for j in 2: o.put(1+j,Vector3(0,.1*sin(ph*.5+j*3.),.2*float(f.act>0.)),Vector3(-.5*float(f.act>1.)-.2*sin(ph*.5+j*3.),0,0))
			for j in 2: o.put(3+j,Vector3(0,maxf(0.,sin(ph*1.6+j*3.))*.12,0),Vector3(0,sin(ph*1.6+j*3.)*.12,0))
		"boss":
			var up=clampf(f.act*2.4,0.,1.) if f.get("slam",false) else 0.
			o.put(0,Z,Vector3(-.1*up,0,sin(ph)*.03),Vector3(1.+sin(ph)*.03-up*.08,1.-sin(ph)*.03+up*.12,1.+sin(ph)*.03))
			o.put(1,Vector3(0,up*.3-sin(ph)*.05,0),Vector3(-.2*up,sin(f.t)*.1,sin(f.t*1.3)*.05))
			for j in 2: o.put(2+j,Vector3(0,up*2.8+sin(ph+j*2.)*.18,up*.3),Vector3(-1.2*up,0,0))
			o.put(4,Vector3(0,up*.4+sin(ph+1.)*.09,0),Vector3(0,f.t*.3,sin(f.t*2.)*.05))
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
		elif f.k!="blob" or sp<9.: hurt_rider(f.p)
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

func pal(dt):
	var R=game.rider
	var b=game.hero.global_basis
	var o=pals[stage]
	var show=stage
	if evo>0.:
		evo=maxf(0.,evo-dt/maxf(.05,game.pace_now))
		# 번쩍번쩍 두 모습이 섞이다가 새 모습이 된다.
		var q=1.-evo/1.7
		show=stage if q>.55 or int(q*26.)%2 else evo_from
		for i in range(1,4): pals[i].shade("flash",(.9 if q<.55 else maxf(0.,1.-(q-.55)*4.)))
	for i in range(1,4): pals[i].visible=i==show and (evo>0. or (pal_at+Vector3(0,.6,0)).distance_to(game.cam_at)>[0.,1.2,1.5,2.4][show])
	o=pals[show]
	var f=near(pal_at,REACH[stage])
	var swing_=pow(swing,1.5)
	swing=maxf(0.,swing-dt*3.4)
	var side=-1. if sin(t*.23)>-.6 else 1.
	# 화면에서 늘 주인공 옆에 보이게, 카메라를 가리지 않게
	var cx=Vector3(cos(game.yaw),0,-sin(game.yaw))
	var tall=game.hud.size.y>game.hud.size.x   # 세로 화면은 폭이 좁다
	var goal=R.pos+cx*side*[0.,1.35,1.8,2.9][show]*(.72 if tall else 1.)-Vector3(sin(game.yaw),0,cos(game.yaw))*[0.,.3,.6,1.8][show]*(2. if tall else 1.)+R.n*.3*float(R.on_wall())+Vector3(0,[0.,.3,.2,1.][show],0)
	if game.mode=="title": goal=R.pos+(Vector3(.55,.02,-1.5) if tall else Vector3(-.2,.02,-1.6))
	if swing>0. and f!=null: goal=goal.lerp(f.p,.3*swing_)
	if pal_at.distance_to(goal)>14.: pal_at=goal
	var was=pal_at
	pal_at=pal_at.lerp(goal,1.-exp(-dt*(9.+R.v.length()*.35)))
	var vel=(pal_at-was)/maxf(dt,.0001)
	var face=atan2(-b.z.x,-b.z.z) if R.v.length()>2. else pal_yaw
	if f!=null: face=atan2(f.p.x-pal_at.x,f.p.z-pal_at.z)
	if game.mode=="title": face=atan2(game.cam_at.x-pal_at.x,game.cam_at.z-pal_at.z)
	pal_yaw=lerp_angle(pal_yaw,face,1.-exp(-dt*11.))
	var sp=clampf(R.v.length()/18.,0.,1.)
	o.position=pal_at+Vector3(0,sin(t*3.)*.09,0)
	o.rotation=Vector3(sp*.3,pal_yaw+evo*9.*float(evo>.8),R.lean*-.3)
	o.scale=Vector3.ONE*(1.+.12*sin(minf(1.,swing)*PI))*(1.2 if evo>0. and evo<.75 else 1.)*(.88 if show==3 else 1.)
	var w=sin(t*11.)
	var Z=Vector3.ZERO
	if show==1:
		o.put(0,Z,Vector3(.1*sp,0,0),Vector3(1.+w*.015,1.-w*.015,1.))
		o.put(1,Vector3(0,.015*w,.05*sp-.12*swing_),Vector3(-.12-.5*swing_,sin(t*1.3)*.15,sin(t*2.)*.06))
		for i in 2: o.put(2+i,Z,Vector3(-.4*sp-2.6*swing_,0,(1. if i else -1.)*(.5+.5*sp+.12*sin(t*7.+i))))
		for i in 2: o.put(4+i)
		o.put(6,Z,Vector3(.2,sin(t*6.)*.4,0))
		o.put(7,Z,Vector3(-.12*sp,0,0))
	elif show==2:
		o.put(0,Vector3(0,.02*w,0),Vector3(.25*sp+.4*swing_,.5*sin(swing*PI),0))
		o.put(1,Vector3(0,.02*w,.08*sp),Vector3(-.2*sp,sin(t*1.1)*.12,0))
		o.put(2,Vector3(0,0,.05),Vector3(.5+.3*sp,0,-.5-.1*w))
		o.put(3,Vector3(0,0,.05),Vector3(.5+.2*sin(t*3.)-3.4*sin(swing*PI)*.9,0,.35))
		for i in 2: o.put(4+i,Vector3(0,.12,-.1*sp),Vector3(.7*sp+.25*sin(t*4.+i*2.5)+.2,0,0))
		o.put(6,Z,Vector3(0,sin(t*5.)*.35,0))
		o.put(7,Z,Vector3(.15+.12*sin(t*9.)-.3*sp,sin(t*6.)*.15,0))
	else:
		var flap=sin(t*7.)
		o.put(0,Vector3(0,.06*flap,0),Vector3(.3*sp,.0,0))
		o.put(1,Vector3(0,.06*flap,.1*sp),Vector3(-.22*sp-.15*swing_,sin(t*1.1)*.12,0))
		for i in 2: o.put(2+i,Vector3(0,.06*flap,0),Vector3(.35*sp-2.7*swing_,0,(1. if i else -1.)*(.55+.1*flap)))
		for i in 2: o.put(4+i,Vector3(0,.06*flap,-.1*sp),Vector3(.55*sp+.15*sin(t*3.+i*2.),0,(1. if i else -1.)*.1))
		o.put(6,Z,Vector3(0,sin(t*4.)*.3,0))
		for i in 2: o.put(7+i,Vector3(0,.06*flap,0),Vector3(0,(1. if i else -1.)*(.25+.3*flap),(1. if i else -1.)*.22*flap))
		o.put(9,Vector3(0,.06*flap,0),Vector3(0,0,t*.7),Vector3.ONE*(1.+.12*swing_))
		if randf()<dt*9.: bolts.append([jag(pal_at+Vector3(randf_range(-1.4,1.4),randf_range(.4,3.),0),pal_at+Vector3(randf_range(-1.4,1.4),randf_range(.4,3.),0),.4),0.,.1,.05,"ffffff"])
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
	if wait<=0. and f!=null and evo<=0.:
		wait=WAIT[stage]*(1. if f.k!="boss" else .85)
		attack(f)

func run(dt):
	t+=dt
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
			game.puff(s[0],8,Color("3a2478"),4.,.3)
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
