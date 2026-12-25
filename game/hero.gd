extends Node3D
# 주인공 솔이. 뼈대 없이 토막을 이어 만들고, 발은 늘 보드에 붙어 있게 다리를 굽힌다.
const Kit=preload("res://kit.gd")
const SKIN="f3c79c"
const HAIR="2f3f63"
const VEST="3f9a7a"
const SHIRT="f6efe0"
const PANTS="3b4a86"
const RED="d8433a"
var board=Node3D.new()
var hips=Node3D.new()
var chest=Node3D.new()
var head=Node3D.new()
var face
var limb={}
var ribbons=[]
var flame
var t=0.
var low=.35
var wind=Vector3.ZERO
var blink=0.
var shout=0.
var arms=[Vector3.ZERO,Vector3.ZERO]
var turn=0.
var tip=0.

func part(f,parent):
	var k=Kit.new()
	k.hard=false
	k.ink=1.35
	f.call(k)
	var m=k.node()
	parent.add_child(m)
	return m

func seg(name_,l,r1,r2,s,cuff=null):
	limb[name_]=[part(func(k):
		k.tube(Vector3.ZERO,Vector3(0,l,0),r1,r2,s,0,8)
		k.ball(Vector3.ZERO,r1*1.02,s,0,8,6)
		if cuff!=null: k.tube(Vector3(0,l-.07,0),Vector3(0,l-.01,0),r2*1.16,r2*1.16,cuff,0,8),self),l]

func _ready():
	add_child(board)
	part(func(k):
		k.begin()
		var pt=func(u,w,y):
			var z=(u-.5)*1.12
			var e=clampf((absf(z)-.36)/.2,0.,1.)
			return Vector3((w-.5)*.29*sqrt(1.-pow(clampf((absf(z)-.4)/.17,0.,1.),2.)*.75),.12+.09*e*e+y,z)
		k.grid(func(u,w): return pt.call(u,w,.028),16,3,"4a3a4a",0)
		k.grid(func(u,w): return pt.call(1.-u,w,0.),16,3,RED,0)
		for s in [0.,1.]: k.grid(func(u,w): return pt.call(u if s==0. else 1.-u,s,.028*(1.-w)),16,1,"e8b46a",5)
		k.done()
		for z in [-.32,.32]:
			k.box(Vector3(0,.06,z),Vector3(.2,.05,.06),"b9c0c8",0)
			for x in [-.11,.11]: k.tube(Vector3(x-.03,.05,z),Vector3(x+.03,.05,z),.05,.05,"f3e6c8",0,9)
		k.ink=0.
		for i in 3: k.tube(Vector3(0,.119-.002*i,0),Vector3(0,.114-.002*i,0),.11-.035*i,.11-.035*i,["f3e6c8","4a78b8","f3e6c8"][i],0,12)
		,board)
	flame=part(func(k):
		k.ink=0.
		for i in 7: k.ball(Vector3(sin(i*2.)*.08,.02,.1+i*.17),.15-.015*i,"7fe8ff" if i%2 else "d8fbff",9,7,5),board)
	flame.visible=false
	add_child(hips)
	part(func(k):
		k.ball(Vector3(0,0,0),Vector3(.17,.15,.16),PANTS,0,9,6)
		k.tube(Vector3(0,.06,0),Vector3(0,.13,0),.165,.165,RED,0,10),hips)
	hips.add_child(chest)
	part(func(k):
		k.tube(Vector3(0,.08,0),Vector3(0,.4,0),.165,.2,VEST,0,10)
		k.tube(Vector3(0,.39,0),Vector3(0,.47,0),.19,.1,SHIRT,0,10)
		for s in [-1,1]:
			k.ball(Vector3(0,.37,s*.19),.09,SHIRT,0,8,6)
			# 동정과 앞섶
			k.hexa([Vector3(.17,.14,s*.035+.03),Vector3(.17,.14,s*.035-.03),Vector3(.1,.14,s*.035-.03),Vector3(.1,.14,s*.035+.03),Vector3(.196,.41,s*.1+.028),Vector3(.196,.41,s*.1-.028),Vector3(.1,.41,s*.1-.028),Vector3(.1,.41,s*.1+.028)],"fffaf0",0)
		k.ball(Vector3(.2,.16,0),.035,"ffd257",0,7,5)
		k.tube(Vector3(0,.42,0),Vector3(0,.54,0),.06,.06,SKIN,0,8),chest)
	chest.add_child(head)
	head.position=Vector3(0,.54,0)
	part(func(k):
		k.ball(Vector3(0,.19,0),Vector3(.2,.215,.205),SKIN,0,14,10)
		for s in [-1,1]: k.ball(Vector3(-.01,.17,s*.2),Vector3(.035,.055,.025),SKIN,0,7,5),head)
	# 뾰족뾰족한 머리. 뒤로 묶어 댕기를 드렸다.
	part(func(k):
		k.ball(Vector3(-.035,.235,0),Vector3(.205,.205,.222),HAIR,0,12,8)
		var sp=[[.12,.36,.0,.2,.46,.03],[.13,.33,.1,.24,.36,.17],[.13,.33,-.1,.25,.37,-.15],[.05,.4,.07,.08,.58,.13],[.03,.41,-.06,.04,.6,-.12],[-.08,.4,.02,-.14,.6,.02],[-.1,.36,.13,-.2,.5,.24],[-.1,.36,-.13,-.2,.5,-.24],[-.17,.28,.08,-.36,.36,.16],[-.17,.28,-.08,-.36,.36,-.16],[-.05,.3,.19,-.08,.36,.36],[-.05,.3,-.19,-.08,.36,-.36],[-.16,.15,.12,-.29,.08,.2],[-.16,.15,-.12,-.29,.08,-.2],[.15,.31,.04,.235,.2,.055],[.14,.3,-.05,.23,.21,-.07],[.09,.28,.16,.13,.1,.215],[.09,.28,-.16,.13,.1,-.215]]
		for q in sp: k.tube(Vector3(q[0],q[1],q[2]),Vector3(q[3],q[4],q[5]),.082 if q[4]>.25 else .05,.004,HAIR,0,6)
		k.ball(Vector3(-.22,.2,0),.055,RED,0,7,5)
		k.tube(Vector3(-.23,.2,0),Vector3(-.4,.02,0),.055,.02,HAIR,0,7),head)
	face=MeshInstance3D.new()
	face.mesh=mask()
	head.add_child(face)
	seg("thigh0",.34,.1,.082,PANTS)
	seg("shin0",.32,.088,.075,PANTS,"f3e6c8")
	seg("thigh1",.34,.1,.082,PANTS)
	seg("shin1",.32,.088,.075,PANTS,"f3e6c8")
	seg("arm0",.23,.066,.058,SHIRT)
	seg("fore0",.22,.062,.066,SHIRT,VEST)
	seg("arm1",.23,.066,.058,SHIRT)
	seg("fore1",.22,.062,.066,SHIRT,VEST)
	for i in 2:
		limb["foot%d"%i]=[part(func(k):
			k.ball(Vector3(.045,.045,0),Vector3(.13,.06,.062),"f6efe0",0,9,6)
			k.box(Vector3(.045,0,0),Vector3(.24,.03,.115),RED,0),self),0.]
		limb["hand%d"%i]=[part(func(k): k.ball(Vector3.ZERO,Vector3(.055,.06,.05),SKIN,0,8,6),self),0.]
	# 댕기와 허리끈: 바람에 흩날리는 띠
	for q in [[head,Vector3(-.38,.03,0),.055,8,RED,.085],[hips,Vector3(-.12,.08,.1),.045,6,RED,.08],[hips,Vector3(-.12,.08,-.1),.045,5,"fffaf0",.08]]:
		var m=MeshInstance3D.new()
		m.mesh=ImmediateMesh.new()
		m.top_level=true
		add_child(m)
		var a=[]
		for i in q[3]: a.append(Vector3.ZERO)
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=Color(q[4])
		var edge=mat.duplicate()
		edge.albedo_color=Color("160d1a")
		ribbons.append({"m":m,"from":q[0],"at":q[1],"w":q[2],"pts":a,"old":a.duplicate(),"mat":mat,"edge":edge,"l":q[5],"fresh":true})

func mask():
	# 얼굴 그림을 머리 앞쪽에 살짝 띄워 씌운다. 앞은 +x.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g=func(i,j):
		var y=(j/10.-.5)*2.
		var z=(i/10.-.5)*2.
		var a=z*1.12
		var b=y*.98
		return Vector3(cos(a)*cos(b)*.2045,.19+sin(b)*.219,sin(a)*cos(b)*.2095)
	for i in 10:
		for j in 10:
			for q in [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]:
				var a=g.call(i+q[0],j+q[1])
				st.set_uv(Vector2((i+q[0])/10.,1.-(j+q[1])/10.))
				st.set_normal((a-Vector3(0,.19,0)).normalized())
				st.add_vertex(a)
	var m=ShaderMaterial.new()
	var s=Shader.new()
	s.code="""shader_type spatial; render_mode cull_disabled, specular_disabled;
	uniform sampler2D tex : source_color, filter_linear_mipmap; uniform float cel=0.;
	void fragment(){ vec4 c=texture(tex,vec2((UV.x+cel)/4.,UV.y)); if(c.a<.5) discard; ALBEDO=c.rgb; EMISSION=c.rgb*.12; ROUGHNESS=1.; }
	void light(){ DIFFUSE_LIGHT+=LIGHT_COLOR*smoothstep(.02,.07,dot(NORMAL,LIGHT))*smoothstep(.35,.55,ATTENUATION)*.318; }"""
	m.shader=s
	m.set_shader_parameter("tex",load("res://art/face.png"))
	st.set_material(m)
	return st.commit()

func stretch(name_,a,b,pole):
	# a에서 b를 보게 놓는다. 길이는 그대로.
	var y=(b-a).normalized()
	var x=y.cross(pole).normalized()
	if x.length()<.1: x=Vector3.RIGHT
	limb[name_][0].transform=Transform3D(Basis(x,y,x.cross(y)),a)

func bend(up_,low_,a,b,pole):
	var l1=limb[up_][1]
	var l2=limb[low_][1]
	var d=b-a
	var l=clampf(d.length(),.05,l1+l2-.005)
	d=d.normalized()
	b=a+d*l
	var m=(l1*l1-l2*l2+l*l)/(2.*l)
	var h=sqrt(maxf(0.,l1*l1-m*m))
	var side=(pole-d*pole.dot(d)).normalized()
	var knee=a+d*m+side*h
	stretch(up_,a,knee,side)
	stretch(low_,knee,b,side)
	return b

# r은 rider.gd. 이 노드의 -z가 앞, 몸은 +x를 본다.
func pose(dt,r):
	t+=dt
	var sp=r.v.length()
	var wall=r.on_wall()
	var air=r.state=="air"
	var rail=r.state=="rail"
	var goal=.2+.12*clampf(sp/14.,0.,1.)+maxf(0.,r.squash)*.24
	if air: goal=.02 if r.v.y>2. else .18
	if r.squash<0.: goal=.0
	if rail: goal=.26+sin(t*9.)*.02
	if r.boost>0.: goal=.36
	low=lerpf(low,goal,1.-exp(-dt*13.))
	var bob=sin(t*2.4)*.008*(1.-clampf(sp/6.,0.,1.))+sin(t*21.)*.004*clampf(sp/14.,0.,1.)*float(not air)
	# 보드 돌리기
	var s=1.-r.spin
	var roll=0.
	var yaw=0.
	var lift=0.
	if r.spin>0.:
		var e=smoothstep(0.,1.,s)
		match r.spins%4:
			0: roll=TAU*e
			1: yaw=TAU*e
			2:
				roll=-TAU*e
				yaw=PI*2.*e
			3: yaw=-TAU*e
		lift=sin(s*PI)*.2
	turn=lerpf(turn,r.slide*1.1+(PI*.5 if rail and r.line.kind!="전깃줄" else 0.),1.-exp(-dt*12.))
	board.rotation=Vector3(clampf(r.v.y*.03,-.35,.45)*float(air),yaw+turn,roll)
	board.position=Vector3(0,lift*.35,0)
	tip=lerpf(tip,-r.lean*.42,1.-exp(-dt*9.))
	rotation_body(r,air)
	var tuck=lift*1.1
	var hp=Vector3(-.03+tip*.0,.74-low+bob+tuck*.4,0)
	hips.position=hp
	hips.rotation=Vector3(tip,turn*.55+(TAU*smoothstep(0.,1.,s) if r.spin>0. and r.spins%4==3 else 0.),-.1-low*.7)
	chest.rotation=Vector3(tip*.4,.25,-.12-low*.55)
	var look=1.25-float(r.spin>0.)*.5
	head.rotation=Vector3(-tip*.5,look+sin(t*.7)*.06-turn*.35,.08+low*.75-clampf(r.v.y*.02,-.2,.3)*float(air))
	# 다리
	var bb=Transform3D(Basis.from_euler(Vector3(0,turn,0)),Vector3(0,.155,0))
	for i in 2:
		var z=(-.27 if i==0 else .27)
		var foot=bb*Vector3(-.02,0,z)+Vector3(0,tuck*(1. if r.spin>0. else .0)+(.02 if air else 0.),0)
		var hip=hips.transform*Vector3(0,-.02,z*.34)
		var e=bend("thigh%d"%i,"shin%d"%i,hip,foot+Vector3(-.02,.06,0),Vector3(1,.1,z*1.1))
		limb["foot%d"%i][0].transform=Transform3D(Basis.from_euler(Vector3(0,turn+(.35 if i==0 else -.1),0)),e-Vector3(-.02,.06,0))
	# 팔: 닌자처럼 뒤로 젖히고 달린다
	for i in 2:
		var z=-1. if i==0 else 1.
		var sh=(hips.transform*chest.transform)*Vector3(0,.37,z*.2)
		var hand_=Vector3(.12,-.26-low*.1,z*.3)
		if rail: hand_=Vector3(-.05,.06+sin(t*8.+i*2.)*.05,z*.42)
		elif r.boost>0.: hand_=Vector3(-.1+i*.05,-.06,.42)
		elif wall: hand_=Vector3(-.14 if i else .1,-.3 if i else .1,z*.34)
		elif air:
			hand_=Vector3(.05,.26,z*.36) if r.v.y>0. else Vector3(.02,.12+sin(t*14.+i)*.04,z*.42)
			if r.spin>0.: hand_=Vector3(.14,-.24,z*.12) if i else Vector3(0,.36,-.2)
		elif sp>10.: hand_=Vector3(-.12,-.12+sin(t*10.+i)*.02,z*.16+.26)
		arms[i]=arms[i].lerp(hand_,1.-exp(-dt*11.))
		var e=bend("arm%d"%i,"fore%d"%i,sh,sh+arms[i],Vector3(-.6,-.5,z*.4))
		limb["hand%d"%i][0].transform=Transform3D(Basis.IDENTITY,e)
	blink-=dt
	if blink<-.12: blink=randf_range(1.6,4.)
	shout-=dt
	face.mesh.surface_get_material(0).set_shader_parameter("cel",2. if shout>0. else (1. if blink<0. else (3. if air or r.boost>0. else 0.)))
	flame.visible=r.boost>0. or (air and not r.twice)
	flame.scale=Vector3.ONE*(1.+sin(t*40.)*.18)

func rotation_body(_r,_air): pass

func flutter(dt,cam,vel):
	# 띠는 화면에 그대로 놓고 줄처럼 끌고 다닌다.
	for r in ribbons:
		var a=r.from.global_transform*r.at
		var pts=r.pts
		if r.fresh or pts[0].distance_to(a)>4.:
			for i in pts.size():
				pts[i]=a-Vector3(0,i*r.l,0)
				r.old[i]=pts[i]
			r.fresh=false
		pts[0]=a
		var blow=-vel*.35+Vector3(sin(t*7.),.6+sin(t*5.3)*1.2,cos(t*6.1))*(1.+vel.length()*.12)
		for i in range(1,pts.size()):
			var q=pts[i]
			pts[i]=q+(q-r.old[i])*.86+(blow+Vector3(0,-5.,0))*dt*dt*7.
			r.old[i]=q
		for k in 3:
			for i in range(1,pts.size()):
				var d=pts[i]-pts[i-1]
				pts[i]=pts[i-1]+d.normalized()*r.l if d.length()>.0001 else pts[i-1]-Vector3(0,r.l,0)
		var im=r.m.mesh
		im.clear_surfaces()
		for pass_ in 2:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,r.edge if pass_==0 else r.mat)
			for i in pts.size():
				var d=(pts[mini(i+1,pts.size()-1)]-pts[maxi(i-1,0)]).normalized()
				var side=d.cross((cam-pts[i]).normalized()).normalized()
				var w=r.w*(1.-.35*i/pts.size())+(.013 if pass_==0 else 0.)
				var back=(pts[i]-cam).normalized()*(.012 if pass_==0 else 0.)
				var e=d*(.013 if pass_==0 and i==pts.size()-1 else 0.)
				im.surface_add_vertex(pts[i]+side*w+back+e)
				im.surface_add_vertex(pts[i]-side*w+back+e)
			im.surface_end()
