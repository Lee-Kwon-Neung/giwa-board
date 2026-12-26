extends Node3D
# 타격의 흔적: 땅이 갈라진 자국, 휘두른 궤적, 바퀴 자국, 흔들리는 간판과 잎, 마지막 한 방에 다가가는 화면.
const Kit=preload("res://kit.gd")
var game
var holes=[]         # [그물, 나이, 크기]
var arcs=[]          # [자리, 가로, 세로, 나이, 수명, 반지름, 색, 도는 쪽]
var skids=[]         # [[점들], 나이]
var laying=false
var arc_mesh=MeshInstance3D.new()
var skid_mesh=MeshInstance3D.new()
var shake_at=Vector4.ZERO
var focus=Vector3.ZERO
var focus_t=0.       # 다가가는 화면이 남은 시간
var focus_n=.6
var focus_cool=0.
var focus_side=1.

func setup(g):
	game=g
	var mesh=crack()
	for i in 6:
		var m=MeshInstance3D.new()
		m.mesh=mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible=false
		add_child(m)
		holes.append([m,9.,1.])
	for q in [arc_mesh,skid_mesh]:
		q.mesh=ImmediateMesh.new()
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.custom_aabb=AABB(Vector3(-500,-100,-500),Vector3(1000,400,1000))
		add_child(q)
	var a=StandardMaterial3D.new()
	a.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	a.vertex_color_use_as_albedo=true
	a.cull_mode=BaseMaterial3D.CULL_DISABLED
	arc_mesh.material_override=a
	var s=a.duplicate()
	s.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	skid_mesh.material_override=s

# 땅이 갈라져 들린 조각들. 한 번만 만들어 돌려 쓴다.
func crack():
	var r=RandomNumberGenerator.new()
	r.seed=11
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri=func(a,b,c,col):
		st.set_color(col)
		for v in [a,b,c]: st.add_vertex(v)
	var n=11
	var dark=Color("1d1a2b")
	# 가운데 파인 자리와 뻗어 나간 금
	for i in n*2:
		var a0=TAU*i/(n*2.)
		var a1=TAU*(i+1)/(n*2.)
		var r0=(.62 if i%2 else .80)
		var r1=(.80 if i%2 else .62)
		tri.call(Vector3(0,.012,0),Vector3(cos(a1)*r1,.012,sin(a1)*r1),Vector3(cos(a0)*r0,.012,sin(a0)*r0),dark)
	for i in n:
		var a=TAU*i/n+r.randf_range(-.12,.12)
		var p=Vector3(cos(a),0,sin(a))
		var x=Vector3(-p.z,0,p.x)
		var q=[p*.55]
		for k in 3: q.append(q[-1]+p*r.randf_range(.22,.36)+x*r.randf_range(-.14,.14))
		for k in 3:
			var w0=.060*(1.-k/3.)
			var w1=.060*(1.-(k+1)/3.)
			var y=Vector3(0,.014,0)
			tri.call(q[k]+x*w0+y,q[k]-x*w0+y,q[k+1]+x*w1+y,dark)
			tri.call(q[k]-x*w0+y,q[k+1]-x*w1+y,q[k+1]+x*w1+y,dark)
		# 들린 조각: 바깥이 높다
		var b=a+TAU*.5/n
		var o=Vector3(cos(b),0,sin(b))
		var s=Vector3(-o.z,0,o.x)
		var lift=r.randf_range(.12,.30)
		var w=r.randf_range(.13,.20)
		var i0=o*r.randf_range(.42,.52)
		var o0=o*r.randf_range(.80,1.0)
		var A=i0-s*w*.6+Vector3(0,.02,0)
		var B=i0+s*w*.6+Vector3(0,.02,0)
		var C=o0+s*w+Vector3(0,lift,0)
		var D=o0-s*w*r.randf_range(.5,1.)+Vector3(0,lift*.8,0)
		var top=Color("8d8798").lerp(Color("b0a8b2"),r.randf())
		tri.call(A,B,C,top)
		tri.call(A,C,D,top)
		var side=Color("4a4458")
		var d=Vector3(0,-.12-lift,0)
		for e in [[C,D],[B,C],[D,A]]:
			tri.call(e[0],e[0]+d,e[1],side)
			tri.call(e[1],e[0]+d,e[1]+d,side)
	st.generate_normals()
	var out=st.commit()
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	out.surface_set_material(0,m)
	return out

func crater(o,size,n=Vector3.UP):
	var q=holes.pop_front()
	holes.append(q)
	q[1]=0.
	q[2]=size
	var x=n.cross(Vector3.FORWARD if absf(n.z)<.8 else Vector3.RIGHT).normalized()
	q[0].transform=Transform3D(Basis(x,n,x.cross(n)).rotated(n,randf()*TAU),o+n*.02)
	q[0].visible=true
	quake(o,.6+size*.3)
	for i in 5+int(size*3.):
		var a=randf()*TAU
		game.fling(o+Vector3(cos(a),.1,sin(a))*size*.4,Vector3(cos(a)*randf_range(1.5,4.),randf_range(4.,8.),sin(a)*randf_range(1.5,4.))*sqrt(size),randf_range(.5,.8),randf_range(.10,.22),Color("8d8798"),2,2)
	game.puff(o+n*.2,8+int(size*3.),Color("d8d0c8"),3.+size*1.6,.35+.1*size)

func quake(o,s):
	if s>shake_at.w: shake_at=Vector4(o.x,o.y,o.z,minf(s,2.))

func slash(o,right,up,r_,col,turn=1.,life=.20):
	arcs.append([o,right,up,0.,life,r_,Color(col),turn])

# 마지막 한 방에 훅 다가간다. 자주 나오면 답답하므로 쉬는 시간이 있다.
func close(o,big=false):
	if focus_cool>0. and not big: return false
	focus=o
	focus_n=.72 if big else .52
	focus_t=focus_n
	focus_cool=9.
	focus_side=1. if randf()<.5 else -1.
	game.slowmo=maxf(game.slowmo,focus_n*.8)
	return true

func view(from,look_):
	# 원래 카메라 자리에서 맞는 자리로 당겨 갔다가 돌아온다.
	if focus_t<=0.: return [from,look_]
	var k=1.-focus_t/focus_n
	var w=smoothstep(0.,.14,k)*(1.-smoothstep(.62,1.,k))
	var d=from-focus
	d.y*=.35
	d=d.normalized().rotated(Vector3.UP,.5*focus_side*(.4+k))
	var to=focus+d*3.1+Vector3(0,.25,0)
	var h=game.rider.ray(focus+Vector3(0,.3,0),to)
	if h!=null: to=h.position-d*.35
	return [from.lerp(to,w*.82),look_.lerp(focus,w*.88)]

func run(dt,real):
	focus_t=maxf(0.,focus_t-real)
	focus_cool-=real
	shake_at.w=move_toward(shake_at.w,0.,real*(1.2+shake_at.w*1.6))
	Kit.CEL.set_shader_parameter("quake",shake_at)
	for q in holes:
		if not q[0].visible: continue
		q[1]+=dt
		var k=q[1]
		var s=q[2]*(minf(1.,k*14.)+.12*exp(-k*9.)*sin(k*40.))
		var sink=smoothstep(2.6,3.6,k)
		q[0].scale=Vector3(s*(1.-.3*sink),maxf(.01,s*(1.-sink)),s*(1.-.3*sink))
		if k>3.6: q[0].visible=false
	skid(dt)
	var im=arc_mesh.mesh
	im.clear_surfaces()
	for a in arcs: a[3]+=dt
	arcs=arcs.filter(func(a): return a[3]<a[4])
	if arcs.is_empty(): return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in arcs:
		var k=a[3]/a[4]
		var head=smoothstep(0.,.45,k)
		var tail=smoothstep(.25,1.,k)
		var toward=(game.cam_at-a[0]).normalized()
		for layer in 3:
			im.surface_set_color([Color("140c22"),a[6],Color.WHITE][layer])
			var push=toward*(.02*layer)
			var n=14
			for i in n:
				var u0=lerpf(tail,head,float(i)/n)
				var u1=lerpf(tail,head,float(i+1)/n)
				var v=[]
				for u in [u0,u1]:
					var t_=(u-.5)*3.7*a[7]
					var dir=a[1]*cos(t_)+a[2]*sin(t_)
					var fat=sin(PI*clampf((u-tail)/maxf(.01,head-tail),0.,1.))*a[5]*[.36,.29,.13][layer]
					v.append(a[0]+dir*(a[5]+[.05,.02,-.02][layer]*fat*3.)+push)
					v.append(a[0]+dir*(a[5]-fat)+push)
				for m in [0,1,2,1,3,2]: im.surface_add_vertex(v[m])
	im.surface_end()

# 미끄러지거나 세게 내려앉으면 바퀴 자국이 남는다.
func skid(dt):
	var r=game.rider
	var on=game.mode=="play" and r.state=="ground" and (r.slide>.3 or game.hero.thump>.55) and r.v.length()>3.
	if on:
		if not laying: skids.append([[],0.])
		var P=skids[-1][0]
		var o=r.pos+r.n*.025
		if P.is_empty() or P[-1][0].distance_to(o)>.22: P.append([o,r.v.cross(r.n).normalized()])
		skids[-1][1]=0.
	laying=on
	var im=skid_mesh.mesh
	im.clear_surfaces()
	var open=false
	for s in skids:
		s[1]+=dt
		var P=s[0]
		if P.size()<2: continue
		var c=Color(.10,.08,.16,.42*(1.-smoothstep(1.6,3.,s[1])))
		for i in P.size()-1:
			for z in [-.16,.16]:
				if not open:
					im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					open=true
				im.surface_set_color(c)
				var a=P[i][0]+P[i][1]*z
				var b=P[i+1][0]+P[i+1][1]*z
				var wa=P[i][1]*.035
				var wb=P[i+1][1]*.035
				for v in [a+wa,a-wa,b+wb,a-wa,b-wb,b+wb]: im.surface_add_vertex(v)
	if open: im.surface_end()
	skids=skids.filter(func(s): return s[1]<3.).slice(-5)
