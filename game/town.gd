extends Node3D
# 번개동. 네온 켜진 밤의 한국 동네. 단위는 미터, 북쪽(-z)으로 갈수록 언덕이다.
const Kit=preload("res://kit.gd")
const CREAM="f2dcae"
const BRICK="d8704e"
const PEACH="f8a890"
const SKY_="8cc4ee"
const LEMON="f8d068"
const MINT="98dcb8"
const LILAC="c0a8f4"
const STONE="a8a79c"
const ROAD="7c8290"
const WALK="cfc2ae"
const NEON="7ff4ff"
var rails=[]      # 탈 수 있는 선 {pts, kind, box, run}
var pads=[]       # 환풍구 [자리, 솟는 빠르기]
var wisps=[]      # 도깨비불 자리
var walks=[]      # 사람들이 도는 길
var toys=[]       # 만지면 반응하는 것 {k 종류, at 자리, n 이름}
var bounce=[]     # 방방 [가운데, 반지름]
var stands=[]     # 서 있거나 앉은 사람 [자리, 방향, 동작, 사람 번호]
var dens=[]       # 몬스터가 나오는 자리
var body=StaticBody3D.new()
var roofs=StaticBody3D.new()
var k
var thin=Kit.new()   # 전선처럼 가는 것: 그림자를 만들지 않는다
var glowing=[]       # 바닥 불빛 [자리, 반지름, 색, 세기]
var train
var puddles
var pool_mat
var r_=RandomNumberGenerator.new()

func start(): k=Kit.new()
func finish():
	collect()
	add_child(k.node())
	for q in [[k.solid,body],[k.tiles,roofs]]:
		if q[0].size()==0: continue
		var s=ConcavePolygonShape3D.new()
		s.set_faces(q[0])
		var o=CollisionShape3D.new()
		o.shape=s
		q[1].add_child(o)

# 빛나는 면을 바닥 아래로 뒤집어 모은다. 젖은 바닥에 비친다.
var wet={"p":PackedVector3Array(),"c":PackedColorArray(),"uv":PackedVector2Array(),"b":PackedVector2Array()}
func collect():
	for i in range(0,k.p.size(),3):
		var q=int(k.col[i].a*32.+.5)
		if not q in [7,9,15,19]: continue
		var o=(k.p[i]+k.p[i+1]+k.p[i+2])/3.
		var b=12. if o.z<-40. else 0.
		if o.z<11. and o.z>-41. or o.y<b+.12 or o.y>b+17. or o.z>44.6 and o.z<53.4 and o.y<b+5.: continue
		if k.n[i].y>.7: continue
		for j in 3:
			var v=k.p[i+j]
			wet.p.append(Vector3(v.x,2.*b-v.y,v.z))
			wet.c.append(k.col[i+j])
			wet.uv.append(k.uv[i+j])
			wet.b.append(Vector2(b,0))
func mirror():
	# 가로등과 가게 불빛은 길게 늘어진 빛줄기로
	for g in glowing:
		var b=12. if g[0].z<-40. else 0.
		if absf(g[0].y-b)>.4 or g[0].z<10. and g[0].z>-40.: continue
		for a in [0.,1.57]:
			var x=Vector3(cos(a),0,sin(a))*minf(.55,g[1]*.13)
			var hi=g[0]*Vector3(1,0,1)+Vector3(0,b-.1,0)
			var lo=hi-Vector3(0,5.6,0)
			for q in [[hi-x,1.],[hi+x,1.],[lo+x*.3,0.],[hi-x,1.],[lo+x*.3,0.],[lo-x*.3,0.]]:
				wet.p.append(q[0])
				wet.c.append(Color(g[2].r,g[2].g,g[2].b,0.)*Color(g[3],g[3],g[3],1.)*1.3)
				wet.uv.append(Vector2(0,q[1]))
				wet.b.append(Vector2(b,0))
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=wet.p
	a[Mesh.ARRAY_COLOR]=wet.c
	a[Mesh.ARRAY_TEX_UV]=wet.uv
	a[Mesh.ARRAY_TEX_UV2]=wet.b
	var o=MeshInstance3D.new()
	o.mesh=ArrayMesh.new()
	o.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var m=ShaderMaterial.new()
	m.shader=load("res://wet.gdshader")
	m.set_shader_parameter("atlas",load("res://art/atlas.png"))
	m.render_priority=2
	o.material_override=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(Vector3(-60,-20,-90),Vector3(120,60,170))
	wet={}
	return o

static func climb(z):
	# 언덕길 높이: z 10에서 0, z -40에서 12
	var t=clampf((10.-z)/50.,0.,1.)
	return 12.*t*t*(3.-2.*t)
static func terrace(z): return 1.6 if z>-8 else (6. if z>-24 else (10.6 if z>-40 else 12.))
func q3(x,y,z): return Vector3(x,y,z)
func turn(a,o): return Transform3D(Basis(Vector3.UP,a),o)

func rail(pts,kind="난간"):
	var a=PackedVector3Array()
	for q in pts: a.append(k.at*q)
	var lo=a[0]
	var hi=a[0]
	var run=PackedFloat32Array([0.])
	for i in range(1,a.size()):
		lo=lo.min(a[i])
		hi=hi.max(a[i])
		run.append(run[-1]+a[i].distance_to(a[i-1]))
	rails.append({"pts":a,"kind":kind,"run":run,"box":AABB(lo-Vector3.ONE*1.8,hi-lo+Vector3.ONE*3.6)})

func lamp(o,r,s,a=.5): glowing.append([k.at*o,r,Color(s),a])
func soft(f):
	k.hard=false
	f.call()
	k.hard=true

# 평평한 옥상. 난간벽은 사방에 있고 위를 탈 수 있다.
func rooftop(w,d,h,seed_,s="3fae86"):
	k.roofing=true
	k.ink=0.
	k.begin()
	k.quad(q3(-w*.5,h+.04,d*.5),q3(w*.5,h+.04,d*.5),q3(w*.5,h+.04,-d*.5),q3(-w*.5,h+.04,-d*.5),k.c(s,20))
	k.ink=1.
	k.roofing=false
	for q in [[0,d*.5-.1,w,.2],[0,-d*.5+.1,w,.2],[w*.5-.1,0,.2,d],[-w*.5+.1,0,.2,d]]: k.box(q3(q[0],h-.02,q[1]),q3(q[2],.55,q[3]),"f2ecdc",0)
	for z in [d*.5-.1,-d*.5+.1]: rail([q3(-w*.5,h+.56,z),q3(w*.5,h+.56,z)],"옥상 난간")
	for x in [w*.5-.1,-w*.5+.1]: rail([q3(x,h+.56,-d*.5),q3(x,h+.56,d*.5)],"옥상 난간")
	r_.seed=seed_*77+5
	var tank=["ffd23f","4a9be8","ff8a4a"][seed_%3]
	var tx=(w*.5-1.3)*(1 if seed_%2 else -1)
	k.hard=false
	k.tube(q3(tx,h+.45,-d*.5+1.3),q3(tx,h+1.75,-d*.5+1.3),.72,.8,tank,0,12)
	k.tube(q3(tx,h+1.75,-d*.5+1.3),q3(tx,h+2.05,-d*.5+1.3),.82,.3,tank,0,12)
	for a in 4: k.box(q3(tx+cos(a*1.57+.78)*.55,h,-d*.5+1.3+sin(a*1.57+.78)*.55),q3(.1,.46,.1),"6a6480",0)
	if seed_%3==0:
		# 빨랫줄
		for x in [-1.6,1.6]: k.tube(q3(x,h,.6),q3(x,h+1.5,.6),.035,.035,"8a86a0",0,5,false)
		k.tube(q3(-1.6,h+1.5,.6),q3(1.6,h+1.5,.6),.015,.015,"f0ece0",0,4,false)
		for i in 4: toys.append({"k":"wash","at":k.at*Transform3D(Basis.IDENTITY,q3(-1.15+i*.78,h+1.5,.6)),"n":str(i)})
	else:
		k.box(q3(-tx*.6,h,.4),q3(.95,.75,.5),"e6e8ee",0)
		k.tube(q3(-tx*.6-.2,h+.38,.66),q3(-tx*.6-.2,h+.38,.7),.25,.25,"8a90a8",0,10)
	k.hard=true

# 빌라. 앞은 +z. 일 층은 필로티 주차장이거나 현관이다.
func villa(xf,w,d,floors,s=CREAM,kind=16,seed_=0):
	var keep=k.at
	k.at=keep*xf
	var h=floors*2.9
	k.box(Vector3.ZERO,q3(w,h,d),s,kind)
	rooftop(w,d,h,seed_)
	k.hard=false
	# 현관
	var ex=(-.25 if seed_%2 else .25)*w
	k.box(q3(ex,0,d*.5),q3(1.7,2.45,.16),"3a3650",0)
	k.box(q3(ex,.05,d*.5+.06),q3(1.3,2.15,.14),"ffe6a6",7)
	k.box(q3(ex,2.5,d*.5+.45),q3(2.2,.14,1.),"f2ecdc",0)
	lamp(q3(ex,.03,d*.5+1.1),2.,"ffcf7a",.45)
	# 살림살이: 우편함, 붙은 전단지, 화분, 기대 둔 자전거와 빗자루
	var sx=-signf(ex)
	k.box(q3(ex+1.35,.95,d*.5+.07),q3(.62,.52,.14),"c8503f",0)
	for i in 4: k.box(q3(ex+1.12+i%2*.32,1.0+i/2*.24,d*.5+.15),q3(.24,.05,.02),"3a3650",0)
	for i in 5:
		var px=ex+sx*(1.3+i*.46)
		if absf(px)<w*.5-.4: k.box(q3(px,1.12+.16*sin(i*2.3+seed_),d*.5+.012),q3(.30,.42,.016),["fff6dc","ffd24a","ff9ac0","9ae0f0","fff6dc"][(i+seed_)%5],0)
		if absf(px)<w*.5-.4: k.box(q3(px,1.36+.16*sin(i*2.3+seed_),d*.5+.024),q3(.20,.07,.012),["e84a3f","2a4a9a","3a3650"][(i+seed_)%3],0)
	yard(q3(ex+sx*1.5,0,d*.5+.42),sx,3+seed_%2,seed_)
	k.hard=false
	k.tube(q3(ex-sx*1.25,0,d*.5+.22),q3(ex-sx*1.05,1.35,d*.5+.10),.018,.018,"b8885a",5,5)
	k.tube(q3(ex-sx*1.27,0,d*.5+.24),q3(ex-sx*1.21,.36,d*.5+.20),.13,.03,"e8b84a",0,7)
	# 가스관과 층 띠
	k.tube(q3(w*.5-.25,0,d*.5+.07),q3(w*.5-.25,h-.6,d*.5+.07),.045,.045,"ffd23f",0,5,false)
	for i in range(1,floors): k.box(q3(0,i*2.9-.1,d*.5+.03),q3(w,.13,.1),"f2ecdc",0)
	k.hard=true
	k.at=keep

# 상가. signs는 층마다 붙는 간판, side는 세로로 튀어나온 간판.
func shop(xf,w,d,floors,s,kind,signs,side=[],seed_=0,awn="ff6a5a"):
	var keep=k.at
	k.at=keep*xf
	var h=floors*2.9+.6
	k.box(Vector3.ZERO,q3(w,h,d),s,kind)
	rooftop(w,d,h,seed_,"5a7fb0")
	k.hard=false
	k.box(q3(0,.05,d*.5+.02),q3(w-.6,2.35,.14),"ffe9bc",19)
	var n=signs.size()
	var y=2.5
	for i in n:
		var sw=minf(w-.5,5.6)
		k.sign_(signs[i],q3(0 if i==0 else (.4 if i%2 else -.4),y+.62,d*.5+.26),sw,1.18,.22)
		y+=2.9
	k.hard=true
	k.hexa([q3(-w*.47,2.28,d*.5+1.15),q3(w*.47,2.28,d*.5+1.15),q3(w*.47,2.62,d*.5),q3(-w*.47,2.62,d*.5),q3(-w*.47,2.38,d*.5+1.15),q3(w*.47,2.38,d*.5+1.15),q3(w*.47,2.74,d*.5),q3(-w*.47,2.74,d*.5)],awn,5)
	k.hard=false
	for i in side.size():
		var x=(w*.5-.1)*(1 if i%2==0 else -1)
		var o=q3(x,h*.62+i*.3,d*.5+.75)
		var was=k.at
		for a in [0.,PI]:
			k.at=was*Transform3D(Basis(Vector3.UP,PI*.5+a),o)
			k.sign_(side[i],q3(0,0,.1),.95,3.4,.1)
		k.at=was
		k.box(o+q3(0,-1.2,-.55),q3(.08,.08,.4),"6a6480",0)
		k.box(o+q3(0,1.2,-.55),q3(.08,.08,.4),"6a6480",0)
	k.hard=true
	lamp(q3(0,.03,d*.5+1.8),w*.42,"ffd890",.55)
	lamp(q3(w*.3,.035,d*.5+3.4),w*.3,["ff5fb0","5fe0ff","a07fff"][seed_%3],.4)
	k.at=keep

func conv(xf):
	# 편의점과 파라솔
	var keep=k.at
	k.at=keep*xf
	k.box(Vector3.ZERO,q3(10,3.6,7),"f4f6f8",0)
	rooftop(10,7,3.6,4,"6a86b0")
	soft(func():
		k.box(q3(0,.05,3.52),q3(9.6,2.5,.14),"fff6dc",19)
		k.sign_("conv",q3(-1.4,3.05,3.72),6.4,1.05,.24)
		k.box(q3(0,2.52,3.66),q3(10,1.1,.12),"1fa87a",0)
		k.box(q3(4.1,2.52,3.74),q3(1.7,1.1,.1),"ffe14a",0)
		for q in [[-2.6,"ff6a7a"],[1.4,"5fc8f0"]]:
			var o=q3(q[0],0,6.)
			k.tube(o,o+q3(0,2.3,0),.04,.04,"f4f4f8",0,5,false)
			k.hard=true
			k.tube(o+q3(0,2.05,0),o+q3(0,2.6,0),1.35,.05,q[1],0,8)
			k.hard=false
			k.tube(o+q3(0,.7,0),o+q3(0,.76,0),.62,.62,"ffffff",0,12)
			for a in [.6,2.6,4.6]: k.box(o+q3(cos(a)*1.05,0,sin(a)*1.05),q3(.42,.44,.42),q[1],0)
		k.at=keep*xf*turn(0,q3(-5.7,0,3.1))
		vend())
	k.at=keep*xf
	lamp(q3(0,.03,5.4),5.2,"dffff0",.75)
	k.at=keep

func vend():
	toys.append({"k":"vend","at":k.at})
	lamp(q3(0,.03,1.2),1.5,"ff9a8a",.5)

func fence(a,b,h=1.5,s="c9c3d6"):
	# 담장. 경사를 따라 비스듬해도 된다.
	var d=(b-a)
	d.y=0
	var o=d.normalized().cross(Vector3.UP)
	var up=Vector3.UP*h
	var dn=Vector3.DOWN*.8
	var v=func(q,r,y): return q+o*r+y
	k.hexa([v.call(a,.14,dn),v.call(b,.14,dn),v.call(b,-.14,dn),v.call(a,-.14,dn),v.call(a,.14,up),v.call(b,.14,up),v.call(b,-.14,up),v.call(a,-.14,up)],s,2 if s==BRICK else 12)
	var t=up+Vector3(0,.12,0)
	k.hexa([v.call(a,.22,up),v.call(b,.22,up),v.call(b,-.22,up),v.call(a,-.22,up),v.call(a,.22,t),v.call(b,.22,t),v.call(b,-.22,t),v.call(a,-.22,t)],"f2ecdc",0)
	rail([a+t,b+t],"담장")

# 둥근 비탈. a에서 b로 갈 때 오른쪽을 본다.
func bank(a,b,r=2.6,s="b4b2a6",kind=12):
	var d=(b-a).normalized()
	var f=d.cross(Vector3.UP).normalized()
	var l=a.distance_to(b)
	k.begin()
	k.grid(func(u,w):
		var t=w*PI*.5
		return a.lerp(b,u)+f*(r-r*sin(t))+Vector3.UP*(r-r*cos(t)),maxi(1,int(l/4.)),9,s,kind,func(u,w): return Vector2(u*l,w*r*1.57))
	k.done()
	var top=Vector3.UP*(r+.04)+f*.02
	soft(func(): k.tube(a+top,b+top,.09,.09,"ff5fa8",9,6))
	rail([a+top+Vector3(0,.08,0),b+top+Vector3(0,.08,0)],"턱")

func stairs(x0,x1,a,b):
	# a, b: (z, y). 보이는 것은 계단, 부딪히는 것은 비탈.
	var n=maxi(2,int(absf(b.y-a.y)/.3))
	k.hard=false
	for i in n:
		var z0=lerpf(a.x,b.x,float(i)/n)
		var z1=lerpf(a.x,b.x,float(i+1)/n)
		var y=lerpf(a.y,b.y,float(i+1)/n)
		k.ink=.6
		k.box(Vector3((x0+x1)*.5,minf(a.y,b.y)-1.,(z0+z1)*.5),Vector3(x1-x0,y-minf(a.y,b.y)+1.,absf(z1-z0)),["ff8fa8","ffd27a","8fe0b8","8fc8f8","c8a8f8"][i%5] if x1-x0>5. else ("c8c2d6" if i%2 else "b4aec6"),0)
	k.ink=1.
	k.hard=true
	var p=[Vector3(x0,a.y+.08,a.x),Vector3(x1,a.y+.08,a.x),Vector3(x1,b.y+.08,b.x),Vector3(x0,b.y+.08,b.x)]
	if b.x>a.x: p=[p[1],p[0],p[3],p[2]]
	k.solid.append_array([k.at*p[0],k.at*p[2],k.at*p[1],k.at*p[0],k.at*p[3],k.at*p[2]])

func handrail(pts,h=.95,s="ffd23f"):
	k.hard=false
	var top=pts.map(func(q): return q+Vector3(0,h,0))
	for i in pts.size()-1:
		k.tube(top[i],top[i+1],.055,.055,s,0,6)
		var m=maxi(1,int(pts[i].distance_to(pts[i+1])/2.6))
		for j in m+1:
			var q=pts[i].lerp(pts[i+1],float(j)/m)
			k.tube(q-Vector3(0,.3,0),q+Vector3(0,h,0),.045,.045,"8a86a0",0,5,false)
	k.hard=true
	rail(top.map(func(q): return q+Vector3(0,.07,0)))

var trees=[]
var leaves
var leaf_mat
func shade_leaves():
	leaves=MultiMeshInstance3D.new()
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var q=PlaneMesh.new()
	q.size=Vector2(6.4,6.4)
	m.mesh=q
	m.instance_count=trees.size()
	for i in trees.size(): m.set_instance_transform(i,Transform3D(Basis.IDENTITY,trees[i]+Vector3(.5,.045,-.4)))
	leaves.multimesh=m
	leaf_mat=ShaderMaterial.new()
	leaf_mat.shader=load("res://leaf.gdshader")
	leaves.material_override=leaf_mat
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)

func tree(o,h=4.6,s="43b878",seed_=0):
	trees.append(k.at*o)
	k.hard=false
	k.tube(o,o+Vector3(.1,h*.6,0),.22,.14,"7a5a5a",5,7)
	# 뭉게뭉게 겹친 잎 덩어리
	for i in 9:
		var a=TAU*i/5.+seed_
		var up=h*(.66+.13*(i/5)+.05*sin(i*2.1+seed_))
		var w=1.15-.32*(i/5)
		k.ball(o+Vector3(cos(a)*w,up,sin(a)*w),Vector3(1.02,.86,1.02)*(1.-.12*(i/5)),s,8,9,7,.13,i+seed_)
	k.ball(o+Vector3(0,h*1.03,0),Vector3(1.05,.82,1.05),Color(s).lightened(.08),8,9,7,.13,seed_)
	for i in 3: k.tube(o+Vector3(0,h*(.38+i*.07),0),o+Vector3(cos(i*2.1+seed_)*.75,h*(.60+i*.03),sin(i*2.1+seed_)*.75),.075,.035,"7a5a5a",5,5,false)
	k.hard=true

func bush(o,r=.5,s="58b060",seed_=0,flower=null):
	k.hard=false
	for i in 4: k.ball(o+Vector3(cos(i*1.7+seed_)*r*.7,r*(.55+.15*(i%2)),sin(i*1.7+seed_)*r*.5),Vector3(r*.75,r*.68,r*.7),s,8,8,6,.14,i+seed_)
	if flower!=null: for i in 7: k.ball(o+Vector3(cos(i*2.4+seed_)*r*(.5+.09*i),r*(.75+.35*fposmod(i*.618,1.)),sin(i*2.4+seed_)*r*(.4+.07*i)+.12),r*.13,flower,0,5,4)
	k.hard=true

func yard(o,sx,n,seed_):
	pots(o,PI if sx<0. else 0.,n,seed_)

func pots(o,a,n,seed_=0):
	# 문 앞에 줄지어 둔 화분
	var d=Vector3(cos(a),0,-sin(a))
	k.hard=false
	for i in n:
		var q=o+d*(i*.62)
		var h=.26+.08*((i+seed_)%3)
		k.tube(q,q+Vector3(0,h,0),.13,.19,["c86a48","e8e2d4","4a8ab0","c86a48"][(i+seed_)%4],0,8)
		if (i+seed_)%3==0: for j in 5: k.tube(q+Vector3(0,h,0),q+Vector3(cos(j*1.26)*.22,h+.55,sin(j*1.26)*.22),.045,.004,"3f9a58",0,4,false)
		else:
			k.ball(q+Vector3(0,h+.16,0),Vector3(.24,.22,.24),"5fb060",8,7,5,.15,i)
			for j in 4: k.ball(q+Vector3(cos(j*1.9)*.17,h+.22+.05*(j%2),sin(j*1.9)*.17),.055,["ff6a7a","ffd24a","ff9ac8"][(i+seed_)%3],0,5,4)
	k.hard=true

func weeds(a,b,n,seed_=0):
	# 담 밑 틈에서 자란 풀
	k.hard=false
	k.ink=.5
	for i in n:
		var q=a.lerp(b,fposmod(i*.618+seed_*.13,1.))
		for j in 4: k.tube(q+Vector3((j-1.5)*.06,-.02,0),q+Vector3((j-1.5)*.15,.16+.13*fposmod(i*.37+j*.41,1.),.05*(j%2)),.022,.003,["6aa84a","88bc50","4f9450"][(i+j)%3],0,3,false)
	k.ink=1.
	k.hard=true

func bike(xf,s):
	var keep=k.at
	k.at=keep*xf
	k.hard=false
	for z in [-.52,.52]:
		for i in 14: k.tube(q3(0,.34+cos(TAU*i/14.)*.33,z+sin(TAU*i/14.)*.33),q3(0,.34+cos(TAU*(i+1)/14.)*.33,z+sin(TAU*(i+1)/14.)*.33),.028,.028,"2f2a34",0,4,false)
		for i in 4: k.tube(q3(0,.34+cos(i*.785)*.32,z+sin(i*.785)*.32),q3(0,.34-cos(i*.785)*.32,z-sin(i*.785)*.32),.008,.008,"c8ccd4",0,3,false)
	for q in [[0,.34,-.52,0,.38,-.02],[0,.38,-.02,0,.80,-.20],[0,.34,-.52,0,.72,-.18],[0,.38,-.02,0,.78,.36],[0,.72,-.18,0,.78,.36],[0,.34,.52,0,.95,.34]]: k.tube(q3(q[0],q[1],q[2]),q3(q[3],q[4],q[5]),.026,.026,s,0,5)
	k.tube(q3(-.26,.98,.28),q3(.26,.98,.28),.022,.022,"d8dce4",0,5)
	k.ball(q3(0,.86,-.22),q3(.09,.05,.15),"3a2f38",0,7,5)
	k.box(q3(0,.78,.62),q3(.34,.24,.26),"c8a070",5)
	k.hard=true
	k.at=keep

func toy(kind,x,y,z,a=0.,n=""): toys.append({"k":kind,"at":turn(a,q3(x,y,z)),"n":n})

func clothesline(a,b,n):
	# 골목을 가로지르는 빨랫줄
	k.hard=false
	for q in [a,b]: k.tube(q-Vector3(0,1.75,0),q+Vector3(0,.08,0),.035,.035,"8a86a0",0,5,false)
	k.tube(a,b,.014,.014,"f0ece0",0,4,false)
	k.hard=true
	var d=(b-a).normalized()
	for i in n: toys.append({"k":"wash","at":Transform3D(Basis(d,Vector3.UP,d.cross(Vector3.UP)),a.lerp(b,(i+.7)/(n+.4))),"n":str(i%4)})

func trampoline(o,r_):
	# 방방: 둥근 틀과 그물, 가운데를 밟으면 하늘로
	k.tube(o,o+Vector3(0,.42,0),r_+1.1,r_,"4a7fd8",0,20)
	k.hard=false
	k.ink=0.
	k.tube(o+Vector3(0,.42,0),o+Vector3(0,.44,0),r_-.12,r_-.12,"ff6a5a",0,20)
	k.tube(o+Vector3(0,.44,0),o+Vector3(0,.455,0),r_-.55,r_-.55,"3a3448",0,20)
	k.ink=1.
	for i in 8:
		var a=TAU*i/8.
		var p=o+Vector3(cos(a),0,sin(a))*(r_+.9)
		k.tube(p,p+Vector3(0,2.5,0),.05,.05,["ffe14a","ff8ac0","7fe0a0","7fc8f0"][i%4],0,6)
		k.ball(p+Vector3(0,2.55,0),.10,"ffffff",0,6,5)
	k.hard=true
	bounce.append([o+Vector3(0,.42,0),r_])

func tvs(o,a):
	# 폰나라 옆 진열장의 뚱뚱한 텔레비전들
	var keep=k.at
	k.at=turn(a,o)
	k.hard=false
	for q in [[-.55,0,.72,"5a5464"],[.35,0,.80,"8a8494"],[-.12,.62,.70,"6a4a3a"]]:
		k.box(q3(q[0],q[1],0),q3(q[2],q[2]*.80,.58),q[3],0)
		k.box(q3(q[0]-.06,q[1]+.10,.29),q3(q[2]*.70,q[2]*.56,.03),["7ae0ff","ff9ad0","ffe88a"][int(q[2]*10)%3],9)
		k.ball(q3(q[0]+q[2]*.40,q[1]+.40,.30),.03,"2a2430",0,5,4)
	k.hard=true
	k.at=keep

# After-school stationery stand. Decorative only, no new collision on the skate route.
func candy(x,z,a):
	var save=k.at
	k.at=turn(a,q3(x,0,z))
	k.hard=false
	k.box(q3(0,0,0),q3(1.87,.55,.64),"dd6542",5)
	for side in [-1,1]:
		k.tube(q3(side*.91,0,.02),q3(side*.91,2.02,.02),.036,.036,"692642",0,7)
	for i in 9:
		var px=(i-4)*.237
		var c="ff6050" if i%2 else "ffe8b8"
		k.box(q3(px,2.06,.04),q3(.237,.09,1.14),c)
		k.ball(q3(px,2.035,.58),q3(.122,.168,.058),c,0,8,5)
	k.sign_("toy",q3(0,1.69,0),1.26,.42,.09)
	for i in 2:
		k.box(q3(0,.548+i*.29,.12-i*.32),q3(1.94,.07,.38),"ffb139")
		for j in 12:
			var p=q3((j-5.5)*.15,.612+.29*i,.12-i*.32)
			var c=["ff9e22","68cee8","e23d67","57ac6c","7c54bd"][(j*3+i)%5]
			k.box(p,q3(.124,.237,.175),c)
			k.box(p+q3(0,.068,.09),q3(.101,.068,.006),"fff0ce")
			k.box(p+q3(0,.169,.09),q3(.083,.017,.006),"ffdb42")
	lamp(q3(0,.41,.76),2.95,"ffbd76",.83)
	k.at=save

func memory():
	# 2000~2010년대의 동네 살림
	start()
	candy(-30.3,60.4,PI)
	candy(16.6,60.4,PI)
	trampoline(q3(36.8,0,26.5),2.5)
	tvs(q3(43.2,0,60.6),PI)
	tvs(q3(-31.6,0,60.6),PI)
	clothesline(q3(-29.6,3.75,7.6),q3(-22.4,3.75,7.6),6)
	clothesline(q3(-21.2,8.2,-10.4),q3(-21.2,8.2,-18.2),6)
	clothesline(q3(18.6,8.2,-9.6),q3(22.6,8.2,-15.6),5)
	clothesline(q3(18.8,12.8,-26.2),q3(22.6,12.8,-31.8),5)
	clothesline(q3(-31.4,12.8,-27.4),q3(-24.4,12.8,-27.4),6)
	# 비디오 가게 앞 반납함과 만화책 선반
	k.hard=false
	k.box(q3(-20.6,0,60.9),q3(.7,1.05,.5),"2443a8",0)
	k.box(q3(-20.6,.72,60.62),q3(.5,.08,.04),"1a1430",0)
	for i in 3:
		k.box(q3(21.6,.12+i*.42,60.8),q3(1.5,.05,.36),"b8885a",5)
		for j in 11: k.box(q3(20.95+j*.13,.17+i*.42,60.8),q3(.10,.27+.03*((i+j)%3),.24),["ff6a5a","ffd24a","5fb8f0","7fd08a","f4ecd8","c08ae8"][(i*5+j)%6],0)
	k.hard=true
	finish()
	for q in [[-33.4,60.,"chick"],[-22.6,60.2,"toy"],[.2,60.6,"game"],[11.8,60.2,"tteok"],[23.6,60.2,"land"],[33.8,60.,"nood"],[41.8,59.8,"wash"]]: toy("sign",q[0],0,q[1],PI+.25*sin(q[0]),q[2])
	toy("sign",-31.8,1.6,6.8,1.3,"ice")
	toy("sign",23.6,1.6,-1.6,-1.4,"hair")
	toy("sign",-19.4,12,-65.2,0.,"game")
	toy("sign",20.4,12,-62.4,-.3,"pork")
	for q in [[-28.4,60.7],[-26.6,60.7],[38.6,60.9]]: toy("gacha",q[0],0,q[1],PI)
	for q in [[-24.6,60.3],[-23.6,60.4],[-1.6,60.9]]: toy("arcade",q[0],0,q[1],PI)
	for q in [[-29.6,0,33,1.57],[8.9,0,41.6,.3],[-19,1.6,-6.6,.4],[20.8,6,-22.8,0],[-24.5,10.6,-39.2,.2],[-6.6,12,-52.,.5]]: toy("vend",q[0],q[1],q[2],q[3])
	for q in [[13.4,0,41.8],[-20.6,0,15.4],[33.4,0,18.4],[-36.6,0,43.],[-6.9,1.6,3.6],[21.6,1.6,-5.6],[-6.8,6,-20.6],[31.4,6,-9.4],[-7.4,10.6,-37.4],[7.2,10.6,-37.6],[12.8,12,-46.4],[-35.6,12,-56.4]]: toy("crate",q[0],q[1],q[2],q[0])
	for q in [[4.4,0,33.4],[4.4,0,31.],[4.4,0,28.6],[-4.6,0,22.4],[-4.6,0,20.],[24.4,0,55.4],[-8.8,12,-47.],[8.4,12,-47.]]: toy("cone",q[0],q[1],q[2])

func garden():
	start()
	# 광장 화단과 가로수 밑 풀
	for q in [[-41,41,.9,1],[-33,24,.8,2],[37,14,.9,3],[35,40,.8,4],[-43,57,.8,5],[43,57,.8,6]]:
		bush(q3(q[0]+.9,0,q[1]+.3),q[2]*.55,"5fb45c",q[3],["ff8ab0","fff0a0","ff7a5a"][q[3]%3])
		bush(q3(q[0]-.8,0,q[1]-.4),q[2]*.45,"4aa060",q[3]+3)
		weeds(q3(q[0]-1.3,0,q[1]+.6),q3(q[0]+1.4,0,q[1]+.8),9,q[3])
	for q in [[-39.6,60.9,0,4,0],[-29.8,61.2,0,3,1],[-6.4,61.4,0,3,2],[4.6,61.,0,4,3],[16.,61.4,0,3,1],[26.6,60.9,0,4,2],[37.2,61.2,0,3,0]]: pots(q3(q[0],0,q[1]),q[2],q[3],q[4])
	for q in [[-25.2,60.7,.3,"e85a5a"],[-24.5,60.8,.25,"4a90d8"],[14.2,60.7,.3,"3fae86"],[43.6,20.,1.8,"f0b83a"]]: bike(turn(q[2],q3(q[0],0,q[1])),q[3])
	for q in [[-45.8,53.6,-4.2,53.6,26],[4.2,53.6,45.8,53.6,26],[-45.8,44.3,-27,44.3,12],[27,44.3,45.8,44.3,12],[-45.9,69.9,45.9,69.9,40]]: weeds(q3(q[0],0,q[1]),q3(q[2],0,q[3]),q[4],int(q[0]))
	finish()
	start()
	# 언덕 동네의 문 앞과 담 밑
	for q in [[-19,1.6,3.,0,3,0],[-32.,1.6,.6,1.57,3,1],[-9.2,6,-12.4,1.57,3,2],[-29,6,-13.6,0,4,3],[-20,10.6,-28.6,0,4,1],[-33.2,10.6,-29.,1.57,3,2],[9.4,1.6,1.9,0,3,1],[24.2,1.6,5.4,-1.57,3,2],[8.7,6,-13.,-1.57,3,0],[22.8,6,-21.4,0,4,3],[9.8,10.6,-28.6,0,4,2],[25.,10.6,-29.1,0,3,1]]: pots(q3(q[0],q[1],q[2]),q[3],q[4],q[5])
	for q in [[-27.,6,-9.4,-40.,6,-9.4,14],[-5.8,10.6,-25,-5.8,10.6,-39,14],[5.8,10.6,-25,5.8,10.6,-39,14],[-45.6,1.6,9.,-29.,1.6,9.,12],[-33,12,-43.,-7,12,-43.,20],[7,12,-43.,32,12,-43.,20],[-45,12,-79.2,45,12,-79.2,36]]: weeds(q3(q[0],q[1],q[2]),q3(q[3],q[4],q[5]),q[6],int(q[2]))
	for q in [[-29,1.6,5.9,.5,2,"ff9ac8"],[-22.5,6,-12.2,.5,4,"fff0a0"],[-26,10.6,-35.1,.55,7,"ff7a5a"],[20,1.6,2.7,.5,3,"ff8ab0"],[32,6,-10.1,.5,5,"fff0a0"],[21,10.6,-27.2,.5,6,"ff9ac8"]]: bush(q3(q[0],q[1],q[2]),q[3],"58b060",q[4],q[5])
	for i in 9: bush(q3(-40.+i*9.7,12,-78.2),.6+.12*(i%3),["58b060","6abc54","4aa06a"][i%3],i,["ff9ac8",null,"fff0a0"][i%3])
	for q in [[-20.9,1.6,1.6,1.4,"3f8ad0"],[24.,6,-22.6,.4,"e85a5a"],[-12.6,12,-50.6,.2,"f0b83a"]]: bike(turn(q[3],q3(q[0],q[1],q[2])),q[4])
	finish()

func pole(o,h=7.4):
	k.hard=false
	k.tube(o,o+Vector3(0,h,0),.15,.11,"a8a4b8",12,7)
	k.box(o+Vector3(0,h-.7,0),Vector3(1.9,.14,.14),"6a6480",5)
	k.tube(o+Vector3(.3,h-2.3,0),o+Vector3(.3,h-1.4,0),.26,.26,"8f9ab8",0,8)
	k.box(o+Vector3(0,.8,0),Vector3(.34,.9,.34),"ffd23f",0)
	for i in 3:
		k.box(o+q3(0,.88+.256*i,0),q3(.348,.094,.348),"29263a")
	for side in [-1,1]:
		var base=o+q3(0,1.94,side*.158)
		k.box(base,q3(.232,.351,.015),"fff4d3")
		k.box(base+q3(0,.262,side*.012),q3(.218,.069,.015),"eb5b53")
		for j in 4: k.box(base+q3(-.01,.057+j*.047,side*.012),q3(.161-j*.019,.014,.013),"393d58")
	k.hard=true

func street(o,face=0.,s="ffe2a0"):
	# 가로등
	k.hard=false
	var d=Basis(Vector3.UP,face)*Vector3(0,0,1)
	k.tube(o,o+Vector3(0,5.4,0),.09,.06,"5a5672",0,6)
	k.tube(o+Vector3(0,5.35,0),o+Vector3(0,5.7,0)+d*1.5,.05,.05,"5a5672",0,5,false)
	k.box(o+Vector3(0,5.6,0)+d*1.6,Vector3(.5,.14,.5),"5a5672",0)
	k.box(o+Vector3(0,5.52,0)+d*1.6,Vector3(.4,.09,.4),s,9)
	k.hard=true
	lamp(o+d*1.9+Vector3(0,.03,0),3.4,s,.6)

func wire(a,b,sag=.8,bulbs=false):
	var keep=k
	k=thin
	k.hard=false
	for off in [0.] if bulbs else [-.8,0.,.8]:
		var side=(b-a).normalized().cross(Vector3.UP)*off
		var pts=[]
		for i in 9:
			var t=i/8.
			pts.append(a.lerp(b,t)+side-Vector3(0,sin(t*PI)*sag,0))
		k.ink=0.
		for i in 8:
			k.tube(pts[i],pts[i+1],.03,.03,"1a1630",0,3,false)
			if bulbs:
				for j in 2:
					var q=pts[i].lerp(pts[i+1],j*.5+.25)
					k.ball(q-Vector3(0,.13,0),.1,["ffe07a","ff8ab8","7ff4ff","b8ff8a"][(i*2+j)%4],9,6,4)
		k.ink=1.
		if off==0.: rail(pts,"전깃줄")
	k.hard=true
	k=keep

func vent(o,v=17.,face=0.):
	# 환풍구: 밟으면 바람이 띄워 준다.
	var keep=k.at
	k.at=keep*turn(face,o)
	soft(func():
		k.box(q3(0,0,0),q3(2.9,.1,2.9),"5a5672",0)
		k.ink=.6
		for i in 6: k.box(q3(-1.05+i*.42,.08,0),q3(.12,.06,2.4),"2a2540",0)
		for i in 3:
			var z=.75-i*.75
			for s in [-1,1]: k.hexa([q3(-.62*(s+1)*.5,.13,z+.16),q3(.62*(1-s)*.5,.13,z+.16),q3(.62*(1-s)*.5,.13,z-.1),q3(-.62*(s+1)*.5,.13,z-.1),q3(-.62 if s>0 else 0.,.17,z+(.3 if s>0 else 0.)),q3(0. if s>0 else .62,.17,z+(0. if s>0 else .3)),q3(0. if s>0 else .62,.17,z+(-.26 if s>0 else .06)),q3(-.62 if s>0 else 0.,.17,z+(.06 if s>0 else -.26))],NEON,9)
		k.ink=1.
		k.box(q3(0,0,-1.75),q3(1.5,1.7,.24),"3a3650",0)
		k.box(q3(0,.35,-1.6),q3(.36,1.,.06),"ffe14a",9))
	lamp(q3(0,.2,0),2.6,NEON,.8)
	pads.append([k.at*Vector3.ZERO,v])
	k.at=keep

func light_road(pts):
	# 하늘을 가로지르는 네온 지하철 노선. 역마다 동그라미가 있다.
	var out=[]
	for i in pts.size()-1:
		for j in 8: out.append(pts[i].cubic_interpolate(pts[i+1],pts[maxi(i-1,0)],pts[mini(i+2,pts.size()-1)],j/8.))
	out.append(pts[-1])
	k.hard=false
	k.ink=0.
	for i in out.size()-1: k.tube(out[i],out[i+1],.11,.11,"3dffa0",9,5,false)
	for i in range(1,pts.size()-1,2):
		var a=out[i*8]
		var d=(out[i*8+1]-a).normalized()
		var x=d.cross(Vector3.UP).normalized()
		for j in 16:
			var t0=TAU*j/16.
			var t1=TAU*(j+1)/16.
			var y=x.cross(d)
			k.tube(a+(x*cos(t0)+y*sin(t0))*1.7+Vector3.UP*.8,a+(x*cos(t1)+y*sin(t1))*1.7+Vector3.UP*.8,.09,.09,"ffffff" if j%4 else "ff5fa8",9,4,false)
	k.ink=1.
	k.hard=true
	rail(out,"네온 노선")
	return out

# 자동차: 단면을 이어 만든 둥근 차체. kind 0 승용차, 1 승합차. 앞은 +z.
func curve_(keys,z):
	for i in keys.size()-1:
		if z<=keys[i+1][0] or i==keys.size()-2:
			var a=keys[i]
			var b=keys[i+1]
			var u=clampf((z-a[0])/(b[0]-a[0]),0.,1.)
			return lerpf(a[1],b[1],u*u*(3.-2.*u))
	return 0.

func car(xf,s,kind=0):
	var keep=k.at
	k.at=keep*xf
	var van=kind==1
	var L=2.1 if not van else 2.4
	var W=.93 if not van else .95
	var belt=.92 if not van else 1.14
	var top=[[-L,.80],[-1.86,.98],[-1.32,1.05],[-.72,1.47],[-.15,1.53],[.30,1.49],[1.06,.99],[1.80,.87],[L,.66]] if not van else [[-L,1.72],[-2.25,1.92],[-1.,1.98],[1.0,1.96],[1.42,1.86],[2.02,1.14],[2.26,1.00],[L,.72]]
	var plan=func(z): return W*(1.-.17*pow(absf(z)/L,7.))
	var side=func(z,v): # 옆면: v 0 허리, 1 지붕 모서리
		var t=curve_(top,z)
		var up=clampf((t-belt)/.5,0.,1.)
		var b=minf(belt,t-.05)
		return Vector2(lerpf(plan.call(z)*.985,plan.call(z)-lerpf(.10,.24 if not van else .11,up),v),lerpf(b,t-.045,v))
	var Z=[-L,-L+.03,-L+.10,-L+.24]
	for i in 17: Z.append(lerpf(-L+.36,L-.36,i/16.))
	Z.append_array([L-.24,L-.10,L-.03,L])
	var rows=[]
	for z in Z:
		var e=smoothstep(L-.13,L,absf(z))    # 앞뒤 끝은 둥글게 말린다
		var half=[]
		var w=plan.call(z)*(1.-.07*e)
		var a=side.call(z,0.)
		var b=side.call(z,1.)
		half.append(Vector2(w*.90,.27+.10*e))
		half.append(Vector2(w*.985,.34+.07*e))
		half.append(Vector2(w*1.01,.56))
		half.append(Vector2(minf(a.x,w),a.y-.10*(1.-.4*e)))
		half.append(Vector2(minf(a.x,w)*.985,a.y-.05*e))
		half.append(Vector2(minf(b.x,w*.98),b.y-.05*e))
		half.append(Vector2(minf(b.x,w*.98)-.07,b.y+.040-.05*e))
		half.append(Vector2(minf(b.x,w)*.45,b.y+.056-.05*e))
		var row=[]
		for q in half: row.append(q3(-q.x,q.y,z))
		half.reverse()
		for q in half: row.append(q3(q.x,q.y,z))
		rows.append(row)
	k.hard=true
	k.skin(rows,s)
	# 앞뒤 막음
	for e in [0,rows.size()-1]:
		k.begin()
		var row=rows[e]
		var mid=q3(0,.56,Z[e]+(.025 if e else -.025))
		for i in row.size()-1:
			if e: k.tri(mid,row[i+1],row[i],k.c(s,0))
			else: k.tri(mid,row[i],row[i+1],k.c(s,0))
		k.done()
	k.hard=false
	var ink_=k.ink
	var glass="27304f"
	var shine="7fa6cc"
	# 옆 유리: 기둥을 남기고 두 장, 위로 갈수록 기운다. 비스듬한 빛 한 줄.
	var panes=[[-1.02,-.10,-.62,-.12],[-.02,.80,.0,.34]] if not van else [[-2.05,-.95,-2.02,-.95],[-.85,.45,-.85,.45],[.55,1.60,.55,1.34]]
	for x in [-1.,1.]:
		for p in panes:
			var g=func(u,v,off):
				var z=lerpf(lerpf(p[0],p[1],u),lerpf(p[2],p[3],u),v)
				var q=side.call(z,.10+.76*v)
				return q3(x*(q.x+off),q.y+.01,z)
			k.ink=.5
			k.begin()
			for i in 3:
				var q=[g.call(i/3.,0.,.014),g.call((i+1)/3.,0.,.014),g.call((i+1)/3.,1.,.014),g.call(i/3.,1.,.014)]
				if x>0: q=[q[1],q[0],q[3],q[2]]
				k.quad(q[0],q[1],q[2],q[3],k.c(glass,0))
			k.done()
			k.ink=0.
			for h in [[.22,.36],[.42,.47]]:
				var q=[g.call(h[0],.05,.022),g.call(h[1],.05,.022),g.call(h[1]+.22,.95,.022),g.call(h[0]+.22,.95,.022)]
				if x>0: q=[q[1],q[0],q[3],q[2]]
				k.quad(q[0],q[1],q[2],q[3],k.c(shine,0))
	# 앞뒤 유리: 지붕 곡선을 그대로 따라간다.
	for g_ in ([[.40,1.00,.012],[-.80,-1.26,.012]] if not van else [[1.46,1.98,.014],[-2.30,-2.36,.03]]):
		if van and g_[0]<0.:
			k.ink=.5
			k.rbox(q3(0,1.20,-L-.01),q3(1.46,.50,.05),glass,0,.02)
			continue
		for layer in 2:
			k.ink=.5 if layer==0 else 0.
			k.begin()
			for i in 4:
				var f=func(u,x):
					var z=lerpf(g_[0],g_[1],u)
					var b=side.call(z,1.)
					return q3(x*(b.x-.09),b.y+.052+g_[2]+.008*layer-.016*absf(x)*absf(x),z+signf(z)*(.012+.006*layer))
				var x0=-.98
				var x1=.98
				if layer:
					x0=-.55+.42*(i/4.)
					x1=x0+.16
				var q=[f.call(i/4.,x0),f.call(i/4.,x1),f.call((i+1)/4.,x1),f.call((i+1)/4.,x0)]
				if (q[1]-q[0]).cross(q[2]-q[0]).y<0.: q=[q[1],q[0],q[3],q[2]]
				k.quad(q[0],q[1],q[2],q[3],k.c([glass,shine][layer],0))
			k.done()
	k.ink=ink_
	var axle=[-1.28,1.30] if not van else [-1.45,1.55]
	for x in [-1.,1.]:
		for z in axle:
			# 바퀴집, 타이어, 은색 바퀴살
			k.ink=0.
			for i in 9:
				var a0=PI*i/9.
				var a1=PI*(i+1)/9.
				var o=q3(x*(W+.012),.36,z)
				var q=[o,o+q3(0,sin(a0)*.445,cos(a0)*.445),o+q3(0,sin(a1)*.445,cos(a1)*.445)]
				k.tri(q[0],q[2] if x>0 else q[1],q[1] if x>0 else q[2],k.c("1a1626",0))
			k.ink=ink_
			k.tube(q3(x*(W-.17),.35,z),q3(x*(W+.045),.35,z),.35,.35,"2a2536",0,16)
			k.ink=.4
			k.tube(q3(x*(W+.02),.35,z),q3(x*(W+.060),.35,z),.225,.205,"c9cddb",0,14)
			k.ink=0.
			for i in 5:
				var a0=TAU*i/5.
				k.ball(q3(x*(W+.060),.35+sin(a0)*.125,z+cos(a0)*.125),q3(.012,.036,.036),"4a4660",0,6,4)
			k.tube(q3(x*(W+.05),.35,z),q3(x*(W+.080),.35,z),.055,.045,"eef0f6",0,8)
			k.ink=ink_
		# 등, 거울, 손잡이, 문 틈
		k.ink=.6
		k.ball(q3(x*(W*.66),.66 if not van else .78,L-.09),q3(.19,.095,.10),"fff3c8",9,10,6)
		k.ball(q3(x*(W*.86),.62 if not van else .74,L-.20),q3(.07,.055,.10),"ffa040",9,8,5)
		k.rbox(q3(x*(W*.70),.60 if not van else .82,-L+.005),q3(.36,.17 if not van else .30,.10),"e8344a",9,.04)
		var mz=.86 if not van else 1.50
		k.rbox(q3(x*(W+.07),1.0 if not van else 1.22,mz),q3(.16,.13 if not van else .20,.10),s,0,.035)
		k.ink=0.
		for z in ([-.06,.84,-1.0] if not van else [.50,1.62,-.90]):
			var a=side.call(z,0.)
			k.box(q3(x*(W+.004),.40,z),q3(.012,a.y-.42,.014),"3a3450",0)
		for z in ([.10,-.86] if not van else [.68,-.75]): k.rbox(q3(x*(W+.012),belt-.15,z),q3(.03,.035,.15),"e6e8f0",0,.012)
		k.ink=ink_
		# 옆 띠
		k.ink=0.
		k.box(q3(x*(W+.010),.50,0.),q3(.02,.045,(axle[1]-axle[0])-.95),"3a3450",0)
		k.ink=ink_
	for e in [1.,-1.]:
		k.rbox(q3(0,.30,e*(L-.02)),q3(W*1.86,.17,.17),"e2e4ee" if not van else "4a4660",0,.06)
		k.ink=0.
		k.box(q3(0,.335,e*(L+.072)),q3(.42,.105,.012),"f6f2e0",0)
		k.box(q3(0,.365,e*(L+.080)),q3(.28,.045,.006),"3a4a6a",0)
		k.ink=ink_
	# 그릴
	k.ink=.4
	k.rbox(q3(0,.585 if not van else .70,L-.035),q3(.62,.13,.06),"2a2538",0,.03)
	k.ink=0.
	for i in 3: k.box(q3(0,.605+.035*i if not van else .72+.035*i,L-.0),q3(.58,.010,.012),"c9cddb",0)
	k.ink=ink_
	if van: # 짐받이
		for x in [-.62,.62]: k.tube(q3(x,2.07,-1.9),q3(x,2.07,.9),.022,.022,"c9cddb",0,6)
		for z in [-1.6,-.5,.6]: k.tube(q3(-.62,2.07,z),q3(.62,2.07,z),.018,.018,"c9cddb",0,6)
	k.hard=true
	for x in [-.62,.62]: rail([q3(x,1.58 if not van else 2.08,.25),q3(x,1.58 if not van else 2.08,-.65 if not van else -1.9)],"차 지붕")
	k.at=keep

func island(o,r,s,name_):
	# 하늘에 뜬 동네 조각
	k.hard=false
	k.ball(o-Vector3(0,r*.55,0),Vector3(r,r*.62,r),"6a6480",3,9,6,.14,r)
	k.ink=0.
	k.tube(o-Vector3(0,.95,0),o-Vector3(0,.75,0),r*1.03,r*1.03,"ff5fa8",9,16)
	k.ink=1.
	k.hard=true
	k.tube(o-Vector3(0,.6,0),o,r,r,"b9b2c6",13,16)
	shop(turn(s,o),r*.95,r*.62,1,PEACH,16,[name_],[],int(r))

func _init():
	add_child(body)
	add_child(roofs)
	plaza()
	hill()
	west_side()
	east_side()
	upper()
	sky_road()
	garden()
	memory()
	far()
	var m=thin.node()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	add_child(pools())
	shade_leaves()
	puddles=mirror()
	add_child(puddles)
	train=make_train()
	add_child(train)

func ground(x0,x1,z0,z1,y,s,kind):
	k.ink=0.
	k.begin()
	k.quad(q3(x0,y,z1),q3(x1,y,z1),q3(x1,y,z0),q3(x0,y,z0),k.c(s,kind))
	k.ink=1.

func kicker(x,z,a,h=1.35,l=3.8,s="ff8a4a"):
	k.at=turn(a,q3(x,0,z))
	k.hexa([q3(-1.6,-.2,l*.5),q3(1.6,-.2,l*.5),q3(1.6,-.2,-l*.5),q3(-1.6,-.2,-l*.5),q3(-1.6,.02,l*.5),q3(1.6,.02,l*.5),q3(1.6,h,-l*.5),q3(-1.6,h,-l*.5)],s,5)
	soft(func():
		# 화살표 세 개
		var co=k.c("fff6d0",9)
		var at_=func(x,u): return q3(x,.02+(h-.02)*u+.03,l*(.5-u))
		for i in 3:
			var u=.2+i*.24
			for q in [[at_.call(-.7,u),at_.call(0.,u+.13),at_.call(0.,u+.24),at_.call(-.7,u+.11)],[at_.call(0.,u+.13),at_.call(.7,u),at_.call(.7,u+.11),at_.call(0.,u+.24)]]:
				k.tri(q[0],q[1],q[2],co)
				k.tri(q[0],q[2],q[3],co))
	k.at=Transform3D.IDENTITY

func plaza():
	start()
	ground(-46,46,10,44.6,0,ROAD,4)
	ground(-46,46,53.4,70,0,WALK,13)
	ground(-46,-26,10,44.6,.03,WALK,13)
	ground(26,46,10,44.6,.03,WALK,13)
	k.hard=false
	for i in 7: ground(-.12,.12,12.4+i*4.6,15+i*4.6,.02,"ffe07a",0)
	for x in [-5.2,5.2]: ground(x-.08,x+.08,10,44,.02,"f4f0fa",0)
	for i in 10: ground(-4.8+i*1.,-4.2+i*1.,37.4,41.4,.022,"f4f0fa",0)
	for i in 6: ground(-22,-18,13+i*1.1,13.6+i*1.1,.02,"f4f0fa",0)
	# 광장 바닥 번개 무늬
	k.ink=0.
	k.tube(q3(16,.005,25),q3(16,.02,25),6.2,6.2,"ff5fa8",0,30)
	k.tube(q3(16,.005,25),q3(16,.03,25),5.7,5.7,"3a3270",0,30)
	k.begin()
	var bolt=[Vector2(-.6,-4.6),Vector2(2.6,-4.6),Vector2(.9,-.9),Vector2(3.,-.9),Vector2(-1.8,4.8),Vector2(-.4,.7),Vector2(-2.7,.7)]
	for t in Geometry2D.triangulate_polygon(PackedVector2Array(bolt)): pass
	var tr=Geometry2D.triangulate_polygon(PackedVector2Array(bolt))
	for i in range(0,tr.size(),3):
		var v=[]
		for j in 3: v.append(q3(16+bolt[tr[i+j]].x,.045,25+bolt[tr[i+j]].y))
		if (v[1]-v[0]).cross(v[2]-v[0]).y<0: v=[v[0],v[2],v[1]]
		k.tri(v[0],v[1],v[2],k.c("ffe14a",0))
	k.ink=1.
	k.hard=true
	# 개울 자리의 커다란 반원 스케이트장
	var r=2.8
	var a=PI*.44
	k.begin()
	k.grid(func(u,w):
		var x=lerpf(-46,46,u)
		if w<.36:
			var t=(1.-w/.36)*a
			return q3(x,-r*cos(t),53.4-(r*sin(a)-r*sin(t)))
		if w>.64:
			var t=((w-.64)/.36)*a
			return q3(x,-r*cos(t),44.6+(r*sin(a)-r*sin(t)))
		return q3(x,-r,lerpf(53.4-r*sin(a),44.6+r*sin(a),(w-.36)/.28)),23,22,"b4bab8",12,func(u,w): return Vector2(u*92,w*11))
	k.done()
	k.hard=false
	for x in [-30,-10,10,30]:
		ground(x-6,x+6,48.7,49.3,-2.78,["ff5fa8","7ff4ff","ffe14a","b08aff"][int((x+30)/20)],9)
		lamp(q3(x,-2.74,49),4.2,["ff5fa8","7ff4ff","ffe14a","b08aff"][int((x+30)/20)],.5)
	k.hard=true
	for z in [44.6,53.4]:
		for s in [[-46,-4],[4,46]]: rail([q3(s[0],.06,z),q3(s[1],.06,z)],"스케이트장 턱")
	k.hexa([q3(-4,-.35,53.8),q3(4,-.35,53.8),q3(4,-.35,44.2),q3(-4,-.35,44.2),q3(-4,.03,53.8),q3(4,.03,53.8),q3(4,.03,44.2),q3(-4,.03,44.2)],"9c9fa2",12)
	for x in [-3.9,3.9]: handrail([q3(x,0,54),q3(x,0,44)],.8,"7ff4ff")
	bank(q3(-46,0,44.6),q3(-46,0,10),3.)
	bank(q3(46,0,10),q3(46,0,44.6),3.)
	k.box(q3(-46.5,-3,38),Vector3(1.,9.,64),"a5a7a2",12)
	k.box(q3(46.5,-3,38),Vector3(1.,9.,64),"a5a7a2",12)
	k.box(q3(0,-3,70.6),Vector3(94,8.4,1.),"a5a7a2",12)
	rail([q3(-46,5.45,70.6),q3(46,5.45,70.6)],"담장")
	rail([q3(-46.5,6.05,70),q3(-46.5,6.05,6)],"담장")
	rail([q3(46.5,6.05,70),q3(46.5,6.05,6)],"담장")
	k.at=turn(PI*.5,q3(-45.98,3.9,27))
	k.sign_("ad1",Vector3.ZERO,3.6,3.6,.0)
	k.at=turn(-PI*.5,q3(45.98,3.9,30))
	k.sign_("ad2",Vector3.ZERO,3.6,3.6,.0)
	k.at=Transform3D.IDENTITY
	finish()
	start()
	# 남쪽 상가 거리
	shop(turn(PI,q3(-37,0,65)),9,8,3,BRICK,23,["chick","pc","sing"],["t_pc"],1,"ffd23f")
	shop(turn(PI,q3(-26.5,0,65.4)),9.5,8,2,LEMON,16,["toy","ping"],[],2,"3f7fe8")
	conv(turn(PI,q3(-14.5,0,65)))
	shop(turn(PI,q3(-3.4,0,65.6)),8.6,8,4,"b0a8ec",16,["game","beer","kwon"],["t_game"],3,"8affb0")
	shop(turn(PI,q3(7.6,0,65.2)),9.6,8,2,PEACH,23,["tteok","hair"],["t_nail"],5,"ff5a3a")
	shop(turn(PI,q3(18.8,0,65.6)),9.6,8,3,MINT,16,["mandu","land","book"],[],6,"ff8a4a")
	shop(turn(PI,q3(29.6,0,65)),9,8,4,BRICK,23,["pork","nood","sing"],["t_sing","t_go"],7,"ff4a5a")
	shop(turn(PI,q3(39.6,0,65.4)),8.6,8,2,SKY_,16,["wash","cat"],["t_cafe"],8,"8fd4f0")
	finish()
	start()
	# 다리 위를 지나는 고가 전철
	k.box(q3(0,7.2,49),q3(104,.5,5.4),"a5a7a2",12,["5a5672",12])
	for z in [46.35,51.65]:
		k.box(q3(0,7.7,z),q3(104,.75,.2),"d2d0c4",12)
		rail([q3(-46,8.5,z),q3(46,8.5,z)],"고가 난간")
	for x in [-34,-12,12,34]:
		k.box(q3(x,-2.8,49),q3(1.5,10,1.8),"b0b0aa",12)
		k.box(q3(x,6.2,49),q3(2.,1.1,5.2),"b0b0aa",12)
	k.hard=false
	for z in [48.2,49.8]: k.box(q3(0,7.72,z),q3(104,.12,.12),"c8c8d8",0)
	k.sign_("station",q3(-20,8.9,51.9),6.4,1.6,.2)
	k.at=turn(PI,q3(20,8.9,46.1))
	k.sign_("station",Vector3.ZERO,6.4,1.6,.2)
	k.at=Transform3D.IDENTITY
	k.ink=0.
	for z in [46.2,51.8]: k.box(q3(0,7.25,z),q3(104,.1,.06),"7ff4ff",9)
	k.ink=1.
	k.hard=true
	# 육교
	k.box(q3(0,4.9,14),q3(28,.4,3.2),"9c9fa2",12,["b9b2c6",13])
	for z in [12.45,15.55]: handrail([q3(-14,5.3,z),q3(14,5.3,z)],.9,"7ff4ff")
	for s in [-1,1]:
		stairs(s*14.-1.6,s*14.+1.6,Vector2(25.5,0),Vector2(15.6,5.3))
		k.box(q3(s*14.,4.9,14.),q3(3.2,.4,3.2),"9c9fa2",12,["b9b2c6",13])
		for x in [-1.55,1.55]: handrail([q3(s*14.+x,0,25.5),q3(s*14.+x,5.3,15.6)],.9,"7ff4ff")
		k.box(q3(s*9.4,0,14),q3(.7,4.9,.7),"b0b0aa",12)
	soft(func():
		k.sign_("banner",q3(0,5.75,15.75),11.,1.15,.06)
		k.at=turn(PI,q3(0,5.75,12.25))
		k.sign_("banner",Vector3.ZERO,11.,1.15,.06)
		k.at=Transform3D.IDENTITY)
	kicker(-9,34,0.)
	kicker(10,34.5,PI)
	kicker(28,33,PI*.5)
	kicker(-30,17,-PI*.5)
	for q in [[-17,31,0.,5.4],[9.6,27.5,PI*.5,5.],[24,41,0.,5.4]]:
		k.at=turn(q[2],q3(q[0],0,q[1]))
		k.box(q3(0,0,0),Vector3(q[3],.5,.8),"d2d0c4",12)
		soft(func(): k.box(q3(0,.4,0),Vector3(q[3]+.04,.1,.84),"ff5fa8",0))
		for z in [-.38,.38]: rail([q3(-q[3]*.5,.54,z),q3(q[3]*.5,.54,z)],"긴 의자")
		k.at=Transform3D.IDENTITY
	handrail([q3(8,0,38),q3(20,0,38)],.6,"ff5fa8")
	handrail([q3(-41,0,34),q3(-31,0,40)],.6,"ff5fa8")
	vent(q3(-39,0,15.5),16.5)
	vent(q3(21,0,17),17.5)
	vent(q3(-14,1.6,6.6),23.)   # 비밀기지로 올라가는 바람
	car(turn(PI,q3(7.4,0,20)),"ff6a7a")
	car(turn(0.,q3(-7.4,0,31)),"5fb8f0")
	car(turn(.1,q3(-7.4,0,40)),"ffd84a",1)
	# 짐칸 비탈이 달린 트럭
	k.at=turn(.35,q3(-9.5,0,19.5))
	k.rbox(q3(0,.55,.6),Vector3(2.1,.25,3.6),"3fb0a0",0,.05)
	k.rbox(q3(0,.45,-1.95),Vector3(2.08,.92,1.5),"4fc8b4",0,.14)
	k.hexa([q3(-1.,1.2,-1.24),q3(1.,1.2,-1.24),q3(1.,1.2,-2.66),q3(-1.,1.2,-2.66),q3(-.92,2.12,-1.28),q3(.92,2.12,-1.28),q3(.92,2.12,-2.30),q3(-.92,2.12,-2.30)],"4fc8b4",0)
	k.hard=false
	k.rbox(q3(0,2.08,-1.79),Vector3(1.92,.12,1.10),"5fd8c4",0,.055)
	k.quad(q3(.84,1.32,-2.635),q3(-.84,1.32,-2.635),q3(-.80,2.0,-2.372),q3(.80,2.0,-2.372),k.c("27304f",0))
	k.quad(q3(.30,1.34,-2.645),q3(.12,1.34,-2.645),q3(-.10,1.98,-2.395),q3(.08,1.98,-2.395),k.c("7fa6cc",0))
	for x in [-1.,1.]:
		var p=[q3(x*1.005,1.32,-1.42),q3(x*1.005,1.32,-2.48),q3(x*.945,2.0,-2.24),q3(x*.945,2.0,-1.42)]
		if x>0: p=[p[1],p[0],p[3],p[2]]
		p=p.map(func(v): return v+q3(x*.012,0,0))
		k.quad(p[0],p[1],p[2],p[3],k.c("27304f",0))
		k.rbox(q3(x*1.02,.80,.6),Vector3(.09,.42,3.6),"3a9a8c",0,.035)
		k.ball(q3(x*.72,.86,-2.70),q3(.15,.13,.06),"fff3c8",9,10,6)
		k.rbox(q3(x*.86,.62,-2.66),Vector3(.20,.10,.08),"ffa040",9,.03)
		k.rbox(q3(x*1.16,1.42,-2.42),Vector3(.12,.30,.16),"2a2f52",0,.04)
		k.rbox(q3(x*1.045,1.02,-1.62),Vector3(.03,.04,.18),"e6e8f0",0,.012)
		for z in [-1.8,1.5]:
			k.tube(q3(x*1.08-.13,.42,z),q3(x*1.08+.13,.42,z),.42,.42,"2a2536",0,16)
			k.tube(q3(x*1.18,.42,z),q3(x*1.225,.42,z),.25,.22,"c9cddb",0,12)
			k.tube(q3(x*1.20,.42,z),q3(x*1.245,.42,z),.06,.05,"eef0f6",0,8)
	k.rbox(q3(0,.38,-2.70),Vector3(2.04,.22,.20),"e2e4ee",0,.07)
	k.rbox(q3(0,.80,-2.69),Vector3(.86,.14,.06),"2a2538",0,.03)
	k.hard=true
	k.hexa([q3(-.8,-.1,5.),q3(.8,-.1,5.),q3(.8,.5,2.4),q3(-.8,.5,2.4),q3(-.8,.03,5.),q3(.8,.03,5.),q3(.8,.82,2.4),q3(-.8,.82,2.4)],"ff8a4a",5)
	k.at=Transform3D.IDENTITY
	# 버스 정류장
	k.at=turn(PI*.5,q3(-27.4,0,27))
	k.box(q3(0,2.5,0),q3(5,.14,1.9),"3f7fe8",0)
	soft(func():
		for x in [-2.4,2.4]: k.box(q3(x,0,-.85),q3(.12,2.5,.12),"5a5672",0)
		k.box(q3(0,.3,-.9),q3(4.7,2.1,.05),"8fc0e8",0)
		k.box(q3(-.4,.42,-.5),q3(3.2,.1,.5),"ffb86a",5)
		k.sign_("bus",q3(1.75,1.6,-.84),1.3,.8,.0)
		k.box(q3(0,2.4,0),q3(3.4,.08,.3),"ffffff",9))
	lamp(q3(0,.05,.3),2.8,"e8f4ff",.6)
	k.at=Transform3D.IDENTITY
	for q in [[-26.4,20,PI*.5],[-26.4,38,PI*.5],[26.4,24,-PI*.5],[26.4,40,-PI*.5],[-22,56,0.],[1,56,0.],[24,56,0.]]: street(q3(q[0],0,q[1]),q[2])
	for q in [[-41,41,1],[-33,24,2],[37,14,3],[35,40,4],[-43,57,5],[43,57,6]]: tree(q3(q[0],0,q[1]),4.8+q[2]%3*.5,["43b878","ff9ac8","5fc86a"][q[2]%3],q[2])
	soft(func():
		k.at=turn(-.5,q3(24.8,0,13))
		vend()
		k.at=Transform3D.IDENTITY)
	finish()
	for x in 7: wisps.append(q3(-28+x*4.,-1.9,49))
	for x in 5: wisps.append(q3(9+x*2.6,1.7,38))
	for x in 4: wisps.append(q3(-6+x*4.,7.,12.45))
	wisps.append(q3(-9,3.7,30))
	wisps.append(q3(10,3.7,38.4))
	# 사람들
	walks+=[[q3(-34,0,56.6),q3(34,0,56.6),q3(34,0,58.4),q3(-34,0,58.4)],[q3(-30,0,58.8),q3(20,0,58.8),q3(20,0,55.4),q3(-30,0,55.4)],[q3(-28.6,0,20.5),q3(-28.9,0,43),q3(-30.3,0,43),q3(-30.3,0,20.5)],[q3(30.8,0,43),q3(30.8,0,12.6),q3(33,0,12.6),q3(33,0,43)]]
	stands+=[[q3(-11.9,0,57.95),PI,"sit",1],[q3(-15.9,0,58.),0.,"sittalk",7],[q3(-27.95,0,27.5),0.,"sit",4],[q3(16,0,18.2),-PI*.5,"dance",3],[q3(13.4,0,17.4),PI*.5,"arms",5],[q3(18.6,0,17.2),PI*.5,"yes",8],[q3(-24.4,0,33),0.,"phone",2],[q3(5.6,0,57.9),-PI*.5,"talk",6],[q3(6.9,0,57.8),PI*.5,"idle",9]]
	dens+=[q3(12,0,36),q3(27,0,31),q3(-18,0,55.5),q3(-26,0,56),q3(12,0,30),q3(-14,0,38),q3(20,0,42),q3(-20,0,20),q3(-10,0,56),q3(22,0,57)]

func hill():
	start()
	k.begin()
	k.ink=0.
	var top=func(u,w): return q3(lerpf(-5,5,u),climb(lerpf(10,-40,w)),lerpf(10,-40,w))
	k.grid(top,2,30,ROAD,4,func(u,w): return Vector2(u*10,w*52))
	k.hard=false
	k.grid(func(u,w): return q3(lerpf(-4.1,4.1,u),climb(lerpf(4,-10,w))+.02,lerpf(4,-10,w)),2,10,"c8506a",4,func(u,w): return Vector2(u*8,w*15))
	k.grid(func(u,w): return q3(lerpf(-.12,.12,u),climb(lerpf(9,-39,w))+.035,lerpf(9,-39,w)),1,30,"ffe07a",0)
	for s in [-1,1]: k.grid(func(u,w): return q3(lerpf(s*4.4-.12,s*4.4+.12,u),climb(lerpf(10,-40,w))+.035,lerpf(10,-40,w)),1,30,"f4f0fa",0)
	k.hard=true
	k.ink=1.
	for s in [-1,1]:
		k.begin()
		k.grid(func(u,w):
			var z=lerpf(10,-40,u if s>0 else 1.-u)
			return q3(s*5.,lerpf(-2.,climb(z),w),z),30,1,STONE,3,func(u,w): return Vector2(u*52,w*8))
		k.done()
	for i in 4:
		var z=1.-i*11.
		wire(q3(-6.6,climb(z)+5.4,z),q3(6.6,climb(z)+5.8,z-2.),.9,true)
	soft(func():
		k.at=turn(0,q3(5.6,3.6,9.4))
		k.tube(q3(0,-2.4,-.1),q3(0,.6,-.1),.06,.06,"8a86a0",0,5,false)
		k.sign_("slow",q3(0,.4,0),2.,.9,.08)
		k.at=Transform3D.IDENTITY)
	var ps=[]
	for z in [42,27,4,-14,-32,-52]:
		var q=q3(-6.2 if z<11 else -5.8,(terrace(z) if z<11 else 0.),z)
		pole(q)
		ps.append(q+Vector3(0,6.95,0))
	for i in ps.size()-1: wire(ps[i],ps[i+1])
	for z in [-3,-19,-35]: street(q3(5.5,terrace(z),z),-PI*.5)
	finish()
	for i in 6:
		var z=5.-i*7.
		wisps.append(q3(sin(i*1.3)*2.6,climb(z)+1.,z))
	for i in 4: wisps.append(ps[1].lerp(ps[2],.2+i*.2)+Vector3(0,.7-sin((.2+i*.2)*PI)*.8,0))
	dens+=[q3(0,climb(-8)+.1,-8),q3(1,climb(-24)+.1,-24)]

func plot(x0,x1):
	for a in [[10,-8,1.6],[-8,-24,6.],[-24,-40,10.6]]:
		k.box(q3((x0+x1)*.5,-2,(a[0]+a[1])*.5),Vector3(x1-x0,a[2]+2.,a[0]-a[1]),STONE,3,[WALK,13])

func west_side():
	start()
	plot(-46,-5)
	bank(q3(-46,1.6,-8),q3(-30,1.6,-8),2.6)
	bank(q3(-24,0,10),q3(-8,0,10),1.6)
	bank(q3(-22,6,-24),q3(-8,6,-24),2.6)
	villa(turn(0,q3(-14,1.6,-1)),10.8,7,3,PEACH,16,1)
	shop(turn(PI*.5,q3(-37.5,1.6,2.4)),9.4,6.5,2,LEMON,16,["ice","book"],["t_moon"],2,"52c8e8")
	fence(q3(-28,1.6,9.6),q3(-46,1.6,9.6),1.2)
	villa(turn(PI*.5,q3(-13,6,-16)),10.8,6.6,2,BRICK,23,3)
	villa(turn(0,q3(-34,6,-17.5)),13.5,7,3,SKY_,16,4)
	fence(q3(-24,6,-9),q3(-40,6,-9),1.1,BRICK)
	finish()
	start()
	villa(turn(0,q3(-15,10.6,-32.5)),13.5,7,2,LILAC,16,6)
	villa(turn(-PI*.5,q3(-37,10.6,-32)),10.8,7,3,CREAM,23,7)
	fence(q3(-5.4,1.6,1.),q3(-5.4,1.6,-7.6),1.2)
	fence(q3(-5.6,10.6,-24.6),q3(-5.6,10.6,-39.6),1.3,BRICK)
	fence(q3(-24,10.6,-25),q3(-46,10.6,-25),1.1)
	# 작은 놀이터: 미끄럼틀과 그네
	soft(func():
		for z in [-.6,.6]: k.tube(q3(-25,1.6,2+z),q3(-25,3.4,2+z),.06,.06,"ff5f6a",0,6)
		k.box(q3(-25,3.,2),q3(1.3,.12,1.3),"ffd23f",0)
		for x in [-1.5,1.5]: k.tube(q3(-24+x,1.6,6),q3(-24+x,4.,6),.07,.07,"5fb8f0",0,6)
		k.tube(q3(-25.5,4.,6),q3(-22.5,4.,6),.07,.07,"5fb8f0",0,6)
		for x in [-.6,.6]:
			for d in [-.2,.2]: k.tube(q3(-24+x+d,2.1,6),q3(-24+x+d,4.,6),.015,.015,"5a5672",0,3,false)
			k.box(q3(-24+x,2.05,6),q3(.5,.06,.24),"ff8a4a",0))
	k.hexa([q3(-24.4,2.95,2.5),q3(-24.4,2.95,1.5),q3(-21.4,1.62,1.5),q3(-21.4,1.62,2.5),q3(-24.4,3.1,2.5),q3(-24.4,3.1,1.5),q3(-21.4,1.72,1.5),q3(-21.4,1.72,2.5)] if false else [q3(-24.4,2.9,2.5),q3(-21.4,1.55,2.5),q3(-21.4,1.55,1.5),q3(-24.4,2.9,1.5),q3(-24.4,3.1,2.5),q3(-21.4,1.7,2.5),q3(-21.4,1.7,1.5),q3(-24.4,3.1,1.5)],"8affb0",0)
	vent(q3(-25,6,-20.5),16.,PI)
	car(turn(PI*.5,q3(-28,1.6,-4)),"f4f4fa")
	car(turn(0,q3(-23,10.6,-37)),"b08aff",1)
	for q in [[-20.6,1.6,7,0.],[-24.5,6,-11,0.],[-27,10.6,-28,0.]]: street(q3(q[0],q[1],q[2]),q[3])
	tree(q3(-29,1.6,5),5.,"ff9ac8",2)
	tree(q3(-22.5,6,-13),4.8,"43b878",4)
	tree(q3(-26,10.6,-36),5.2,"5fc86a",7)
	finish()
	for i in 5: wisps.append(q3(-18.4+i*2.2,11.2,-1))
	for i in 4: wisps.append(q3(-39.5+i*3.6,15.6,-17.5))
	stands+=[[q3(-23.4,1.6,5.3),PI*.5,"yes",10],[q3(-33.4,1.6,5.4),0.,"phone",3],[q3(-20.6,6,-10.5),-PI*.5,"talk",8],[q3(-21.4,6,-10.5),PI*.5,"idle",5]]
	dens+=[q3(-22,1.6,-4),q3(-22,6,-21),q3(-26,10.6,-31)]

func east_side():
	start()
	plot(5,34)
	k.box(q3(43.7,-2,-15),Vector3(5.4,11.,50),BRICK,23,["5a7fb0",20])
	rail([q3(41.1,9.04,10),q3(41.1,9.04,-40)],"옥상 난간")
	bank(q3(8,0,10),q3(17,0,10),1.6)
	bank(q3(23.5,0,10),q3(33,0,10),1.6)
	bank(q3(18,1.6,-8),q3(33,1.6,-8),2.6)
	villa(turn(0,q3(13.5,1.6,-2)),10.8,7,2,MINT,16,2)
	shop(turn(-PI*.5,q3(28,1.6,2)),9.4,6.6,3,"b0a8ec",16,["flower","land","hair"],["t_beer"],1,"b8ff8a")
	villa(turn(-PI*.5,q3(12.5,6,-16)),10.8,7,3,LEMON,23,5)
	villa(turn(PI,q3(27,6,-17.5)),10.8,7,2,PEACH,16,8)
	fence(q3(5.4,6,-9),q3(5.4,6,-15),1.1,BRICK)
	finish()
	start()
	villa(turn(0,q3(14,10.6,-32.5)),10.8,7,3,SKY_,23,9)
	villa(turn(0,q3(28,10.6,-33)),8.1,7,2,CREAM,16,10)
	fence(q3(5.6,10.6,-39.6),q3(5.6,10.6,-24.6),1.3)
	fence(q3(34,10.6,-24.6),q3(22,10.6,-24.6),1.1)
	# 무지개 긴 계단: 세 번 쉬어 올라간다.
	var st=[Vector2(10,0),Vector2(-4,4),Vector2(-8,4),Vector2(-21,8.4),Vector2(-25,8.4),Vector2(-38,12),Vector2(-40,12)]
	for i in 6:
		if i%2==0: stairs(34,41,st[i],st[i+1])
		else: k.box(q3(37.5,-2,(st[i].x+st[i+1].x)*.5),Vector3(7,st[i].y+2.,absf(st[i].x-st[i+1].x)),STONE,12,[WALK,13])
	for x in [34.3,37.5,40.7]: handrail(st.slice(0,6).map(func(q): return q3(x,q.y,q.x)))
	vent(q3(20.6,6,-12),16.)
	car(turn(0,q3(20.5,1.6,-3)),"8affb0")
	for q in [[20.8,1.6,6,0.],[20.5,6,-21,0.],[21,10.6,-37,0.]]: street(q3(q[0],q[1],q[2]),q[3])
	tree(q3(20,1.6,1.8),4.6,"43b878",3)
	tree(q3(32,6,-11),4.8,"ff9ac8",5)
	tree(q3(21,10.6,-28),5.,"5fc86a",6)
	finish()
	for i in 6: wisps.append(q3(37.5,1.9+i*1.85,5.-i*7.5))
	for i in 4: wisps.append(q3(10.5+i*2.4,20.3,-32.5))
	stands+=[[q3(22.4,1.6,7.6),PI,"talk",2],[q3(21.4,1.6,7.7),0.,"no",9],[q3(19.6,10.6,-26.6),0.,"lean",4]]
	dens+=[q3(23,1.6,-6.3),q3(20,6,-19),q3(21,10.6,-33)]

func stall(x,z,a,s,name_):
	# 포장마차
	k.at=turn(a,q3(x,12,z))
	k.box(q3(0,0,0),q3(4.2,.95,1.3),s,0,["f4e8d0",5])
	soft(func():
		for px in [-2,2]:
			for pz in [-.8,.9]: k.tube(q3(px,0,pz),q3(px,2.5,pz),.05,.05,"d8d4e4",0,5,false)
		k.ball(q3(-1.1,1.05,0),q3(.42,.2,.42),"e8472e",0,9,5)
		k.box(q3(.7,.95,0),q3(1.1,.14,.7),"c8b08a",0)
		for i in 5: k.tube(q3(.3+i*.2,1.05,.1),q3(.3+i*.2,1.5,0),.02,.02,"e8c88a",0,4,false)
		k.ball(q3(0,2.1,.2),.13,"fff0b8",9,7,5)
		k.sign_(name_,q3(0,2.72,1.12),3.4,.8,.08))
	k.hexa([q3(-2.3,2.35,1.4),q3(2.3,2.35,1.4),q3(2.3,2.35,-1.),q3(-2.3,2.35,-1.),q3(-2.1,2.75,.9),q3(2.1,2.75,.9),q3(2.1,3.,-.6),q3(-2.1,3.,-.6)],s,0)
	lamp(q3(0,.04,1.6),2.9,"ffb86a",.75)
	k.at=Transform3D.IDENTITY

func upper():
	start()
	k.box(q3(0,6,-60),Vector3(92,6,40),STONE,3,[WALK,13])
	k.hard=false
	ground(-5,5,-52,-40,12.03,ROAD,4)
	for q in [[10.4,"ff5fa8"],[9.9,"3a3270"],[4.6,"7ff4ff"],[4.2,"3a3270"]]:
		k.ink=0.
		k.tube(q3(0,12,-64),q3(0,12.04+.01*(11.-q[0]),-64),q[0],q[0],q[1],0,32)
	k.ink=1.
	k.hard=true
	lamp(q3(0,12.2,-64),11.,"b08aff",.35)
	# 네온 문
	for s in [-1,1]: k.box(q3(s*5.6,12,-42.5),Vector3(.9,5.6,.9),"5a5672",12)
	soft(func():
		k.box(q3(0,17.2,-42.5),Vector3(12.2,.7,.8),"5a5672",0)
		k.sign_("banner",q3(0,16.6,-42.),9.6,1.05,.06)
		k.ink=0.
		for s in [-1,1]: k.box(q3(s*5.1,12.3,-42.),Vector3(.12,4.9,.12),"ff5fa8",9)
		k.box(q3(0,17.95,-42.),Vector3(12.,.12,.12),"7ff4ff",9)
		k.ink=1.)
	rail([q3(-6.1,18.1,-42.5),q3(6.1,18.1,-42.5)],"네온 문")
	fence(q3(6.2,12,-42.5),q3(33,12,-42.5),1.3)
	fence(q3(-33,12,-42.5),q3(-6.2,12,-42.5),1.3)
	stall(-16,-52,0.,"ff8a3a","tteok")
	stall(-22.5,-52.6,.12,"ff5f6a","nood")
	stall(-29,-52.2,-.1,"ffd23f","mandu")
	shop(turn(0,q3(-26,12,-71)),14,8,2,"b0a8ec",16,["game","beer"],["t_game","t_moon"],3,"ff5fa8")
	shop(turn(-.35,q3(27,12,-68)),13,8,3,BRICK,23,["pork","pc","kwon"],["t_kwon"],1,"ffd23f")
	finish()
	start()
	k.hexa([q3(-15.6,11.8,-58.),q3(-12.4,11.8,-58.),q3(-12.4,11.8,-62.),q3(-15.6,11.8,-62.),q3(-15.6,12.03,-58.),q3(-12.4,12.03,-58.),q3(-12.4,13.5,-62.),q3(-15.6,13.5,-62.)],"ff8a4a",5)
	vent(q3(8.5,12,-54),18.5)
	vent(q3(-9,12,-74),17.5,PI)
	bank(q3(46,12,-48),q3(46,12,-79),3.)
	bank(q3(-10,12,-79.8),q3(-46,12,-79.8),2.6)
	for i in 5: tree(q3(-3+i*9.6,12,-77),5.4,["43b878","ff9ac8","5fc86a"][i%3],i*3)
	for q in [[12,-48,0.],[-10,-48,0.],[14,-74,0.],[-13,-66,0.]]: street(q3(q[0],12,q[1]),q[2],"e8d0ff")
	for q in [[q3(0,8,-80.3),Vector3(94,8.,1.)],[q3(46.6,8,-60),Vector3(1.,8.,41)],[q3(-46.6,8,-60),Vector3(1.,8.,41)],[q3(-46.5,-3,-17),Vector3(1.,16.,56)],[q3(46.8,-3,-17),Vector3(1.,16.,56)]]: k.box(q[0],q[1],"a5a7a2",12)
	finish()
	for i in 5: wisps.append(q3(-31+i*2.4,20.,-71))
	stands+=[[q3(-16.6,12,-50.1),PI*.5,"idle",6],[q3(-15.2,12,-50.1),PI*.5,"talk",1],[q3(-23,12,-50.6),PI*.5,"arms",7],[q3(-28.6,12,-50.3),PI*.5,"yes",4]]
	walks.append([q3(-34,12,-46),q3(-9,12,-46),q3(-9,12,-49),q3(-34,12,-49)])
	dens+=[q3(16,12,-50),q3(18,12,-60),q3(-14,12,-70),q3(30,12,-56)]

func sky_road():
	start()
	island(q3(27,25,-40),5.5,.4,"ice")
	island(q3(30,27,2),6.,-.6,"cat")
	island(q3(-24,22,24),5.,.9,"flower")
	# 윗마을 환풍구에서 솟아 네온 노선을 타고 섬을 지나 광장으로 내려온다.
	var a=light_road([q3(8.5,14.8,-55.),q3(8.7,17.9,-58.6),q3(12,19.6,-62.),q3(20,22,-61),q3(32,27,-52),q3(27.5,30.6,-40),q3(20,29.5,-26),q3(25,31.4,-10),q3(30,33.6,2),q3(24,29.5,16),q3(4,26,28),q3(-14,26.5,30),q3(-24,28,24),q3(-34,22,12),q3(-38,15,22),q3(-31,9,34),q3(-20,3.6,41.5),q3(-6,1.5,41)])
	for i in range(6,a.size()-4,6): wisps.append(a[i]+Vector3(0,.9,0))
	finish()

func far():
	# 아파트와 먼 도시 불빛
	start()
	k.hard=false
	ground(-260,260,71,260,-4,"7f9268",4)
	ground(-260,-47,-240,71,-4,"7f9268",4)
	ground(47,260,-240,71,-4,"7f9268",4)
	ground(-47,47,-240,-81,-4,"7f9268",4)
	for i in 9:
		var x=-74+i*18.5
		var h=30.+i*5%4*5
		k.box(q3(x,-4,-104-absf(i-4)*3),Vector3(13,h,9),["e6dccb","d6e0e4","eed8c4"][i%3],22)
		k.box(q3(x,h-4.2,-104-absf(i-4)*3+4.6),Vector3(13.2,.3,.2),["ff5fa8","7ff4ff","ffe14a"][i%3],9)
	for i in 46:
		var a=i*2.399
		var d=100.+i*41%70
		var q=q3(cos(a)*d,-4,sin(a)*d*1.05-6)
		if absf(q.x)<62 and q.z<62 and q.z>-100: q.x=signf(q.x+.1)*(66+i%9*3)
		var h=8.+i*17%34
		k.box(q,Vector3(9+i%4*3,h,9+i%3*3),["b8bcc4","a8b4c0","c8bcb4","b0b8b0"][i%4],22)
		if i%4==0: k.box(q+Vector3(0,h,0),Vector3(.3,4,.3),"ff4a6a",9)
	# 겹겹의 먼 산과 숲
	for q in [[-150,-190,70,46,"7fb09a"],[-30,-215,95,40,"94bcae"],[90,-195,80,52,"7fb09a"],[185,-120,60,38,"86b48c"],[-190,-60,60,40,"86b48c"]]: k.ball(q3(q[0],-14,q[1]),q3(q[2],q[3],34),q[4],8,13,7,.09,q[0])
	for i in 26: k.ball(q3(-150+i*12.,-3,-150-14*sin(i*1.3)),q3(9+i%3*2,8+i%4*2,7),["5f9a5a","72a85c","539060"][i%3],8,7,5,.14,i)
	# 언덕 위 전망탑
	k.ball(q3(-88,-10,-120),q3(50,34,34),"6f9a72",0,12,8,.07,2)
	k.tube(q3(-88,20,-120),q3(-88,46,-120),1.4,1.,"c8c8e0",0,8)
	k.tube(q3(-88,46,-120),q3(-88,51,-120),4.6,5.2,"8fa0d8",22,14)
	k.tube(q3(-88,51,-120),q3(-88,70,-120),.7,.1,"ff5fa8",9,6)
	k.hard=true
	finish()

func pools():
	# 바닥에 번지는 불빛: 밝기를 더하는 얇은 원판
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in glowing:
		for ring in [[0.,.55,1.,.62],[.55,1.,.62*.5,0.]]:
			for i in 20:
				var a=TAU*i/20.
				var b=TAU*(i+1)/20.
				var v=[[a,ring[0],ring[2]],[a,ring[1],ring[3]],[b,ring[1],ring[3]],[a,ring[0],ring[2]],[b,ring[1],ring[3]],[b,ring[0],ring[2]]]
				for q in v:
					st.set_color(g[2]*(g[3]*q[2]*.55))
					st.add_vertex(g[0]+Vector3(cos(q[0]),0,sin(q[0]))*q[1]*g[1]+Vector3(0,.03,0))
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	pool_mat=m
	var o=MeshInstance3D.new()
	o.mesh=st.commit()
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o

func make_train():
	var t=Kit.new()
	t.hard=false
	for i in 4:
		var x=(i-1.5)*12.4
		t.box(q3(x,.35,0),q3(12,2.9,2.9),"eef2fa",0)
		t.box(q3(x,1.1,0),q3(12.02,.35,2.94),"2fb870",0)
		for s in [-1,1]:
			for j in 5: t.box(q3(x-4.6+j*2.3,1.65,s*1.46),q3(1.6,1.05,.06),"ffe9b0",7)
		t.box(q3(x,3.25,0),q3(10,.3,1.8),"b8c0d8",0)
	t.box(q3(24.7,1.5,0),q3(.12,1.2,2.4),"2a2f52",0)
	for s in [-1,1]: t.box(q3(24.75,.7,s),q3(.12,.3,.5),"fff6d0",9)
	return t.node()
