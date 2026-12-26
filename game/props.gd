extends Node3D
# 보드로 만지는 동네: 세움 간판, 빨래, 자판기, 뽑기, 상자, 고깔. 몬스터가 날아와 부딪혀도 똑같이 반응한다.
const Kit=preload("res://kit.gd")
const REACH={"sign":1.15,"wash":2.6,"vend":1.5,"gacha":1.5,"crate":1.35,"cone":1.0,"arcade":1.5}
const WORD={"sign":"빙글!","wash":"펄럭!","vend":"와르르!","gacha":"또르르!","crate":"와장창!","cone":"통!","arcade":"뿅뿅!"}
const NAME={"sign":"간판 돌리기","wash":"빨래 가르기","vend":"캔 쏟기","gacha":"뽑기 대박","crate":"상자 부수기","cone":"고깔 날리기","arcade":"오락기 치기"}
var game
var list=[]
var bits=[]        # 튀는 조각 [자리, 빠르기, 도는 축, 각, 도는 빠르기, 나이, 수명, 바닥, 종류, 색]
var mesh=[]        # 조각 그림: 캔, 캡슐, 종이, 간식
var gifts=[]       # 이웃이 던져 준 간식 [자리, 나이, 이름, 처음 자리]
static var cache={}

func make(k,kind,name_):
	k.hard=false
	match kind:
		"sign":
			for s in [1.,-1.]: k.hexa([Vector3(-.42,0,.26*s+.03),Vector3(.42,0,.26*s+.03),Vector3(.42,0,.26*s-.03),Vector3(-.42,0,.26*s-.03),Vector3(-.42,.98,.02*s+.03),Vector3(.42,.98,.02*s+.03),Vector3(.42,.98,.02*s-.03),Vector3(-.42,.98,.02*s-.03)],"f4ecd8" if s>0 else "e0d4bc",5)
			for a in [0.,PI]:
				k.at=Transform3D(Basis(Vector3.UP,a),Vector3.ZERO)*Transform3D(Basis(Vector3.RIGHT,-.24),Vector3(0,.52,.185))
				k.sign_(name_,Vector3.ZERO,.76,.32,0.)
			k.at=Transform3D.IDENTITY
		"vend":
			k.rbox(Vector3(0,.05,0),Vector3(1.12,1.92,.82),"d8342c",0,.07)
			k.box(Vector3(0,0,0),Vector3(1.0,.06,.7),"2a2438",0)
			k.rbox(Vector3(0,.16,.41),Vector3(.62,.20,.05),"2a2438",0,.03)
			k.rbox(Vector3(.40,.74,.42),Vector3(.10,.24,.05),"c9cddb",0,.02)
			k.sign_("vend",Vector3(0,1.,.42),1.02,1.8,0.)
		"gacha":
			# 문방구 앞 뽑기 두 단
			for i in 6:
				var o=Vector3((i%3-1)*.46,.12+(i/3)*.62,0)
				k.rbox(o,Vector3(.42,.30,.42),["e84a3a","3f7fe8","ffc83a"][i%3],0,.045)
				k.rbox(o+Vector3(0,.30,0),Vector3(.40,.27,.40),"d8f0f4",0,.07)
				for j in 5: k.ball(o+Vector3((j%3-1)*.11,.38+.09*(j/3),.13),.062,["ff6a7a","ffe14a","7fd8f0","9af0a0","ffffff"][(i+j)%5],0,6,5)
				k.tube(o+Vector3(0,.16,.21),o+Vector3(0,.16,.26),.07,.07,"f0f0f4",0,8)
				k.box(o+Vector3(0,.13,.255),Vector3(.11,.035,.03),"3a3040",0)
			k.rbox(Vector3(0,1.38,0),Vector3(1.45,.10,.48),"ffe14a",0,.04)
		"arcade":
			# 문방구 앞 쪼그려 앉아 하던 작은 오락기
			k.hexa([Vector3(-.36,0,.36),Vector3(.36,0,.36),Vector3(.36,0,-.36),Vector3(-.36,0,-.36),Vector3(-.36,.62,.36),Vector3(.36,.62,.36),Vector3(.36,1.12,-.36),Vector3(-.36,1.12,-.36)],"5a4ab0",0)
			k.hexa([Vector3(-.28,.68,.30),Vector3(.28,.68,.30),Vector3(.28,.68,.28),Vector3(-.28,.68,.28),Vector3(-.28,1.05,-.16),Vector3(.28,1.05,-.16),Vector3(.28,1.05,-.18),Vector3(-.28,1.05,-.18)],"7affc0",9)
			k.tube(Vector3(-.18,.62,.38),Vector3(-.18,.76,.42),.018,.018,"2a2430",0,5)
			k.ball(Vector3(-.18,.78,.42),.045,"ff4a5a",0,7,5)
			for i in 3: k.ball(Vector3(.04+i*.11,.655,.385),.035,["ffe14a","7ff4ff","ff8ac0"][i],0,6,4)
			k.rbox(Vector3(0,0,.85),Vector3(.34,.24,.30),"4a90d8",0,.05)
		"crate":
			for q in [[-.34,0,0,.62],[.32,0,.05,.58],[-.02,.60,.02,.54]]:
				k.rbox(Vector3(q[0],q[1],q[2]),Vector3(q[3],q[3]*.94,q[3]),"d0a068",5,.035)
				k.box(Vector3(q[0],q[1]+q[3]*.93,q[2]),Vector3(.10,.02,q[3]+.01),"f4ecd0",0)
		"cone":
			k.rbox(Vector3.ZERO,Vector3(.46,.06,.46),"e85a20",0,.025)
			k.tube(Vector3(0,.04,0),Vector3(0,.72,0),.175,.045,"ff6a2a",0,16)
			k.ball(Vector3(0,.715,0),.05,"ff6a2a",0,10,5)
			k.tube(Vector3(0,.26,0),Vector3(0,.38,0),.143,.117,"ffffff",0,16,false)
			k.tube(Vector3(0,.48,0),Vector3(0,.56,0),.098,.082,"ffffff",0,16,false)
		_:
			# 빨래 한 장. 위 가운데가 축이다.
			k.box(Vector3(0,-.82 if name_!="1" else -.58,0),Vector3(.62 if name_!="2" else .34,.80 if name_!="1" else .56,.03),{"0":"ff8aa8","1":"ffffff","2":"7fc8f0","3":"ffe07a"}[name_],0)
			if name_ in ["0","3"]:
				for s in [-1,1]: k.box(Vector3(s*.36,-.26,0),Vector3(.18,.20,.03),{"0":"ff8aa8","3":"ffe07a"}[name_],0)

func add(kind,at,name_=""):
	var key=kind+name_
	if not cache.has(key):
		var k=Kit.new()
		make(k,kind,name_)
		cache[key]=k.mesh()
	var o=MeshInstance3D.new()
	o.mesh=cache[key]
	o.transform=at
	add_child(o)
	list.append({"o":o,"k":kind,"at":at,"p":at.origin,"r":0.,"v":0.,"cool":0.,"fly":Vector3.ZERO,"gone":0.,"seed":randf()*9.,"hop":0.,"off":Vector3.ZERO})

func setup(g):
	game=g
	for q in g.town.toys: add(q.k,q.at,q.get("n",""))
	for f in [func(k): k.tube(Vector3(0,-.11,0),Vector3(0,.11,0),.065,.065,"ffffff",0,9),func(k): k.ball(Vector3.ZERO,.085,"ffffff",0,8,6),func(k): k.box(Vector3(0,-.01,0),Vector3(.22,.02,.16),"ffffff",0)]:
		var k=Kit.new()
		k.hard=false
		f.call(k)
		var m=MultiMeshInstance3D.new()
		m.multimesh=MultiMesh.new()
		m.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		m.multimesh.use_colors=true
		m.multimesh.mesh=k.mesh()
		var paint=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		# 조각마다 색이 달라서 색칠은 단순하게, 선은 그대로 둔다.
		m.multimesh.mesh=m.multimesh.mesh.duplicate()
		m.multimesh.mesh.surface_set_material(0,paint)
		m.multimesh.instance_count=70
		m.multimesh.visible_instance_count=0
		m.custom_aabb=AABB(Vector3(-500,-100,-500),Vector3(1000,400,1000))
		add_child(m)
		mesh.append(m)

func spill(p,n,kind,dir,ground):
	for i in n:
		if bits.size()>=66: bits.pop_front()
		var v=Vector3(randf_range(-1,1),randf_range(.8,1.9),randf_range(-1,1))*2.6+dir*randf_range(.5,3.)
		bits.append([p+Vector3(randf_range(-.3,.3),randf_range(.2,1.),randf_range(-.2,.2)),v,Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1)).normalized(),randf()*TAU,randf_range(5,16),0.,randf_range(2.6,4.),ground,kind,Color(["ff5f6a","4ac0e8","ffd84a","7fd86a","ff9a4a","f0f0f4"][randi()%6])])

# who: 0 주인공, 1 날아온 몬스터
func hit(q,dir,power,who=0):
	if q.cool>0. or q.gone>0.: return
	q.cool=1.1
	dir=Vector3(dir.x,0,dir.z).normalized()
	var side=signf(q.at.basis.x.dot(dir)+.01)
	match q.k:
		"sign":
			q.v=side*(16.+power)
			game.audio.hit("spin",-6.,randf_range(.9,1.1))
		"wash":
			q.v=9.
			for w in list: if w.k=="wash" and w.p.distance_to(q.p)<3.4:
				w.v=8.+randf()*4.
				w.cool=1.1
			game.audio.hit("flap",-6.,randf_range(.9,1.1))
		"vend","gacha","arcade":
			q.hop=1.
			q.v=side*4.
			if q.k=="arcade":
				game.stars(q.p+Vector3(0,1.1,0),6,Vector3.UP)
				game.audio.hit("sms",-3.,randf_range(.8,1.3))
			else:
				spill(q.p+q.at.basis.z*.5,12 if q.k=="vend" else 14,0 if q.k=="vend" else 1,q.at.basis.z*1.5,q.p.y)
				game.audio.hit("cans" if q.k=="vend" else "capsule",-4.)
			game.rider.spirit=minf(100.,game.rider.spirit+15.)
		"crate":
			q.gone=14.
			spill(q.p,14,2,dir*2.4,q.p.y)
			game.puff(q.p+Vector3(0,.5,0),6,Color("e8d8b0"),3.,.35)
			game.burst(q.p+Vector3(0,.6,0),1.1,Color("ffe8b0"))
			game.audio.hit("crate",-4.,randf_range(.9,1.1))
			game.stop=maxf(game.stop,.03)
			game.shake=maxf(game.shake,.25)
		"cone":
			q.fly=dir*(5.+power*.5)+Vector3.UP*6.
			q.gone=9.
			game.audio.hit("capsule",-8.,1.3)
	game.pop(q.p+Vector3(0,1.5,0),WORD[q.k],"ffe14a",1.2)
	if who==0:
		game.story.touched(q.k)
		if q.k=="gacha" and not game.timed:
			# 기계를 직접 치면 반값
			if game.story.coins>=5:
				game.story.coins-=5
				game.story.draw_card(true)
			elif game.note_t<=0.: game.tell("동전 5개가 있으면 딱지를 뽑을 수 있어")
		game.combo.append(NAME[q.k])
		if game.combo.size()>9: game.combo.pop_front()
		game.base+=80
		game.rest=0.
		game.fight.fill(2.)

func smash(p,dir):
	for q in list: if q.p.distance_to(p)<REACH[q.k]+.9: hit(q,dir,10.,1)

func snack(from,name_):
	gifts.append([from,0.,name_,from])
	game.audio.hit("flap",-12.,1.6)

# 연출 중에는 가까운 물건만 보이게 한다.
func peek(eye):
	for q in list: q.o.visible=q.p.distance_squared_to(eye)<44.*44. and q.gone<=0.

func run(dt):
	var R=game.rider
	var eye=game.cam_at
	var sp=R.v.length()
	for q in list:
		q.cool-=dt
		var far=q.p.distance_squared_to(eye)
		q.o.visible=far<44.*44. and (q.gone<=0. or q.fly!=Vector3.ZERO)
		if q.gone>0.:
			q.gone-=dt
			if q.fly!=Vector3.ZERO:
				q.fly.y-=20.*dt
				q.off+=q.fly*dt
				q.r+=11.*dt
				if q.p.y+q.off.y<q.p.y-.0:
					q.off.y=0.
					q.fly=Vector3(q.fly.x*.5,-q.fly.y*.45,q.fly.z*.5) if q.fly.y<-2. else Vector3.ZERO
					if q.fly==Vector3.ZERO: q.gone=minf(q.gone,4.)
				q.o.transform=Transform3D(Basis(q.fly.cross(Vector3.UP).normalized() if q.fly.length()>.2 else Vector3.RIGHT,-q.r)*q.at.basis,q.p+q.off)
			if q.gone<=0.:
				q.fly=Vector3.ZERO
				q.off=Vector3.ZERO
				q.r=0.
				q.hop=1.
				q.o.transform=q.at
				if far<900.: game.puff(q.p+Vector3(0,.3,0),4,Color("ffffff"),1.6,.3)
			continue
		if far>44.*44.: continue
		if game.mode=="play" and q.cool<=0. and sp>3.5 and (R.pos+R.up*.7).distance_to(q.p+Vector3(0,.6 if q.k!="wash" else -.4,0))<REACH[q.k]: hit(q,R.v,sp)
		q.hop=maxf(0.,q.hop-dt*2.2)
		var B=q.at.basis
		if q.k=="wash":
			# 바람에 살랑이고, 스치면 크게 넘어갔다 돌아온다.
			q.v+=(-q.r*46.-q.v*2.6)*minf(dt,.03)
			q.r+=q.v*minf(dt,.03)
			q.o.transform=Transform3D(B*Basis(Vector3.RIGHT,clampf(q.r,-2.6,2.6)+.10*sin(game.t*2.1+q.seed)),q.p)
		elif q.k=="sign":
			q.v*=exp(-dt*1.5)
			q.r+=q.v*dt
			if absf(q.v)<1.6: q.r=lerp_angle(q.r,roundf(q.r/PI)*PI,1.-exp(-dt*5.))
			q.o.transform=Transform3D(B*Basis(Vector3.UP,q.r)*Basis(Vector3.BACK,sin(game.t*17.)*.02*absf(q.v)),q.p)
		else:
			var e=sin(q.hop*PI*5.)*q.hop
			q.o.transform=Transform3D(B*Basis(Vector3.BACK,.16*e*signf(q.v+.01)).scaled(Vector3(1.-.10*e,1.+.14*e,1.-.10*e)),q.p+Vector3(0,.35*absf(sin(q.hop*PI*2.))*q.hop,0))
	# 조각들
	var n=[0,0,0]
	for b in bits:
		b[5]+=dt
		b[1].y-=17.*dt
		b[0]+=b[1]*dt
		if b[0].y<b[7]+.08 and b[1].y<0.:
			b[0].y=b[7]+.08
			b[1]=Vector3(b[1].x*.7,-b[1].y*.42,b[1].z*.7) if b[1].y<-1.2 else Vector3(b[1].x*.94,0,b[1].z*.94)
			b[4]*=.7
		b[3]+=b[4]*dt
		if b[8]<2 and b[5]>.5 and b[0].distance_squared_to(R.pos+Vector3(0,.4,0))<game.story.reach()*.42:
			b[5]=99.
			R.spirit=minf(100.,R.spirit+3.)
			game.base+=20
			game.audio.wisp(randi()%6)
			game.spark(b[0],1,b[9])
		var m=mesh[b[8]].multimesh
		var s=clampf((b[6]-b[5])*4.,0.,1.)
		if s<=0. or n[b[8]]>=70: continue
		m.set_instance_transform(n[b[8]],Transform3D(Basis(b[2],b[3]).scaled(Vector3.ONE*s*1.15),b[0]))
		m.set_instance_color(n[b[8]],b[9])
		n[b[8]]+=1
	bits=bits.filter(func(b): return b[5]<b[6])
	# 이웃의 간식: 둥글게 날아와 손에 잡힌다.
	for g in gifts:
		g[1]+=dt
		var k=clampf(g[1]/.8,0.,1.)
		g[0]=g[3].lerp(R.pos+Vector3(0,1.1,0),k)+Vector3(0,sin(k*PI)*2.2,0)
		if k>=1.:
			g[1]=99.
			R.spirit=minf(100.,R.spirit+30.)
			game.fight.fill(12.)
			game.hero.glad=1.2
			game.pop(R.pos+Vector3(0,2.1,0),"+"+g[2],"ff9ad0",1.3)
			game.spark(R.pos+Vector3(0,1.3,0),5,Color("ffe14a"))
			game.audio.hit("snack",-5.)
		elif n[1]<70:
			mesh[1].multimesh.set_instance_transform(n[1],Transform3D(Basis(Vector3.UP,g[1]*9.).scaled(Vector3(1.5,2.2,1.5)),g[0]))
			mesh[1].multimesh.set_instance_color(n[1],Color("ff9ad0"))
			n[1]+=1
	gifts=gifts.filter(func(g): return g[1]<9.)
	for i in 3: mesh[i].multimesh.visible_instance_count=n[i]
