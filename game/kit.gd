extends RefCounted
# 도형을 모아 한 덩어리 그림(면), 먹선 껍데기, 부딪히는 면으로 만든다.
# 무늬 번호는 cel.gdshader와 같다: 0 민무늬 1 골판 2 벽돌 3 축대 4 아스팔트 5 나무 7 창 8 잎 9 빛 12 시멘트 13 보도블록
# 15 간판(atlas) 16 창 달린 벽 17 얼굴 19 가게 안 20 옥상 바닥 21 셔터 22 먼 건물 23 벽돌에 창
const Signs=preload("res://signs.gd")
static var CEL
static var INK
var p=PackedVector3Array()
var n=PackedVector3Array()
var col=PackedColorArray()
var uv=PackedVector2Array()
var uv2=PackedVector2Array()
var hp=PackedVector3Array()
var hn=PackedVector3Array()
var hc=PackedColorArray()
var solid=PackedVector3Array()
var tiles=PackedVector3Array()   # 지붕: 부딪히는 면이지만 따로 모아 지붕인지 알 수 있게 한다
var roofing=false
var at=Transform3D.IDENTITY
# 다음 도형이 부딪히는지, 먹선 굵기(0이면 없음)
var hard=true
var ink=1.0
var mark=0
# 뼈대: 0 이상이면 다음 도형이 그 뼈를 따라 움직인다.
var bone=-1
var bn=PackedInt32Array()
var hb=PackedInt32Array()

static func mats():
	if CEL==null:
		CEL=ShaderMaterial.new()
		CEL.shader=load("res://cel.gdshader")
		CEL.set_shader_parameter("atlas",load("res://art/atlas.png"))
		INK=ShaderMaterial.new()
		INK.shader=load("res://ink.gdshader")
		INK.set_shader_parameter("tone",Color(.27,.21,.30))
		INK.set_shader_parameter("bold",.85)

func c(s,kind):
	var q=Color.from_string(s,Color.WHITE) if s is String else s
	q.a=kind/32.
	return q

func begin(): mark=p.size()

# begin 뒤에 쌓인 면으로 먹선 껍데기를 만든다. 같은 자리의 면 방향을 더해 모서리가 갈라지지 않는다.
func done(only=null):
	if ink<=0.: return
	var sum={}
	for i in range(mark,p.size()):
		var k=(p[i]*200.).round()
		if not sum.has(k): sum[k]=[]
		var ok=true
		for m in sum[k]:
			if m.dot(n[i])>.98: ok=false
		if ok: sum[k].append(n[i])
	var dir={}
	for k in sum:
		var a=Vector3.ZERO
		for m in sum[k]: a+=m
		dir[k]=a.normalized() if a.length()>.01 else sum[k][0]
	for i in range(mark,p.size()):
		hp.append(p[i])
		hn.append(dir[(p[i]*200.).round()])
		hc.append(Color(ink,0,0))
		if bone>=0: hb.append_array([bone,0,0,0])

func tri(a,b,d,co,ua=Vector2.ZERO,ub=Vector2.ZERO,ud=Vector2.ZERO,na=null,nb=null,nd=null,ea=Vector2(.5,.5),eb=Vector2(.5,.5),ed=Vector2(.5,.5)):
	# a,b,d는 앞에서 볼 때 시계 반대 방향
	a=at*a
	b=at*b
	d=at*d
	var m=(b-a).cross(d-a)
	if m.length_squared()<1e-12: return
	m=m.normalized()
	for q in [[a,ua,na,ea],[d,ud,nd,ed],[b,ub,nb,eb]]:
		p.append(q[0])
		uv.append(q[1])
		n.append(m if q[2]==null else (at.basis*q[2]).normalized())
		col.append(co)
		uv2.append(q[3])
		if bone>=0: bn.append_array([bone,0,0,0])
	if hard:
		if roofing: tiles.append_array([a,d,b])
		else: solid.append_array([a,d,b])

func quad(a,b,d,e,co,w=-1.,h=-1.):
	if w<0: w=a.distance_to(b)
	if h<0: h=b.distance_to(d)
	var u=[Vector2(0,0),Vector2(w,0),Vector2(w,h),Vector2(0,h)]
	tri(a,b,d,co,u[0],u[1],u[2],null,null,null,Vector2(0,0),Vector2(1,0),Vector2(1,1))
	tri(a,d,e,co,u[0],u[2],u[3],null,null,null,Vector2(0,0),Vector2(1,1),Vector2(0,1))

# 상자. pos는 바닥 가운데. top은 윗면 무늬를 따로 줄 때.
func box(pos,size,s,kind=0,top=null):
	begin()
	var x=size.x*.5
	var z=size.z*.5
	var h=size.y
	var v=[]
	for y in [0,h]:
		for q in [Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)]: v.append(pos+Vector3(q.x,y,q.y))
	var co=c(s,kind)
	var ct=c(top[0],top[1]) if top!=null else co
	quad(v[3],v[2],v[6],v[7],co)
	quad(v[1],v[0],v[4],v[5],co)
	quad(v[2],v[1],v[5],v[6],co)
	quad(v[0],v[3],v[7],v[4],co)
	quad(v[7],v[6],v[5],v[4],ct)
	quad(v[0],v[1],v[2],v[3],co)
	done()

# 모서리가 둥근 상자. pos는 바닥 가운데. 모서리 면의 방향을 양쪽 면에서 이어받아 둥글게 보인다.
func rbox(pos,size,s,kind=0,r=.05):
	begin()
	var co=c(s,kind)
	var H=size*.5
	r=minf(r,minf(H.x,minf(H.y,H.z))*.95)
	var o=pos+Vector3(0,H.y,0)
	var ax=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	var put=func(sx,sy,sz,k): # k번째 축의 면 위에 있는 귀퉁이 점
		var v=Vector3(sx*(H.x-(0. if k==0 else r)),sy*(H.y-(0. if k==1 else r)),sz*(H.z-(0. if k==2 else r)))
		return o+v
	for k in 3:
		var a=(k+1)%3
		var b=(k+2)%3
		for s_ in [1.,-1.]:
			var q=[]
			for e in [[-1.,-1.],[1.,-1.],[1.,1.],[-1.,1.]]:
				var g=Vector3.ZERO
				g[k]=s_
				g[a]=e[0]*s_
				g[b]=e[1]
				q.append(put.call(g.x,g.y,g.z,k))
			quad(q[0],q[1],q[2],q[3],co)
		# k축을 따라가는 모서리 넷
		for e in [[1.,1.],[1.,-1.],[-1.,1.],[-1.,-1.]]:
			var g=Vector3.ZERO
			g[a]=e[0]
			g[b]=e[1]
			var g0=g
			var g1=g
			g0[k]=-1.
			g1[k]=1.
			var v=[put.call(g0.x,g0.y,g0.z,a),put.call(g1.x,g1.y,g1.z,a),put.call(g1.x,g1.y,g1.z,b),put.call(g0.x,g0.y,g0.z,b)]
			var na=ax[a]*e[0]
			var nb=ax[b]*e[1]
			var m=[na,na,nb,nb]
			if (v[1]-v[0]).cross(v[2]-v[0]).dot(g)<0.:
				v=[v[1],v[0],v[3],v[2]]
			tri(v[0],v[1],v[2],co,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,m[0],m[1],m[2])
			tri(v[0],v[2],v[3],co,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,m[0],m[2],m[3])
	for x in [1.,-1.]:
		for y in [1.,-1.]:
			for z in [1.,-1.]:
				var v=[put.call(x,y,z,0),put.call(x,y,z,1),put.call(x,y,z,2)]
				var m=[ax[0]*x,ax[1]*y,ax[2]*z]
				if (v[1]-v[0]).cross(v[2]-v[0]).dot(Vector3(x,y,z))<0.:
					v=[v[0],v[2],v[1]]
					m=[m[0],m[2],m[1]]
				tri(v[0],v[1],v[2],co,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,m[0],m[1],m[2])
	done()

# 줄줄이 늘어선 단면을 잇는 매끈한 껍질. rows[i][j]: i는 길이 방향, j는 단면을 따라.
func skin(rows,s,kind=0):
	begin()
	var nu=rows.size()-1
	var nw=rows[0].size()-1
	grid(func(u,w): return rows[int(round(u*nu))][int(round(w*nw))],nu,nw,s,kind)
	done()

# 여섯 면을 자유롭게: 아래 네 점과 위 네 점(시계 반대 방향으로 위에서 볼 때 앞왼·앞오·뒤오·뒤왼)
func hexa(v,s,kind=0,top=null):
	begin()
	var co=c(s,kind)
	var ct=c(top[0],top[1]) if top!=null else co
	quad(v[0],v[1],v[5],v[4],co)
	quad(v[2],v[3],v[7],v[6],co)
	quad(v[1],v[2],v[6],v[5],co)
	quad(v[3],v[0],v[4],v[7],co)
	quad(v[4],v[5],v[6],v[7],ct)
	quad(v[3],v[2],v[1],v[0],co)
	done()

# 휘어진 면. f(u,w)가 자리를 준다. 앞면은 (u방향)×(w방향).
func grid(f,nu,nw,s,kind,uvs=null,smooth=true):
	var co=c(s,kind)
	var g=[]
	for i in nu+1:
		var row=[]
		for j in nw+1: row.append(f.call(float(i)/nu,float(j)/nw))
		g.append(row)
	var nor=func(i,j):
		var a=g[mini(i+1,nu)][j]-g[maxi(i-1,0)][j]
		var b=g[i][mini(j+1,nw)]-g[i][maxi(j-1,0)]
		return a.cross(b).normalized()
	for i in nu:
		for j in nw:
			var a=g[i][j]
			var b=g[i+1][j]
			var d=g[i+1][j+1]
			var e=g[i][j+1]
			var u=[]
			for q in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]: u.append(uvs.call(float(q[0])/nu,float(q[1])/nw) if uvs!=null else Vector2(q[0],q[1])*.5)
			var m=[null,null,null,null]
			if smooth: m=[nor.call(i,j),nor.call(i+1,j),nor.call(i+1,j+1),nor.call(i,j+1)]
			tri(a,b,d,co,u[0],u[1],u[2],m[0],m[1],m[2])
			tri(a,d,e,co,u[0],u[2],u[3],m[0],m[2],m[3])

# 원기둥과 원뿔. a에서 b까지.
func tube(a,b,r1,r2,s,kind=0,sides=8,caps=true):
	begin()
	var co=c(s,kind)
	var d=(b-a).normalized()
	var x=d.cross(Vector3.RIGHT if absf(d.x)<.8 else Vector3.UP).normalized()
	var z=d.cross(x)
	var h=a.distance_to(b)
	for i in sides:
		var t0=TAU*i/sides
		var t1=TAU*(i+1)/sides
		var o0=x*cos(t0)+z*sin(t0)
		var o1=x*cos(t1)+z*sin(t1)
		var u0=t0*r1
		var u1=t1*r1
		tri(a+o0*r1,a+o1*r1,b+o1*r2,co,Vector2(u0,0),Vector2(u1,0),Vector2(u1,h),o0,o1,o1)
		tri(a+o0*r1,b+o1*r2,b+o0*r2,co,Vector2(u0,0),Vector2(u1,h),Vector2(u0,h),o0,o1,o0)
		if caps:
			if r2>.001: tri(b,b+o0*r2,b+o1*r2,co)
			if r1>.001: tri(a,a+o1*r1,a+o0*r1,co)
	done()

# 울퉁불퉁한 공
func ball(o,r,s,kind=0,nu=10,nv=7,bump=0.,seed_=0):
	begin()
	var f=func(i,j):
		var a=TAU*(i%nu)/nu
		var b=PI*j/nv
		var k=1.+bump*sin(a*3.+seed_+b*2.)*sin(b)+bump*.6*cos(a*5.+seed_*2.)*sin(b*2.)
		return Vector3(cos(a)*sin(b),cos(b),sin(a)*sin(b))*k
	var co=c(s,kind)
	var rr=r if r is Vector3 else Vector3.ONE*r
	for i in nu:
		for j in nv:
			var q=[f.call(i,j),f.call(i+1,j),f.call(i+1,j+1),f.call(i,j+1)]
			var v=[]
			var m=[]
			var u=[]
			for k in 4:
				v.append(o+q[k]*rr)
				m.append((q[k]/rr).normalized())
				u.append(Vector2((i+(1 if k in [1,2] else 0))*2.*rr.x*3.14/nu,(j+(1 if k>1 else 0))*rr.y*3.14/nv))
			if j>0: tri(v[0],v[1],v[2],co,u[0],u[1],u[2],m[0],m[1],m[2])
			if j<nv-1: tri(v[0],v[2],v[3],co,u[0],u[2],u[3],m[0],m[2],m[3])
	done()

# 간판. o는 가운데, 앞은 +z. w만 주면 비율대로.
func sign_(name_,o,w,h=0.,deep=.14,back="2a2438"):
	var r=Signs.AT[name_]
	if h<=0.: h=w*r[3]/float(r[2])
	if deep>0.: box(o-Vector3(0,h*.5,deep*.5),Vector3(w,h,deep),back,0)
	var z=.012
	var a=Vector2(r[0]+1,r[1]+r[3]-1)/Vector2(2048,1536)
	var b=Vector2(r[0]+r[2]-1,r[1]+1)/Vector2(2048,1536)
	var co=c("ffffff",15)
	var v=[o+Vector3(-w*.5,-h*.5,z),o+Vector3(w*.5,-h*.5,z),o+Vector3(w*.5,h*.5,z),o+Vector3(-w*.5,h*.5,z)]
	var was=hard
	hard=false
	tri(v[0],v[1],v[2],co,a,Vector2(b.x,a.y),b)
	tri(v[0],v[2],v[3],co,a,b,Vector2(a.x,b.y))
	hard=was

func weights(n_):
	var w=PackedFloat32Array()
	w.resize(n_*4)
	for i in n_: w[i*4]=1.
	return w

func mesh():
	mats()
	var out=ArrayMesh.new()
	if p.size():
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=p
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=col
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TEX_UV2]=uv2
		if bn.size():
			a[Mesh.ARRAY_BONES]=bn
			a[Mesh.ARRAY_WEIGHTS]=weights(p.size())
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		out.surface_set_material(0,CEL)
	if hp.size():
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=hp
		a[Mesh.ARRAY_NORMAL]=hn
		a[Mesh.ARRAY_COLOR]=hc
		if hb.size():
			a[Mesh.ARRAY_BONES]=hb
			a[Mesh.ARRAY_WEIGHTS]=weights(hp.size())
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		out.surface_set_material(out.get_surface_count()-1,INK)
	return out

func node():
	var m=MeshInstance3D.new()
	m.mesh=mesh()
	return m

# 뼈대를 따르는 몸. 뼈는 서로 이어지지 않고 자리마다 따로 놓는다. 재질을 따로 가져서 번쩍임과 표정을 바꿀 수 있다.
func puppet(bones,own=true):
	var sk=Skeleton3D.new()
	for i in bones: sk.add_bone("b%d"%i)
	var m=MeshInstance3D.new()
	m.mesh=mesh()
	m.custom_aabb=AABB(Vector3(-2.5,-1,-2.5),Vector3(5,5,5))
	if own:
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i,(CEL if i==0 else INK).duplicate())
	sk.add_child(m)
	m.skeleton=NodePath("..")
	sk.set_meta("body",m)
	return sk
