extends Node3D
# 주인공 솔이와 보드. 두 다리는 늘 보드를 딛고, 밀기·점프·착지·미끄러짐·지시 동작은 사람 동작 자료를 상체에 섞는다.
const Kit=preload("res://kit.gd")
const Doll=preload("res://doll.gd")
const J=Doll.J
var doll=Doll.new()
var board=Node3D.new()
var wheels
var ribbons=[]
var flame
var t=0.
var low=.35
var turn=0.
var tip=0.
var pitch=0.
var blink=1.
var shout=0.
var act=""        # 상체에 섞는 동작
var act_t=0.
var act_w=0.
var facing=0.     # 0이면 옆, 1이면 앞을 본다
var hands=[Vector3.ZERO,Vector3.ZERO]
var roll_w=0.
const LOOK={"skin":"ffc9a0","hair":"5b3d78","streak":"ff8a78","style":"hero","lively":true,"wear":"jacket","top":"e9e3d6","hood":"ff7a4a","hem":"ff7a4a","tee":"3fb8a8","bottom":"8a8a5c","legs":"cargo","pocket":"7a7a50","ankle":"6a6a46","shoe":"3fb8a8","shoe2":"ffffff","sole":"f4f0e4","mp3":"ff5fa0","band":"ffd23f","neon":"ff7a4a","emblem":"ffc83a","face":0}

func part(f,parent):
	var k=Kit.new()
	k.hard=false
	k.ink=1.25
	f.call(k)
	var m=k.node()
	parent.add_child(m)
	return m

var decks=[]
func deck(col):
	for q in decks: q.queue_free()
	decks=[]
	decks.append(part(func(k):
		k.begin()
		var pt=func(u,w,y):
			var z=(u-.5)*1.3
			var e=clampf((absf(z)-.42)/.23,0.,1.)
			return Vector3((w-.5)*.34*sqrt(1.-pow(clampf((absf(z)-.46)/.19,0.,1.),2.)*.75),.13+.13*e*e+y,z)
		k.grid(func(u,w): return pt.call(u,w,.035),18,3,col[0],0)
		k.grid(func(u,w): return pt.call(1.-u,w,0.),18,3,col[1],0)
		for s in [0.,1.]: k.grid(func(u,w): return pt.call(u if s==0. else 1.-u,s,.035*(1.-w)),18,1,col[2],0)
		k.done()
		for z in [-.36,.36]: k.box(Vector3(0,.065,z),Vector3(.24,.055,.07),"d8dcec",0)
		k.ink=0.
		for x in [-.06,.06]: k.box(Vector3(x,.108,0),Vector3(.035,.03,.5),"7ff4ff",9)
		,board))
	wheels=part(func(k):
		for z in [-.36,.36]:
			for x in [-.14,.14]: k.tube(Vector3(x-.04,.062,z),Vector3(x+.04,.062,z),.062,.062,col[2],0,10)
		,board)
	decks.append(wheels)

func _ready():
	add_child(rig)
	rig.add_child(board)
	deck(["2a2f58","ffe14a","ff5fa8"])
	flame=part(func(k):
		k.ink=0.
		for i in 9: k.ball(Vector3(sin(i*2.)*.1,.05,.35+i*.2),.2-.019*i,["7ff4ff","ffffff","5fa8ff"][i%3],9,7,5),board)
	flame.visible=false
	rig.add_child(doll)
	doll.dress(LOOK,true,false)
	# 허리에 단 끈 두 줄
	for q in [[Vector3(-.12,.05,.09),.022,7,"ff7a4a",.075],[Vector3(-.12,.05,-.09),.022,7,"ff7a4a",.075]]:
		var m=MeshInstance3D.new()
		m.mesh=ImmediateMesh.new()
		m.top_level=true
		add_child(m)
		var a=[]
		for i in q[2]: a.append(Vector3.ZERO)
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=Color(q[3])
		var edge=mat.duplicate()
		edge.albedo_color=Color("120b20")
		ribbons.append({"m":m,"at":q[0],"w":q[1],"pts":a,"old":a.duplicate(),"mat":mat,"edge":edge,"l":q[4],"fresh":true})

func play(n,at=0.):
	if n=="cast":
		point=.72
		return
	act=n
	act_t=at

# 두 마디 다리
func knee(a,b,l1,l2,pole):
	var d=b-a
	var l=clampf(d.length(),.05,l1+l2-.004)
	d=d.normalized()
	var e=a+d*l
	var m=(l1*l1-l2*l2+l*l)/(2.*l)
	var h=sqrt(maxf(0.,l1*l1-m*m))
	return [a+d*m+(pole-d*pole.dot(d)).normalized()*h,e]

# r은 rider.gd. 이 노드의 -z가 앞, 몸은 +x를 본다.
func pose(dt,r):
	t+=dt
	var L=Doll.len_
	var sp=r.v.length()
	var wall=r.on_wall()
	var air=r.state=="air"
	var rail=r.state=="rail"
	var fast=clampf(sp/19.,0.,1.)
	var push=r.push if r.state=="ground" and r.pushing>.2 else -1.
	var goal=.16+.2*fast+maxf(0.,r.squash)*.50
	# 공중의 세 자세: 쭉 뻗어 오르기, 무릎을 당겨 멈춘 듯 떠 있기, 활짝 펴고 내려오기
	var up_k=clampf((r.v.y-2.5)/4.,0.,1.) if air else 0.
	var top_k=(1.-clampf((absf(r.v.y)-1.)/3.2,0.,1.)) if air and r.airtime>.12 else 0.
	var fall_k=clampf((-r.v.y-3.)/6.,0.,1.) if air else 0.
	if air: goal=-.03*up_k+.52*top_k+.13*fall_k
	if r.squash<0.: goal=-.05
	if rail: goal=.3+sin(t*9.)*.03
	if r.boost>0.: goal=.44
	if r.slide>.3: goal=.46
	if push>=0.: goal=.14+.12*sin(push*TAU)
	if r.spin>0.: goal=.40*sin((1.-r.spin)*PI)
	# 용수철처럼: 훅 들어가고 살짝 지나쳤다가 돌아온다.
	low_v+=((goal-low)*330.-low_v*24.)*minf(dt,.034)
	low=clampf(low+low_v*minf(dt,.034),-.09,.66)
	pop=maxf(0.,pop-dt*3.6)
	thump=maxf(0.,thump-dt*2.6)
	wob=maxf(0.,wob-dt)
	plant=maxf(0.,plant-dt)
	dodge=maxf(0.,dodge-dt*1.9)
	var bump=sin(t*27.)*.009*fast*float(r.state=="ground")+.10*sin(thump*PI*2.)*thump
	# 보드
	var s=1.-r.spin
	var roll=0.
	var yaw=0.
	var body_yaw=0.
	var lift=0.
	if r.spin>0.:
		var e=1.-pow(1.-s,2.2)
		match r.spins%4:
			0: roll=TAU*e
			1: yaw=TAU*2.*e
			2:
				roll=-TAU*e
				yaw=TAU*e
			3:
				yaw=-TAU*e
				body_yaw=-TAU*e
		lift=sin(s*PI)*.26
	# 네 가지 묘기: 0 보드 돌리기 1 두 바퀴 팽이 2 뒤로 공중제비 3 옆으로 구르며 돌기
	var kind=r.spins%4 if r.spin>0. else -1
	var ez=s*s*(3.-2.*s)
	var T=Basis.IDENTITY
	if kind==2: T=Basis(Vector3.RIGHT,TAU*ez)
	elif kind==3: T=Basis(Vector3.UP,-TAU*ez)*Basis(Vector3.BACK,sin(ez*PI)*.95)
	elif kind==1: T=Basis(Vector3.BACK,sin(ez*PI)*.35)
	var mid=Vector3(0,.72,0)
	rig.transform=Transform3D(T,mid-T*mid+Vector3(0,.25*sin(s*PI)*float(kind>=2),0))
	if kind==2:
		roll=0.
		yaw=0.
		lift=0.
	elif kind==3:
		yaw=0.
		body_yaw=0.
		lift=0.
	turn=lerpf(turn,r.slide*1.25*(1. if r.lean>=0. else -1.)+(PI*.5 if rail and r.line.kind not in ["전깃줄","네온 노선"] else 0.),1.-exp(-dt*14.))
	pitch=lerpf(pitch,(clampf(r.v.y*.05,-.45,.7) if air else (-.0 if push<0. else 0.))+(.2 if r.boost>0. and not air else 0.),1.-exp(-dt*12.))
	pitch+=.85*sin(pop*PI)*float(air)-.35*pop*float(not air)
	board.rotation=Vector3(pitch,yaw+turn,roll+tip*.5*float(not air))
	board.position=Vector3(0,lift*.55+absf(pitch)*.16,0)
	wheels.rotation.x=0.
	tip=lerpf(tip,-r.lean*.80,1.-exp(-dt*11.))
	facing=lerpf(facing,1. if push>=0. else (.8 if r.boost>0. else (.55 if air else .3+.25*fast)),1.-exp(-dt*9.))
	var fy=facing*PI*.42+turn*.55+body_yaw
	var B=Basis(Vector3.UP,fy)
	var tl=Basis(Vector3.BACK,0.)
	# 골반과 척추
	var j=PackedVector3Array()
	j.resize(18)
	var fr0=B*Vector3(1,0,0)
	var cr0=B*Vector3(0,0,1)
	var forward=.12+low*.92-.34*up_k+.26*fall_k-.30*pop+.22*sin(thump*PI*2.)*thump+(.2 if push>=0. else 0.)+(.52 if r.boost>0. else 0.)
	var side=Vector3(sin(-tip)*0.,0,0)
	var hp=Vector3(-.05-low*.22,L.thigh+L.shin+.135-low*.80+bump+lift*.55,.03)
	hp+=Basis(Vector3.FORWARD,-tip)*Vector3(0,hp.y,0)-Vector3(0,hp.y,0)
	j[J.PELVIS]=hp
	if point>0.: forward-=.30*(1. if point>.52 else -1.2)
	var spine=B*Vector3(sin(forward),cos(forward),0)
	spine=(spine+Vector3(sin(tip)*.55,0,0)).normalized()
	# 휘청이며 버티기, 뒤로 젖혀 피하기
	if wob>0.: spine=(spine+(fr0*sin(t*15.)*.55+cr0*cos(t*11.)*.45)*minf(1.,wob*2.2)).normalized()
	if dodge>0.: spine=(spine-Vector3(0,.55,0)*sin(dodge*PI)+Vector3(-.75,0,.9*dodge_side*.4)*sin(dodge*PI)).normalized()
	j[J.SPINE]=hp+spine*L.spine*.5
	j[J.NECK]=hp+spine*L.spine
	j[J.HEAD]=j[J.NECK]+(spine+Vector3.UP*1.1).normalized()*.04
	var right=B*Vector3(0,0,1)
	var cr=Basis(Vector3.UP,.25*(1.-facing))*right
	for i in 2: j[[J.UL,J.UR][i]]=j[J.NECK]-spine*.045+cr*L.shoulder*(-1. if i==0 else 1.)
	# 팔
	var fr=B*Vector3(1,0,0)
	for i in 2:
		var z=-1. if i==0 else 1.
		var g=fr*.14+cr*z*.34+Vector3(0,-.22+low*.3,0)
		if push>=0.:
			var ph=sin(push*TAU+(0. if i==0 else PI))
			g=fr*(.36*ph+.02)+cr*z*.20+Vector3(0,-.24+.20*absf(ph),0)
		elif point>0.:
			# 파트너에게 외치며 내지르기: 크게 당겼다가 쭉
			if point>.52: g=(-fr*.40+cr*z*.20+Vector3(0,.10,0)) if i==1 else (fr*.30+cr*z*.16+Vector3(0,.12,0))
			else: g=(fr*.60+Vector3(0,.10,0)) if i==1 else (-fr*.36+cr*z*.30+Vector3(0,-.16,0))
		elif r.boost>0.: g=-fr*.50+cr*z*.26+Vector3(0,.06+.04*sin(t*30.+i),0)
		elif wob>0.: g=cr*z*(.36+.10*sin(t*21.+i*3.))+Vector3(0,.20*sin(t*23.+i*3.1),0)+fr*.16*cos(t*19.+i*2.)
		elif plant>0. and i==1: g=(-cr*.10-fr*.42+Vector3(0,.02,0))
		elif rail and r.where>0. and int(r.run_no)%3==1: g=(fr*.10+cr*z*.40+Vector3(0,.34,0)) if i==0 else (cr*z*.10+Vector3(0,-.44,0))
		elif rail and int(r.run_no)%3==2: g=fr*.30*(1. if i==0 else -1.)+cr*z*.34+Vector3(0,.16,0)
		elif rail: g=cr*z*.46+Vector3(0,.12+sin(t*9.+i*2.4)*.1,0)+fr*.06
		elif r.slide>.3: g=(cr*z*.44+Vector3(0,.22,0)) if i==0 else (-fr*.05+cr*z*.3+Vector3(0,-.42,0))
		elif wall: g=(cr*z*.4+Vector3(0,.2,0)) if i==0 else (cr*z*.32+Vector3(0,-.34,0))
		elif air:
			if kind==0: g=cr*z*.42+Vector3(0,.30,0)                                         # 활짝
			elif kind==1: g=fr*.22+cr*z*(-.05)+Vector3(0,-.10,0)                            # 몸에 붙이고 팽이
			elif kind==2: g=fr*.30+cr*z*.10+Vector3(0,-.42,0)                               # 두 손으로 보드 잡기
			elif kind==3: g=(cr*z*.40+Vector3(0,.34,0)) if i==0 else (cr*z*.12+Vector3(0,-.48,0)) # 한 손은 하늘, 한 손은 보드
			elif top_k>.35:
				# 꼭대기에서는 뛸 때마다 다른 멋: 보드 잡기, 두 손 번쩍, 옆으로 뻗기
				match r.jumps%3:
					0: g=(fr*.10+cr*z*.14+Vector3(0,-.52,0)) if i==1 else (cr*z*.42+Vector3(0,.40,0))
					1: g=cr*z*.26+Vector3(0,.50,0)
					_: g=(cr*z*.56+Vector3(0,.12,0)) if i==0 else (-fr*.12+cr*z*.10+Vector3(0,-.52,0))
			elif r.v.y>0.: g=cr*z*.28+Vector3(0,.50,0)+fr*.14
			else: g=cr*z*.56+Vector3(0,.22+.06*sin(t*16.+i*2.),0)-fr*.10
		elif absf(tip)>.34 and fast>.35: g=(-cr*signf(tip)*0.+cr*z*.46+Vector3(0,.26,0)) if (z>0.)==(tip>0.) else (cr*z*.34+Vector3(0,-.44,0)+fr*.08)   # 파고들 때 안쪽 손은 땅으로
		elif fast>.55: g=-fr*(.24+.16*fast)+cr*z*.38+Vector3(0,-.10+.03*sin(t*13.+i*2.),0)
		if high>0. and (i==0)==(high_side<0.): g=fr*.15+cr*z*.22+Vector3(0,.36,0)
		# 손은 조금 지나쳤다가 제자리에 선다.
		var q=minf(dt,.034)
		hand_v[i]+=((g-hands[i])*300.-hand_v[i]*21.)*q
		hands[i]+=hand_v[i]*q
		hands[i]=hands[i].limit_length(.72)
		var u=j[[J.UL,J.UR][i]]
		# 아주 빠른 순간에는 팔이 그림처럼 늘어난다.
		var long=1.+clampf(hand_v[i].length()*.035-.08,0.,.30)
		var e=knee(u,u+hands[i]*long,L.arm*long,L.fore*long,-fr*.7+Vector3(0,-.6,0)+cr*z*.35)
		j[[J.LL,J.LR][i]]=e[0]
		j[[J.WL,J.WR][i]]=e[1]
	# 오래 서 있으면 저절로 논다.
	rest_t=rest_t+dt if sp<.4 and r.state=="ground" and not front else 0.
	if rest_t>4. and act=="":
		play(["yes","dance","phone","arms"][randi()%4])
		rest_t=-2.
	# 사람 동작을 상체에 섞기
	point=maxf(0.,point-dt)
	if act!="":
		act_t+=dt
		var end=Doll.span(act)
		if act_t>end: act=""
		act_w=move_toward(act_w,0. if act=="" or act_t>end-.16 else 1.,dt*9.)
		if act!="":
			var c=Doll.fit(Doll.clip(act,act_t))
			var A=Basis(Vector3.UP,PI*.42+turn*.4)
			for i in range(J.SPINE,J.WR+1): j[i]=j[i].lerp(hp+A*(c[i]-c[0]),act_w*(.55 if i<4 else .95))
	else: act_w=move_toward(act_w,0.,dt*8.)
	# 앞 자세에서 물 흐르듯 이어 준다.
	if prev!=null and not front:
		var k=1.-exp(-dt*(24. if r.spin>0. or act!="" else 30.))
		for i in range(J.SPINE,J.WR+1): j[i]=hp+(prev[i]-prev[0]).lerp(j[i]-hp,k)
	prev=j.duplicate()
	# 다리
	var bb=Transform3D(Basis.from_euler(Vector3(pitch,turn,tip*.5*float(not air))),board.position+Vector3(0,.165,0))
	var hside=Basis(Vector3.UP,facing*.7+turn*.7)*Vector3(0,0,1)
	for i in 2:
		var z=-1. if i==0 else 1.
		var h=hp+hside*z*.085+Vector3(0,-.03,0)
		j[[J.HL,J.HR][i]]=h
		var f=bb*Vector3(-.0,0.,z*(.3 if i==0 else .33))
		var toe=bb.basis*Basis(Vector3.UP,(.55 if i==0 else -.12)+facing*.5*float(i==0))*Vector3(.13,0,0)
		if r.spin>0.: f+=Vector3(0,lift*.9,0)
		if push>=0. and i==1:
			# 뒷발로 땅을 차고 다시 올라탄다.
			var p=push
			var w=smoothstep(0.,.16,p)*(1.-smoothstep(.78,1.,p))
			var sweep=smoothstep(.1,.62,p)
			var g=Vector3(.3,.07+.36*smoothstep(.55,.82,p)*(1.-smoothstep(.82,1.,p))+.1*(1.-smoothstep(0.,.2,p)),lerpf(-.42,.72,sweep))
			f=f.lerp(g,w)
			toe=toe.lerp(Vector3(.0,-.05-.1*smoothstep(.4,.7,p),-.14),w)
		var e=knee(h,f+Vector3(0,.10,0),L.thigh,L.shin,Basis(Vector3.UP,facing*.7)*Vector3(1,.15,z*.45))
		j[[J.KL,J.KR][i]]=e[0]
		j[[J.AL,J.AR][i]]=e[1]
		j[[J.BL,J.BR][i]]=e[1]+toe
	doll.look=Vector3(.25+sin(t*.8)*.08,-.05-low*.12+(clampf(r.v.y*.03,-.4,.3) if air else 0.),-1.).normalized() if not front else Vector3(1.,.02,-.35).normalized()
	doll.apply(j)
	blink-=dt
	if blink<-.12: blink=randf_range(1.6,4.)
	shout-=dt
	glad-=dt
	high-=dt
	sting-=dt
	# 눈매: 0 보통 1 깜빡 2 외침 3 눈웃음 4 이 악물기 5 놀람 6 아픔 7 장난 웃음 8 집중 9 감탄. 입은 따로 고른다.
	var e=0
	var m=0
	if sting>0.:
		e=6
		m=6
	elif wob>0. or dodge>.2:
		e=5
		m=5
	elif shout>0.:
		e=2
		m=2
	elif r.boost>0.:
		e=4
		m=4
	elif glad>0.:
		e=3
		m=3
	elif r.spin>0.:
		e=7
		m=7
	elif air and r.v.y<-13.:
		e=5
		m=2
	elif air and r.airtime>.7:
		e=9
		m=3
	elif rail or wall:
		e=7
		m=7
	elif blink<0.: e=1
	elif fast>.75:
		e=8
		m=8 if sin(t*.9)>-.3 else 9
	# 목소리가 나는 동안에는 입을 놀린다.
	if talking: m=[2,1,3,5,1,2,9][int(t*12.)%7]
	cell=e
	lips=m
	# 눈동자는 보는 곳을 따라간다.
	var g=Vector2(sin(t*.7)*.25,0.)
	if gaze_at!=null:
		var q=(global_transform*Transform3D(Basis(doll.sk.get_bone_pose_rotation(Doll.HEAD)),doll.sk.get_bone_pose_position(Doll.HEAD))).affine_inverse()*gaze_at
		if q.x>.1: g=Vector2(q.z,-q.y).normalized()*minf(1.,Vector2(q.z,q.y).length()/q.x)
	gaze=gaze.lerp(g,1.-exp(-dt*9.))
	# 머리카락: 달리면 뒤로 눕고, 떨어지면 위로 뜨고, 흔들린다.
	var wind=(global_basis.inverse()*r.v)*-.030
	wind.y=clampf(wind.y,-.35,.6)
	var want_=wind.limit_length(.78)+Vector3(sin(t*13.),sin(t*9.)*.5,sin(t*11.))*.075*(.3+fast)
	hair_v+=((want_-doll.sway)*120.-hair_v*8.)*minf(dt,.03)
	doll.sway=(doll.sway+hair_v*minf(dt,.03)).limit_length(1.0)
	flame.visible=r.boost>0. or (air and not r.twice and r.v.y>0.)
	flame.scale=Vector3(1.,1.,1.4+sin(t*47.)*.35) if r.boost>0. else Vector3.ONE*.7
	hip_at=doll.global_transform*Transform3D(Basis(doll.sk.get_bone_pose_rotation(0)),hp)
var low_v=0.
var hand_v=[Vector3.ZERO,Vector3.ZERO]
var point=0.         # 내지르기
var paint=null       # 붓 잔상
var trails=[[],[],[],[]]
# 손과 보드 끝이 빠르게 지나간 자리에 붓 자국을 남긴다.
func strokes(dt,cam,r):
	if paint==null:
		paint=MeshInstance3D.new()
		paint.mesh=ImmediateMesh.new()
		paint.top_level=true
		paint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paint.custom_aabb=AABB(Vector3(-500,-100,-500),Vector3(1000,400,1000))
		var m=ShaderMaterial.new()
		m.shader=load("res://brush.gdshader")
		paint.material_override=m
		add_child(paint)
	var g=doll.sk.global_transform
	var b=board.global_transform
	var at=[g*doll.sk.get_bone_pose_position(Doll.HL),g*doll.sk.get_bone_pose_position(Doll.HR),b*Vector3(0,.13,-.64),b*Vector3(0,.13,.64)]
	var im=paint.mesh
	im.clear_surfaces()
	var hot=r.spin>.05 or r.boost>0. or point>0.
	var open=false
	for i in 4:
		var T=trails[i]
		for q in T: q[1]+=dt
		while T.size() and (T[-1][1]>.20 or T.size()>16): T.pop_back()
		# 몸이 나아가는 만큼은 빼고, 스스로 휘두른 만큼만 센다.
		if dt>0. and hot: T.push_front([at[i],0.])
		elif not hot and T.size(): T.pop_back()
		if T.size()<4: continue
		if not open:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			open=true
		var c=Color(["fff3d6","fff3d6","ff5fa8","7ff4ff"][i])
		for k in T.size()-1:
			var p=T[k][0]
			var q=T[k+1][0]
			if p.distance_to(q)>3.: continue
			var d=(p-q)
			var s=d.cross((cam-p).normalized())
			if s.length()<.0001: continue
			s=s.normalized()
			var u0=float(k)/(T.size()-1)
			var u1=float(k+1)/(T.size()-1)
			var w0=(.13 if i<2 else .17)*(1.-u0*.7)
			var w1=(.13 if i<2 else .17)*(1.-u1*.7)
			for v in [[p+s*w0,u0,0.],[p-s*w0,u0,1.],[q-s*w1,u1,1.],[p+s*w0,u0,0.],[q-s*w1,u1,1.],[q+s*w1,u1,0.]]:
				im.surface_set_color(c)
				im.surface_set_uv(Vector2(v[1],v[2]))
				im.surface_set_uv2(Vector2(i*3.7,0))
				im.surface_add_vertex(v[0])
	if open: im.surface_end()
var front=false
var cell=0
var lips=0
var talking=false
var rig=Node3D.new()   # 보드와 몸을 함께 돌리는 축
var rest_t=0.
var wob=0.           # 휘청
var plant=0.         # 벽 짚기
var dodge=0.         # 아슬아슬하게 젖히기
var dodge_side=1.
var prev=null        # 앞 자세: 동작이 끊기지 않게 잇는다
var pop=0.           # 판 뒤를 차서 띄우는 순간
var thump=0.         # 착지 뒤 튕김
var glad=0.
var high=0.
var high_side=1.
var sting=0.
var gaze=Vector2.ZERO
var gaze_at=null
var view_at=null
var hair_v=Vector3.ZERO
var hip_at=Transform3D.IDENTITY

func flutter(dt,cam,vel):
	doll.face(cam,cell,lips,gaze,1. if cell==5 else 0.)
	for r in ribbons:
		var a=hip_at*r.at
		var pts=r.pts
		if r.fresh or pts[0].distance_to(a)>4.:
			for i in pts.size():
				pts[i]=a-Vector3(0,i*r.l,0)
				r.old[i]=pts[i]
			r.fresh=false
		pts[0]=a
		var blow=-vel*.3+Vector3(sin(t*7.),.4+sin(t*6.3)*1.2,cos(t*6.1))*(1.+vel.length()*.13)
		for i in range(1,pts.size()):
			var q=pts[i]
			pts[i]=q+(q-r.old[i])*.86+(blow+Vector3(0,-6.,0))*dt*dt*7.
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
				var w=r.w*(1.+.25*i/pts.size())+(.013 if pass_==0 else 0.)
				var back=(pts[i]-cam).normalized()*(.012 if pass_==0 else 0.)
				var e=d*(.013 if pass_==0 and i==pts.size()-1 else 0.)
				im.surface_add_vertex(pts[i]+side*w+back+e)
				im.surface_add_vertex(pts[i]-side*w+back+e)
			im.surface_end()

# 잔상: 지금 자세를 한 가지 색으로 찍어 둔다.
func ghost(col):
	var sk=Doll.Shapes.new().puppet(Doll.rests,true,doll.body.mesh)
	sk.top_level=true
	add_child(sk)
	var m=sk.get_meta("body")
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.get_surface_override_material(0).set_shader_parameter("tint",Color(col))
	m.get_surface_override_material(1).set_shader_parameter("bold",0.)
	sk.visible=false
	return {"o":sk,"age":9.}
func stamp(g):
	g.age=0.
	g.o.global_transform=doll.global_transform
	for i in 17:
		g.o.set_bone_pose_position(i,doll.sk.get_bone_pose_position(i))
		g.o.set_bone_pose_rotation(i,doll.sk.get_bone_pose_rotation(i))
