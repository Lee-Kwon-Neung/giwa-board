extends Node3D
# 주인공 솔이와 보드. 두 다리는 늘 보드를 딛고, 밀기·점프·착지·미끄러짐·지시 동작은 사람 동작 자료를 상체에 섞는다.
const Kit=preload("res://kit.gd")
const Motion=preload("res://motion.gd")
var accent_pose=Vector4.ZERO
const Doll=preload("res://doll.gd")
const J=Doll.J
var doll=Doll.new()
var board=Node3D.new()
var plank=Node3D.new()   # 판만 기운다. 바퀴는 땅에 붙어 있다
var wheels
var ribbons=[]
var flame
var t=0.
var low=.35
var turn=0.
var tip=0.
var pitch=0.
var blink=1.
var foot_height=[0.,0.]
var foot_slope=[Vector3.UP,Vector3.UP]
var mount=0.
var fists=[.4,.4]
var glance=0.
var shout=0.
var act=""        # 상체에 섞는 동작
var act_t=0.
var act_w=0.
var facing=0.     # 0이면 옆, 1이면 앞을 본다
var hands=[Vector3.ZERO,Vector3.ZERO]
var roll_w=0.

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
		k.ink=0.
		for x in [-.06,.06]: k.box(Vector3(x,.108,0),Vector3(.035,.03,.5),"7ff4ff",9)
		,plank))
	wheels=part(func(k):
		for z in [-.36,.36]: k.box(Vector3(0,.065,z),Vector3(.24,.055,.07),"d8dcec",0)
		for z in [-.36,.36]:
			for x in [-.14,.14]: k.tube(Vector3(x-.04,.062,z),Vector3(x+.04,.062,z),.062,.062,col[2],0,10)
		,board)
	decks.append(wheels)

func _ready():
	add_child(rig)
	rig.add_child(board)
	board.add_child(plank)
	deck(["2a2f58","ffe14a","ff5fa8"])
	flame=part(func(k):
		k.ink=0.
		for i in 9: k.ball(Vector3(sin(i*2.)*.1,.05,.35+i*.2),.2-.019*i,["7ff4ff","ffffff","5fa8ff"][i%3],9,7,5),board)
	flame.visible=false
	rig.add_child(doll)
	doll.dress({})
	# 길게 휘날리는 빨간 목도리
	for q in [[Vector3(-.115,.385,.045),.060,13,"e0303a",.085],[Vector3(-.115,.385,-.035),.052,11,"cf2834",.080]]:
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
		edge.albedo_color=Color("3a0914")
		var dark=mat.duplicate()
		dark.albedo_color=Color("a01a2c")
		ribbons.append({"m":m,"at":q[0],"w":q[1],"pts":a,"old":a.duplicate(),"mat":mat,"edge":edge,"dark":dark,"l":q[4],"fresh":true,"nose":null})

const MOODS=[[0,0],[7,0],[0,7],[3,0],[8,0],[0,8],[7,9],[9,5],[0,3],[8,7],[3,7],[10,8]]
# 필살기 장면: 자세를 직접 받아 그대로 놓는다. duo.gd가 부른다.
func staged(p):
	var L=Doll.len_
	var j=PackedVector3Array()
	j.resize(18)
	var up=p.up.normalized()
	var hp=Vector3(0,.72,0)
	j[J.PELVIS]=hp
	j[J.NECK]=hp+up*L.spine
	j[J.SPINE]=(hp+j[J.NECK])*.5
	j[J.HEAD]=j[J.NECK]+up.lerp(Vector3.UP,.5).normalized()*.10
	var side=Basis(Vector3.UP,p.tw)*Vector3(0,0,1)
	var hs=Basis(Vector3.UP,p.tw*.25)*Vector3(0,0,1)
	for i in 2:
		var z=-1. if i==0 else 1.
		var u=j[J.NECK]+side*z*L.shoulder-up*.05
		j[[J.UL,J.UR][i]]=u
		var e=knee(u,u+p.h[i],L.arm,L.fore,Vector3(-.6,-.5,z*.5))
		j[[J.LL,J.LR][i]]=e[0]
		j[[J.WL,J.WR][i]]=e[1]
		var h=hp+hs*z*.085+Vector3(0,-.03,0)
		j[[J.HL,J.HR][i]]=h
		var f=knee(h,h+p.f[i],L.thigh*Doll.LEG,L.shin*Doll.LEG,Vector3(1,.2,z*.25))
		j[[J.KL,J.KR][i]]=f[0]
		j[[J.AL,J.AR][i]]=f[1]
		var toe=(f[1]-f[0]).normalized()
		j[[J.BL,J.BR][i]]=f[1]+(Vector3(1,0,z*.15).slide(toe).normalized())*.13
		doll.hand(i,1.)
	doll.transform=Transform3D.IDENTITY
	doll.look=Vector3(1,.02,0)
	doll.apply(j)
	cell=p.e
	lips=p.m
	gaze=Vector2.ZERO
	prev=null
	doll.sway=Vector3(-.5,.15+.1*sin(t*30.),.1*sin(t*23.))
	hip_at=doll.global_transform*Transform3D(Basis(doll.sk.get_bone_pose_rotation(Doll.CHEST)),hp)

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
	var ground=r.state=="ground"
	var air=r.state=="air"
	var rail=r.state=="rail"
	var fast=clampf(sp/19.,0.,1.)
	var push=r.push if ground and r.pushing>.2 else -1.
	ollie+=dt
	fell=r.bail>0.
	var man=r.manual if ground else 0.
	var stand=ground and sp<.45 and r.wish.length()<.1 and not front and not fell and r.n.y>.97
	rest_t=rest_t+dt if stand else 0.
	off=move_toward(off,1. if rest_t>.9 else 0.,dt*(3.2 if rest_t>.9 else 5.5))
	var o_=smoothstep(0.,1.,off)
	accent_pose=accent_pose.lerp(Motion.ride(r,t,rest_t,front),1.-exp(-dt*11.))
	var mood=Motion.FACE[int(t*.48)%Motion.FACE.size()]
	# 공중의 세 자세: 쭉 뻗어 오르기, 무릎을 당겨 멈춘 듯 떠 있기, 활짝 펴고 내려오기
	var up_k=clampf((r.v.y-2.5)/4.,0.,1.) if air else 0.
	var top_k=(1.-clampf((absf(r.v.y)-1.)/3.6,0.,1.)) if air and r.airtime>.12 else 0.
	var fall_k=clampf((-r.v.y-3.)/6.,0.,1.) if air else 0.
	var kick_=1.-smoothstep(.07,.30,ollie)              # 판 뒤를 차는 순간
	var suck=smoothstep(.08,.24,ollie)*float(air)        # 무릎을 끌어 올린다
	# 묘기
	var s=1.-r.spin
	var tk=r.TRICKS[r.trick] if r.spin>0. and air else null
	var kind=int(tk[4]) if tk!=null else -1
	var hold_=smoothstep(0.,.18,s)*(1.-smoothstep(.76,1.,s)) if kind>=0 else 0.
	var ez=s*s*(3.-2.*s)
	# --- 무릎 높이
	var goal=.10+.15*fast+maxf(0.,r.squash)*.50+.02*sin(t*1.9)*(1.-fast)
	if ground and r.n.y<.96 and not wall: goal+=clampf(-r.v.y*.045,-.16,.20)      # 굽은 면: 내려갈 때 웅크리고 오를 때 편다
	if air: goal=lerpf(-.06*up_k+.46*top_k+.10*fall_k,.44,suck*up_k*.8)
	if kick_>0. and ollie<.3: goal=lerpf(goal,-.05,kick_)
	if rail: goal=[.28,.24,.30,.36,.34][r.grind_kind]+sin(t*9.)*.03
	if man>0.: goal=.24+.03*sin(t*7.)
	if r.boost>0.: goal=.44
	if r.slide>.3: goal=.50
	if push>=0.: goal=.05+.17*sin(minf(1.,push*1.5)*PI)
	if kind==0: goal=.40*hold_+.10
	elif kind==1 or kind==3: goal=.16+.46*hold_
	elif kind==2: goal=.16+.44*hold_
	if r.stall>0.: goal=.40
	goal=lerpf(goal,.03+.012*sin(t*1.7),o_)
	# 용수철처럼: 훅 들어가고 살짝 지나쳤다가 돌아온다.
	low_v+=((goal-low)*330.-low_v*24.)*minf(dt,.034)
	low=clampf(low+low_v*minf(dt,.034),-.09,.68)
	pop=maxf(0.,pop-dt*3.6)
	thump=maxf(0.,thump-dt*2.6)
	wob=maxf(0.,wob-dt)
	plant=maxf(0.,plant-dt)
	dodge=maxf(0.,dodge-dt*1.9)
	# 턱을 넘으면 보드만 튀고 머리 높이는 그대로 간다.
	if last_pos!=null and ground:
		var e_=(r.pos-last_pos-r.v*dt).dot(r.n)
		if absf(e_)<.6 and absf(e_)>.015: absorb=clampf(absorb-e_*.8,-.24,.14)
	last_pos=r.pos
	absorb*=exp(-dt*8.)
	var bump=sin(t*27.)*.008*fast*float(ground)+.10*sin(thump*PI*2.)*thump
	# --- 몸이 차례로 기운다: 고개, 어깨, 보드
	var want_l=clampf(r.lean*(1.+.35*fast),-1.1,1.1)
	lh=lerpf(lh,want_l,1.-exp(-dt*19.))
	ls=lerpf(ls,want_l,1.-exp(-dt*10.))
	lb=lerpf(lb,want_l,1.-exp(-dt*6.5))
	tip=-lb*.80
	# --- 보드
	var gk=r.grind_kind if rail else -1
	var roll=0.
	var yaw=0.
	var bp=Vector3.ZERO
	var want_p=0.
	if gk>=0: want_p=[0.,.32,-.32,0.,-.26][gk]+.03*sin(t*8.)
	elif man>0.: want_p=.27+.10*sin(t*4.6)*(1.-man/2.4)+.03*sin(t*11.)
	elif air: want_p=clampf(r.v.y*.045,-.15,.32)*(1.-hold_)+(.42*hold_ if r.trick==6 and kind==1 else 0.)
	elif r.boost>0.: want_p=.16
	elif r.slide>.3: want_p=.05
	pitch=lerpf(pitch,want_p,1.-exp(-dt*13.))
	var slam=(smoothstep(0.,.045,ollie)*kick_*.98-.16*smoothstep(.22,.34,ollie)*(1.-smoothstep(.34,.56,ollie)))*float(air)
	var P_=pitch+slam
	turn=lerpf(turn,r.slide*1.35*(1. if r.lean>=0. else -1.)+[0.,0.,0.,PI*.5,.52][maxi(0,gk)]*float(gk>=0)+(.30*hold_ if kind==1 else 0.),1.-exp(-dt*15.))
	if kind==0:
		var e=smoothstep(.07,.84,s)
		roll=TAU*tk[2]*e
		yaw=TAU*tk[3]*e
		bp.y+=.10*sin(s*PI)
	elif kind==1: roll=(.38 if r.trick==4 else -.38)*hold_*float(r.trick!=6)
	# 앞이나 뒤로 기울면 남은 바퀴가 땅에 닿은 채로 가운데가 뜬다.
	bp.y+=absf(sin(P_))*(.36 if not air else .30)+(.05 if gk==3 else 0.)+(.10*suck+.12*hold_*float(kind in [1,3]))
	bpos=bpos.lerp(bp,1.-exp(-dt*26.))
	var stand_b=Transform3D(Basis(Vector3.UP,.9)*Basis(Vector3.RIGHT,1.42),Vector3(-.20,.66,-.30))
	var bt=Transform3D(Basis.from_euler(Vector3(P_,yaw+turn,roll)),bpos)
	if o_>0.: bt=bt.interpolate_with(stand_b,o_)
	board.transform=bt
	plank.rotation.z=clampf(tip*.42,-.36,.36)*float(not air)*(1.-o_)
	# 몸 전체가 도는 묘기
	var T=Basis.IDENTITY
	if kind==2: T=Basis(Vector3.RIGHT,TAU*ez)
	elif kind==3: T=Basis(Vector3.UP,-TAU*ez)*Basis(Vector3.BACK,sin(ez*PI)*.70)
	elif r.stall>0.:
		# 벽 끝을 한 손으로 짚고 거꾸로 멈춘다.
		var h_=smoothstep(0.,.16,.6-r.stall)*smoothstep(0.,.14,r.stall)
		T=Basis(Vector3.BACK,2.3*h_)
	var mid=Vector3(0,.72,0)
	rig.transform=Transform3D(T,mid-T*mid+Vector3(0,.25*sin(s*PI)*float(kind>=2),0))
	# --- 몸이 보는 쪽
	facing=lerpf(facing,1. if push>=0. else (.75 if r.boost>0. else (.95 if gk==3 else (.50 if air else (.62 if o_>.3 else .34+.22*fast)))),1.-exp(-dt*9.))
	var fy=facing*PI*.42+turn*(.30 if r.slide>.3 else .45)-ls*.30
	fy=lerpf(fy,PI*.5,mount)
	var B=Basis(Vector3.UP,fy+accent_pose.z*.34*(1.-mount))
	var fr=B*Vector3(1,0,0)
	var cr0=B*Vector3(0,0,1)
	var toe_side=clampf(tip,-1.,1.)
	var forward=.14+low*.90-.30*up_k+.22*fall_k-.24*pop+.22*sin(thump*PI*2.)*thump+(.24 if push>=0. else 0.)+(.52 if r.boost>0. else 0.)-.10*maxf(0.,toe_side)+.16*maxf(0.,-toe_side)
	if man>0.: forward=.16+.10*sin(t*6.)
	if point>0.: forward-=.30*(1. if point>.52 else -1.2)
	forward=lerpf(forward,.04,o_)+accent_pose.x*.51
	var hp=Vector3(-.05-low*.24,L.thigh*Doll.LEG+L.shin*Doll.LEG+.135-low*.80+bump+bpos.y*.85+absorb,.03)
	hp+=Basis(Vector3.FORWARD,-tip)*Vector3(0,hp.y,0)-Vector3(0,hp.y,0)
	hp.x-=.10*maxf(0.,-toe_side)
	# 무게를 싣는 발
	var weight=0.
	if push>=0.: weight=-.20*smoothstep(0.,.14,push)*(1.-smoothstep(.80,1.,push))
	elif man>0. or gk==1: weight=.17
	elif gk in [2,4]: weight=-.15
	elif r.boost>0.: weight=-.10
	elif ollie<.12: weight=.10
	hips=lerpf(hips,weight,1.-exp(-dt*12.))
	hp.z+=hips
	if o_>0.: hp=hp.lerp(Vector3(.05,L.thigh*Doll.LEG+L.shin*Doll.LEG+.075-low*.6,.03+.010*sin(t*1.3)),o_)
	var j=PackedVector3Array()
	j.resize(18)
	j[J.PELVIS]=hp
	var spine=B*Vector3(sin(forward),cos(forward),0)
	spine=(spine+Vector3(sin(-ls*.8)*.55,0,-hips*.7+(.05*sin(t*1.45) if fast<.3 else 0.))*(1.-o_)).normalized()
	# 휘청이며 버티기, 뒤로 젖혀 피하기
	if wob>0.: spine=(spine+(fr*sin(t*15.)*.55+cr0*cos(t*11.)*.45)*minf(1.,wob*2.2)).normalized()
	if dodge>0.: spine=(spine-Vector3(0,.55,0)*sin(dodge*PI)+Vector3(-.75,0,.9*dodge_side*.4)*sin(dodge*PI)).normalized()
	j[J.SPINE]=hp+spine*L.spine*.5
	j[J.NECK]=hp+spine*L.spine
	j[J.HEAD]=j[J.NECK]+(spine+Vector3.UP*1.1).normalized()*.04
	var cr=Basis(Vector3.UP,.25*(1.-facing)-ls*.28)*cr0
	for i in 2: j[[J.UL,J.UR][i]]=j[J.NECK]-spine*.045+cr*L.shoulder*(-1. if i==0 else 1.)
	# --- 팔
	var top_bt=bt*Transform3D(Basis.IDENTITY,Vector3(0,.15,0))
	for i in 2:
		var z=-1. if i==0 else 1.
		var u=j[[J.UL,J.UR][i]]
		var sway_=.03*sin(t*(2.1+.7*i)+i*2.)+.05*fast*sin(t*5.+i*1.7)
		var g=(fr*(.16+.05*sin(t*1.3))-cr*(.27+.05*fast)+Vector3(0,-.17+low*.22+sway_,0)) if i==0 else (cr*(.20+.05*fast)-fr*(.13+.05*fast)+Vector3(0,-.25+low*.20-sway_,0))
		var grab=null
		if push>=0.:
			var ph=sin(push*TAU-.5+(0. if i==0 else PI))
			g=fr*(.40*ph+.04)+cr*z*.20+Vector3(0,-.24+.22*absf(ph),0)
		elif point>0.:
			# 파트너에게 외치며 내지르기: 크게 당겼다가 쭉
			if point>.52: g=(-fr*.40+cr*z*.20+Vector3(0,.10,0)) if i==1 else (fr*.30+cr*z*.16+Vector3(0,.12,0))
			else: g=(fr*.60+Vector3(0,.10,0)) if i==1 else (-fr*.36+cr*z*.30+Vector3(0,-.16,0))
		elif r.boost>0.: g=-fr*.50+cr*z*.26+Vector3(0,.06+.04*sin(t*30.+i),0)
		elif wob>0.: g=cr*z*(.36+.10*sin(t*21.+i*3.))+Vector3(0,.20*sin(t*23.+i*3.1),0)+fr*.16*cos(t*19.+i*2.)
		elif r.stall>0.: g=Vector3(0,.60,0)+cr*z*.1 if i==1 else cr*z*.40+Vector3(0,-.1,0)
		elif plant>0. and i==1: g=(-cr*.10-fr*.42+Vector3(0,.02,0))
		elif man>0.: g=cr*z*(.46+.04*sin(t*9.+i))+Vector3(0,.14+(.10+.16*(1.-man/2.4))*sin(t*5.2+i*PI),0)-fr*.05
		elif gk==1 or gk==2: g=cr*z*.48+Vector3(0,.16+sin(t*8.+i*2.4)*.10,0)+fr*.05
		elif gk==3: g=(cr*z*.46+Vector3(0,.26,0)) if i==0 else (cr*z*.44+Vector3(0,.02,0)-fr*.12)
		elif rail: g=cr*z*.46+Vector3(0,.12+sin(t*9.+i*2.4)*.1,0)+fr*.06
		elif r.slide>.3: g=(cr*z*.44+Vector3(0,.22,0)) if i==0 else (-fr*.05+cr*z*.3+Vector3(0,-.42,0))
		elif wall: g=(cr*z*.4+Vector3(0,.2,0)) if i==0 else (cr*z*.32+Vector3(0,-.34,0))
		elif air:
			if kind==0: g=cr*z*(.40+.06*sin(s*PI))+Vector3(0,.10+.26*sin(s*PI),0)
			elif kind==1:
				var who=1 if r.trick==4 else 0
				if i==who: grab=[Vector3(.18,-.02,.04),Vector3(-.18,-.02,-.06),Vector3(0,.02,-.60)][r.trick-4]
				g=cr*z*.42+Vector3(0,.44,0)-fr*.08
			elif kind==2: g=fr*.30+cr*z*.10+Vector3(0,-.42,0)
			elif kind==3:
				if i==1: grab=Vector3(.18,-.02,.08)
				g=cr*z*.40+Vector3(0,.40,0)
			elif ollie<.30:
				# 뛰는 순간 두 팔이 위로 치솟는다.
				g=cr*z*.26+Vector3(0,lerpf(-.30,.52,smoothstep(0.,.14,ollie)),0)+fr*.16
			elif top_k>.35: g=[cr*z*.44+Vector3(0,.30,0),cr*z*.52+Vector3(0,.08,0),cr*z*.36+Vector3(0,.42 if i==0 else -.10,0)][r.jumps%3]
			elif r.v.y>0.: g=cr*z*.34+Vector3(0,.40,0)+fr*.12
			else: g=cr*z*.52+Vector3(0,.20+.06*sin(t*16.+i*2.),0)-fr*.06
		elif absf(tip)>.34 and fast>.35: g=(cr*z*.46+Vector3(0,.26,0)) if (z>0.)==(tip>0.) else (cr*z*.34+Vector3(0,-.44,0)+fr*.08)   # 파고들 때 안쪽 손은 땅으로
		elif fast>.72: g=-fr*(.20+.14*fast)+cr*z*.30+Vector3(0,-.12+.03*sin(t*13.+i*2.),0)
		if o_>.2:
			if i==0: grab=Vector3(0,.03,-.56)
			else: g=cr*z*.13+Vector3(0,-.44,0)+fr*.05
		if touch!=null and o_>.3 and (i==1 or both):
			g=(rig.global_transform.affine_inverse()*touch-u+(cr*z*.10 if both else Vector3.ZERO)).limit_length((L.arm+L.fore)*1.10)
			grab=null
		if high>0. and (i==0)==(high_side<0.):
			g=fr*.15+cr*z*.22+Vector3(0,.36,0)
			grab=null
		g+=fr*accent_pose.w*.46+Vector3.UP*accent_pose.y*z*.53
		if front:
			g=fr*.28+cr*z*.245+Vector3(0,.12+.038*sin(t*2.3),0) if i==0 else -fr*.18+cr*z*.21+Vector3(0,-.29,0)
		if mount>.01:
			grab=null
			g=g.lerp(fr*.285+cr*z*.28+Vector3(0,-.22,0),mount)
		# 손은 조금 지나쳤다가 제자리에 선다.
		var hq=minf(dt,.034)
		if grab!=null:
			var to=(top_bt*grab-u)
			g=to if o_>.2 else g.lerp(to,hold_)
		hand_v[i]+=((g-hands[i])*300.-hand_v[i]*21.)*hq
		hands[i]+=hand_v[i]*hq
		hands[i]=hands[i].limit_length(.80)
		# 아주 빠른 순간에는 팔이 그림처럼 늘어난다.
		var long=1.+clampf(hand_v[i].length()*.035-.08,0.,.30)
		if grab!=null: long=clampf(hands[i].length()/(L.arm+L.fore)*1.02,1.,1.45)
		var e=knee(u,u+hands[i]*(1. if grab!=null else long),L.arm*long,L.fore*long,-fr*.7+Vector3(0,-.6,0)+cr*z*.35)
		j[[J.LL,J.LR][i]]=e[0]
		j[[J.WL,J.WR][i]]=e[1]
	# 오래 서 있으면 저절로 논다.
	if rest_t>7. and act=="" and touch==null:
		play(["goggles","dance","phone","chest"][randi()%4])
		rest_t=2.
	# 사람 동작을 상체에 섞기
	point=maxf(0.,point-dt)
	if act=="goggles":
		act_t+=dt
		var lift=smoothstep(.0,.45,act_t)*(1.-smoothstep(.81,1.28,act_t))
		var upper=j[J.UR]
		var reach=j[J.HEAD]+fr*.155+cr*.15+Vector3.UP*(.24+.019*sin(act_t*17.))
		var elbow=knee(upper,reach,L.arm,L.fore,cr*.74-Vector3.UP*.64)
		j[J.LR]=j[J.LR].lerp(elbow[0],lift)
		j[J.WR]=j[J.WR].lerp(elbow[1],lift)
		if act_t>1.28: act=""
	elif act=="nose":
		act_t+=dt
		var e_=sin(clampf(act_t/1.1,0.,1.)*PI)
		var u=j[J.UR]
		var k_=knee(u,j[J.HEAD]+fr*.17+Vector3(0,.10,0)+cr*(.07*sin(act_t*9.)),L.arm,L.fore,-fr*.2+Vector3(0,-1,0)+cr*.5)
		j[J.LR]=j[J.LR].lerp(k_[0],minf(1.,e_*1.8))
		j[J.WR]=j[J.WR].lerp(k_[1],minf(1.,e_*1.8))
		glad=.2
		if act_t>1.1: act=""
	elif act!="":
		act_t+=dt
		var end=Doll.span(act)
		if act_t>end: act=""
		act_w=move_toward(act_w,0. if act=="" or act_t>end-.16 else 1.,dt*9.)
		if act!="":
			var c=Doll.fit(Doll.clip(act,act_t),false,Doll.LEG)
			var A=Basis(Vector3.UP,PI*.42+turn*.4)
			for i in range(J.SPINE,J.WR+1): j[i]=j[i].lerp(hp+A*(c[i]-c[0]),act_w*(.55 if i<4 else .95))
	else: act_w=move_toward(act_w,0.,dt*8.)
	# --- 발: 보드 위 제자리에서 얼마나 떨어졌는지로 움직인다.
	var place=[Vector3(0,.165,-.28),Vector3(0,.165,.33)]
	var toe=[Vector3(.8,0,-.6+.35*fast),Vector3(1.,0,.12)]
	var free_=[Vector3.ZERO,Vector3.ZERO]
	var loose=[0.,0.]
	if air and ollie<.5:
		place[0].z=lerpf(-.04,-.38,smoothstep(.04,.20,ollie))     # 앞발이 판을 끌어 올린다
		place[1].z=lerpf(.52,.33,smoothstep(.10,.30,ollie))
		free_[1].y=.12*smoothstep(.05,.12,ollie)*(1.-smoothstep(.16,.30,ollie))
	if man>0. or gk==1: place[1].z=.48
	if gk in [2,4]: place[0].z=-.46
	if caught and kind<0:
		caught=false
		catch_=true
	if kind==0 and s>.80: caught=true
	if kind==0:
		# 발끝으로 튕기고, 판이 도는 동안 무릎을 당겼다가, 두 발로 딱 잡는다.
		var w=smoothstep(.02,.16,s)*(1.-smoothstep(.76,.94,s))
		var flick=smoothstep(.0,.10,s)*(1.-smoothstep(.16,.44,s))
		var d=signf(tk[2]) if tk[2]!=0. else 0.
		loose=[w,w]
		free_[0]=Vector3(-.30*d*flick,.30*w+.10*flick,-.16*flick)
		free_[1]=Vector3(.12*flick*(1. if tk[3]!=0. else .2),.27*w,.10*w)
	if push>=0.:
		# 뒷발로 땅을 차고 다시 올라탄다. 빠를수록 짧고 가볍게.
		var p=push
		var w=smoothstep(0.,.15,p)*(1.-smoothstep(.76,.98,p))
		var power=lerpf(1.,.72,fast)
		var reach_=lerpf(-.36,.64*power,smoothstep(.14,.56,p))
		var up_=.30*smoothstep(.54,.74,p)*(1.-smoothstep(.80,1.,p))+.14*sin(clampf(p/.15,0.,1.)*PI)
		loose[1]=w
		free_[1]=Vector3(.27,-.105+up_,reach_-.33)*w+Vector3(0,.12*(1.-w)*float(p>.7),0)
		toe[1]=toe[1].lerp(Vector3(.1,-.5*smoothstep(.40,.60,p)*(1.-smoothstep(.70,.85,p)),-1.),w)
		toe[0]=toe[0].lerp(Vector3(.25,0,-1.),w)
	elif ground and r.wish.length()<.1 and sp>.45 and sp<3.4 and not front and man<=0.:
		# 뒤꿈치를 땅에 끌며 멈춘다.
		if not dragging: drag_=true
		dragging=true
		free_[1]=Vector3(.24,-.10,.06)
		loose[1]=.8
		toe[1]=Vector3(.3,.35,-1.)
	else:
		dragging=false
		if r.slide>.3: free_[1]=Vector3(0,0,.04)
	if o_>0.:
		free_[0]=free_[0].lerp(Vector3.ZERO,o_)
	var side_=Basis(Vector3.UP,facing*.7+turn*.7)*Vector3(0,0,1)
	var flat_=Transform3D(Basis.from_euler(Vector3(P_,turn,plank.rotation.z)),bpos)
	for i in 2:
		var z=-1. if i==0 else 1.
		offs[i]=offs[i].lerp(free_[i],1.-exp(-dt*34.))
		var h=hp+side_*z*.085+Vector3(0,-.03,0)
		j[[J.HL,J.HR][i]]=h
		var f=flat_*place[i]+offs[i]
		if o_>0.: f=f.lerp([Vector3(.07,.0,-.12),Vector3(.02,.0,.17)][i],o_)
		var td=(flat_.basis*toe[i]).normalized() if loose[i]<.5 else toe[i].normalized()
		if o_>.5: td=Vector3(.75,0,-.65) if i==0 else Vector3(.85,0,.25)
		# Only sample the pavement for feet that have actually left the deck.
		var contact=maxf(o_,loose[i] if push>=0. and i==1 else 0.)
		var rise=0.
		var normal=Vector3.UP
		if contact>.45 and ground and r.space!=null and not fell and not front:
			var p=global_transform*f
			var hit=r.ray(p+Vector3.UP*.23,p-Vector3.UP*.32)
			if hit!=null and hit.normal.y>.66:
				rise=clampf(hit.position.y-p.y,-.13,.16)*contact
				normal=global_basis.inverse()*hit.normal
		foot_height[i]=lerpf(foot_height[i],rise,1.-exp(-dt*26.))
		foot_slope[i]=foot_slope[i].lerp(normal,1.-exp(-dt*20.))
		f.y+=foot_height[i]*contact
		td=td.lerp(td.slide(foot_slope[i].normalized()),contact)
		var e=knee(h,f+Vector3(0,.10,0),L.thigh*Doll.LEG,L.shin*Doll.LEG,Basis(Vector3.UP,facing*.7)*Vector3(1,.15,z*(.45+.25*low)))
		j[[J.KL,J.KR][i]]=e[0]
		j[[J.AL,J.AR][i]]=e[1]
		j[[J.BL,J.BR][i]]=e[1]+td.normalized()*.13
	if mount>.01:
		for i in 2:
			var hip=j[[J.HL,J.HR][i]]
			var side_sign=1. if i==1 else -1.
			var legs=knee(hip,hip+Vector3(side_sign*.17,-.46,.10-.16*side_sign),L.thigh*Doll.LEG,L.shin*Doll.LEG,Vector3(side_sign*.55,.1,-1))   # 등을 딛고 반쯤 일어선 기수
			for idx in 3:
				var joint=[[J.KL,J.AL,J.BL],[J.KR,J.AR,J.BR]][i][idx]
				j[joint]=j[joint].lerp(legs[mini(idx,1)]+(Vector3.FORWARD*.13 if idx==2 else Vector3.ZERO),mount)
	if fell: j=tumble(j,r)
	else: doll.transform=Transform3D.IDENTITY
	# 앞 자세에서 물 흐르듯 이어 준다.
	if prev!=null and not front:
		var k=1.-exp(-dt*(24. if r.spin>0. or act!="" else 30.))
		for i in range(J.SPINE,J.WR+1): j[i]=j[0]+(prev[i]-prev[0]).lerp(j[i]-j[0],k)
		if fell or was_fell>0.:
			for i in range(J.HL,18): j[i]=prev[i].lerp(j[i],k)
			j[0]=prev[0].lerp(j[0],k)
	was_fell=.25 if fell else was_fell-dt
	prev=j.duplicate()
	doll.look=(Vector3(-1.,-.1,0) if false else Vector3(.25+sin(t*.8)*.08+sin(lh)*.75,-.05-low*.12+(clampf(r.v.y*.03,-.4,.3) if air else 0.),-1.)).normalized() if not front else Vector3(1.,.02,-.35).normalized()
	if glance>.01 and view_at!=null:
		var target=global_transform.affine_inverse()*view_at-Vector3.UP*1.35
		target.y=clampf(target.y*.39,-.33,.4)
		doll.look=doll.look.slerp(target.normalized(),glance*.975)
	if stand or front:
		doll.look.y+=mood.w+.053*sin(t*2.7)
		j[J.HEAD]+=Vector3.UP*mood.w*.35
	if stand and off>.8 and act=="" and touch==null:
		var breathe=.009*sin(t*3.3)
		for joint in [J.HEAD,J.NECK,J.UL,J.UR]: j[joint].y+=breathe
		if gaze_at!=null and glance>.75:
			var toward=global_transform.affine_inverse()*gaze_at-j[J.HEAD]
			doll.look=doll.look.slerp(toward.normalized(),.24)
	elif sp>5. and not air and not fell and gaze_at!=null:
		doll.look=doll.look.slerp((global_transform.affine_inverse()*gaze_at-j[J.HEAD]).normalized(),.32*smoothstep(.45,.9,sin(t*1.4)))
	# 손: 힘을 줄 때 쥐고, 균형을 잡을 때 편다.
	for i in 2:
		var grip=.38
		if push>=0. or r.boost>0. or point>0. or shout>0. or fast>.72 and not air: grip=1.
		elif (air and kind>=0) or man>0. or rail or wob>0. or fell or touch!=null: grip=.08
		if o_>.2 and i==0: grip=.55
		fists[i]=lerpf(fists[i],grip,1.-exp(-dt*20.))
		doll.hand(i,fists[i])
	doll.apply(j)
	if stand or front:
		var neck=doll.sk.get_bone_pose_rotation(Doll.HEAD)
		doll.sk.set_bone_pose_rotation(Doll.HEAD,neck*Quaternion(Vector3.RIGHT,mood.z*.5*sin(t*1.5)))
	blink-=dt
	if blink<-.12: blink=randf_range(1.6,4.)
	shout-=dt
	glad-=dt
	high-=dt
	sting-=dt
	# 눈매: 0 보통 1 깜빡 2 외침 3 눈웃음 4 이 악물기 5 놀람 6 아픔 7 장난 웃음 8 집중 9 감탄. 입은 따로 고른다.
	var e=0
	var m=0
	if sting>0. or fell:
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
	# 서 있을 때는 기분이 바뀐다: 눈매와 입을 섞은 표정들
	if e==0 and m==0:
		if off>.6: 
			e=int(mood.x)
			m=int(mood.y)
		elif r.manual>0.: 
			e=8
			m=8
	if touch!=null:
		e=3
		m=0 if sin(t*2.)>0. else 3
	if front:
		e=1 if blink<0. else (8 if sin(t*1.2)>.75 else 0)
		m=3 if sin(t*1.2)>.75 else 0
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
	hip_at=doll.global_transform*Transform3D(Basis(doll.sk.get_bone_pose_rotation(Doll.CHEST)),hp)
var low_v=0.
var lh=0.            # 고개, 어깨, 보드가 차례로 기운다
var ls=0.
var lb=0.
var ollie=9.         # 뛴 뒤 흐른 시간
var off=0.           # 보드에서 내려선 정도
var absorb=0.        # 턱을 넘을 때 무릎이 받아 주는 높이
var last_pos=null
var fell=false
var offs=[Vector3.ZERO,Vector3.ZERO]  # 발이 보드에서 떨어진 만큼
var bpos=Vector3.ZERO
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
		if dt>0. and hot and (i>=2 or point>0. or r.spin>.05): T.push_front([at[i],0.])
		elif T.size(): T.pop_back()
		if T.size()<4: continue
		var c=Color(["fff3d6","fff3d6","ff5fa8","7ff4ff"][i])
		for k in T.size()-1:
			var p=T[k][0]
			var q=T[k+1][0]
			if p.distance_to(q)>3.: continue
			var d=(p-q)
			var s=d.cross((cam-p).normalized())
			if s.length()<.0001: continue
			if not open:
				im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				open=true
			s=s.normalized()
			var u0=float(k)/(T.size()-1)
			var u1=float(k+1)/(T.size()-1)
			var w0=(.037 if i<2 else .068)*(1.-u0*.91)
			var w1=(.037 if i<2 else .068)*(1.-u1*.91)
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
	doll.shade("gust",(-vel*.055+hip_at.basis.z.normalized()*.25*sin(t*2.3)).limit_length(1.25)+Vector3(.12*sin(t*1.7),.10,.12*cos(t*1.3)))
	for r in ribbons:
		var a=hip_at*r.at
		var pts=r.pts
		# 바람: 달린 반대쪽으로 불고, 느리면 등 뒤로 늘어진다.
		var fwd=hip_at.basis.x.normalized()
		var blow=-vel*.62-fwd*(1.2+sin(3.2*t)*.5)+hip_at.basis.z.normalized()*(.9*sin(1.7*t+r.w*60.))
		if r.fresh or pts[0].distance_to(a)>1.6 or (r.nose!=null and r.nose.dot(fwd)<-.2):
			# 컷이 바뀌어 자리가 튀면 바람결을 따라 미리 휘어 놓는다.
			var way=(blow.normalized()*minf(1.,.35+vel.length()*.12)+Vector3.DOWN*maxf(.15,.8-vel.length()*.11)).normalized()
			for i in pts.size():
				pts[i]=a+way*i*r.l-fwd*.06*minf(1.,i)
				r.old[i]=pts[i]
			r.fresh=false
		r.nose=fwd
		pts[0]=a
		pts[1]=a+(-fwd*.85+Vector3.UP*.12).normalized()*r.l     # 목 뒤에서 나온다
		for i in range(2,pts.size()):
			var q=pts[i]
			var u=float(i)/pts.size()
			var flick=Vector3(sin(t*7.),.4+sin(t*6.3-i*.7)*1.2,cos(t*6.1-i*.5))*(1.+vel.length()*.13)
			pts[i]=q+(q-r.old[i])*.86+(blow+flick*(.4+u)+Vector3(0,-6.,0))*dt*dt*7.
			r.old[i]=q
		for i in range(2,pts.size()-1): pts[i]=pts[i].lerp((pts[i-1]+pts[i+1])*.5,.30)   # 꺾이지 않고 부드럽게 휜다
		for k in 3:
			for i in range(1,pts.size()):
				var d=pts[i]-pts[i-1]
				pts[i]=pts[i-1]+d.normalized()*r.l if d.length()>.0001 else pts[i-1]-Vector3(0,r.l,0)
		# 천의 결: 물결이 끝으로 갈수록 커지고, 폭은 비틀리며 좁아졌다 넓어진다.
		var n=pts.size()
		var gale=clampf(vel.length()/14.,.15,1.)
		var A=[]
		var W=[]
		var turn_=[]
		for i in n:
			var d=(pts[mini(i+1,n-1)]-pts[maxi(i-1,0)]).normalized()
			var eye=(cam-pts[i]).normalized()
			var flat_=d.cross(eye).normalized()
			var u=float(i)/(n-1)
			var ph=u*(6.5+r.w*30.)-t*(5.+9.*gale)+r.w*90.
			A.append(pts[i]+flat_*sin(ph)*(.014+.050*gale)*smoothstep(.06,.6,u))
			var tw=cos(ph*.8+.9)             # 1이면 넓은 면, 0에 가까우면 모로 선 천
			turn_.append(tw)
			W.append(flat_*r.w*(1.+.12*sin(i*PI/n))*(.42+.58*absf(tw))*(1.-.80*smoothstep(.66,1.,u)))
		var im=r.m.mesh
		im.clear_surfaces()
		for pass_ in 3:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,[r.edge,r.mat,r.dark][pass_])
			for i in n:
				var side=W[i]
				var o=A[i]
				var toward=(cam-o).normalized()
				if pass_==0:
					var fat=side.normalized()*.009
					var e=(o-A[maxi(i-1,0)]).normalized()*(.010 if i==n-1 else 0.)-toward*.012
					im.surface_add_vertex(o+side+fat+e)
					im.surface_add_vertex(o-side-fat+e)
				elif pass_==1:
					im.surface_add_vertex(o+side)
					im.surface_add_vertex(o-side)
				else:
					# 뒤집힌 면과 접힌 골은 어둡다.
					var cut=clampf(-.75+1.7*smoothstep(.35,-.35,turn_[i]),-.75,.98)
					im.surface_add_vertex(o+side*cut+toward*.006)
					im.surface_add_vertex(o-side*.985+toward*.006)
			im.surface_end()

# 잔상: 지금 자세를 한 가지 색으로 찍어 둔다.
func ghost(col):
	var sk=Doll.Cast.puppet("sol",Doll.rests)
	sk.top_level=true
	add_child(sk)
	var m=sk.get_meta("body")
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade=ShaderMaterial.new()
	fade.shader=preload("res://afterglow.gdshader")
	fade.set_shader_parameter("paint",Color(col))
	m.set_surface_override_material(0,fade)
	sk.visible=false
	return {"o":sk,"age":9.,"fade":fade}
func stamp(g):
	g.age=0.
	g.o.global_transform=doll.global_transform
	for i in 17:
		g.o.set_bone_pose_position(i,doll.sk.get_bone_pose_position(i))
		g.o.set_bone_pose_rotation(i,doll.sk.get_bone_pose_rotation(i))
		g.o.set_bone_pose_scale(i,doll.sk.get_bone_pose_scale(i))

var hips=0.
var caught=false
var dragging=false
var drag_=false      # 뒤꿈치를 끌기 시작한 순간
var catch_=false     # 도는 판을 두 발로 딱 잡은 순간
var touch=null       # 손을 뻗는 자리(세상 좌표)
var both=false
func top_at():
	var o=doll.sk.global_transform*doll.sk.get_bone_pose_position(Doll.HEAD)
	return o+global_basis.y*.30-global_basis.z*-.02
var was_fell=0.
# 넘어지는 세 가지: 앞으로 구르기, 엉덩방아, 달려 나가며 버티기. 보드는 혼자 굴러가다 돌아온다.
func tumble(j,r):
	var L=Doll.len_
	var k=1.-r.bail/r.BAIL[r.bail_kind]
	var far=sin(minf(1.,k*1.04)*PI)
	board.transform=Transform3D(Basis(Vector3.UP,far*2.4)*Basis(Vector3.BACK,TAU*smoothstep(.05,.42,k)),Vector3(.35*far,.55*sin(clampf(k/.42,0.,1.)*PI),-1.5*far))
	plank.rotation.z=0.
	doll.transform=Transform3D.IDENTITY
	var A=Basis(Vector3.UP,PI*.5)
	if r.bail_kind==2:
		var c=Doll.fit(Doll.clip("sprint" if k<.55 else "jog",t*1.15),false,Doll.LEG)
		for i in 18: j[i]=A*c[i]
		for i in [J.LL,J.WL,J.LR,J.WR]: j[i]+=Vector3(0,.10+.06*sin(t*24.+i),0)
		return j
	var c=Doll.fit(Doll.clip("crouch",t),false,Doll.LEG)
	for i in 18: j[i]=A*c[i]
	if r.bail_kind==0:
		var e=smoothstep(0.,.52,k)
		var curl=1.-smoothstep(.50,.80,k)
		# 몸을 동그랗게 말고 두 바퀴
		for i in range(1,18): j[i]=j[i].lerp(j[0]+(j[i]-j[0])*.62+Vector3(0,.04,-.10),curl)
		var mid=Vector3(0,.42,0)
		var T=Basis(Vector3.RIGHT,-TAU*2.*e)
		doll.transform=Transform3D(T,mid-T*mid+Vector3(0,.30*absf(sin(e*PI*2.))-.06*curl,0))
	else:
		var sit=1.-smoothstep(.62,.90,k)
		var hp=Vector3(0,.17,.05)
		var spine=Vector3(0,.86,.42+.10*sin(t*20.)*(1.-smoothstep(0.,.3,k))).normalized()
		var g=j.duplicate()
		g[0]=hp
		g[J.SPINE]=hp+spine*L.spine*.5
		g[J.NECK]=hp+spine*L.spine
		g[J.HEAD]=g[J.NECK]+Vector3(0,.04,-.01)
		for i in 2:
			var x=-1. if i==0 else 1.
			var u=g[J.NECK]-spine*.045+Vector3(x*L.shoulder,0,0)
			g[[J.UL,J.UR][i]]=u
			var e=knee(u,Vector3(x*.30,.05,.42),L.arm,L.fore,Vector3(x,.2,.5))
			g[[J.LL,J.LR][i]]=e[0]
			g[[J.WL,J.WR][i]]=e[1]
			var h=hp+Vector3(x*.085,-.02,0)
			g[[J.HL,J.HR][i]]=h
			var up_=.30*(1.-smoothstep(.08,.30,k))*(1.+.4*sin(t*17.+i*2.))
			e=knee(h,Vector3(x*.17,.12+up_,-.60),L.thigh*Doll.LEG,L.shin*Doll.LEG,Vector3(x*.3,1,0))
			g[[J.KL,J.KR][i]]=e[0]
			g[[J.AL,J.AR][i]]=e[1]
			g[[J.BL,J.BR][i]]=e[1]+Vector3(x*.04,.11,-.03)
		for i in 18: j[i]=j[i].lerp(g[i],sit)
	return j
