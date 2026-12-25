extends Node3D
# 파트너와 몬스터의 몸. 뼈 몇 개짜리 인형을 만들고 자리를 잡아 준다. 모두 이 게임을 위해 지은 모습이다. 앞은 +z.
const Kit=preload("res://kit.gd")
var sk
var body
var rest=[]        # 뼈마다 제자리
var kind=""
var hurt=0.

func build(kind_,own=true):
	kind=kind_
	var k=Kit.new()
	k.hard=false
	k.ink=1.5
	rest=call("make_"+kind_,k)
	sk=k.puppet(rest.size(),own)
	body=sk.get_meta("body")
	body.custom_aabb=AABB(Vector3(-5,-2,-5),Vector3(10,10,10))
	add_child(sk)
	for i in rest.size(): put(i)
	return self

func put(i,move=Vector3.ZERO,turn=Vector3.ZERO,size=Vector3.ONE):
	sk.set_bone_pose_position(i,rest[i]+move)
	sk.set_bone_pose_rotation(i,Quaternion.from_euler(turn))
	sk.set_bone_pose_scale(i,size)

func shade(n,v):
	var m=body.get_surface_override_material(0)
	if m!=null: m.set_shader_parameter(n,v)

func eye(k,o,r,iris,look=0.):
	# 커다랗고 반짝이는 눈
	var was=k.ink
	k.ball(o,Vector3(r*.82,r,r*.42),"ffffff",0,10,7)
	k.ink=0.
	k.ball(o+Vector3(look*r*.2,-r*.05,r*.17),Vector3(r*.6,r*.76,r*.34),iris,0,9,6)
	k.ball(o+Vector3(look*r*.2,-r*.08,r*.27),Vector3(r*.36,r*.5,r*.27),"17122a",0,8,6)
	k.ball(o+Vector3(r*.2,r*.32,r*.47),r*.19,"ffffff",9,6,4)
	k.ink=was

func bolt_(k,o,s,col="ffe14a",d=.05):
	# 번개 무늬 조각
	var v=[Vector2(.1,.5),Vector2(-.32,-.06),Vector2(-.04,-.06),Vector2(-.14,-.5),Vector2(.32,.1),Vector2(.05,.1),Vector2(.28,.5)]
	k.begin()
	var tr=Geometry2D.triangulate_polygon(PackedVector2Array(v))
	for i in range(0,tr.size(),3):
		var q=[]
		for j in 3: q.append(o+Vector3(v[tr[i+j]].x*s,v[tr[i+j]].y*s,d))
		if (q[1]-q[0]).cross(q[2]-q[0]).z<0.: q=[q[0],q[2],q[1]]
		k.tri(q[0],q[1],q[2],k.c(col,9))
		k.tri(q[0]-Vector3(0,0,d*2),q[2]-Vector3(0,0,d*2),q[1]-Vector3(0,0,d*2),k.c(col,9))
	k.done()

# 찌릿: 막 태어난 콘센트 도깨비. 외뿔, 큰 귀, 플러그 꼬리. 바퀴 판을 타고 따라온다.
# 뼈: 0 몸 1 머리 2 왼팔 3 오른팔 4 왼발 5 오른발 6 꼬리 7 판
func make_pal1(k):
	var M="4fe0c0"
	var C="fff4dc"
	var O="ff8a3a"
	k.bone=0
	k.ball(Vector3(0,.0,0),Vector3(.21,.23,.19),M,0,10,8)
	k.ball(Vector3(0,-.02,.07),Vector3(.145,.17,.14),C,0,9,7)
	k.bone=1
	k.ball(Vector3(0,.18,0),Vector3(.33,.28,.29),M,0,14,10)
	k.ball(Vector3(0,.1,.1),Vector3(.22,.15,.215),C,0,10,7)
	for s in [-1,1]:
		eye(k,Vector3(s*.135,.2,.235),.098,"ff5a7a")
		k.ink=0.
		k.ball(Vector3(s*.235,.1,.205),Vector3(.045,.03,.03),"ff9ab0",0,7,5)
		k.ink=1.5
		# 축 늘어진 큰 귀
		k.tube(Vector3(s*.27,.29,-.02),Vector3(s*.52,.4,-.06),.1,.05,M,0,8)
		k.ball(Vector3(s*.53,.4,-.06),.066,O,0,8,6)
	k.ink=0.
	k.ball(Vector3(0,.085,.312),Vector3(.045,.03,.02),"7a2a3a",0,7,5)
	k.box(Vector3(.02,.085,.325),Vector3(.022,.03,.02),"ffffff",0)
	k.ink=1.5
	k.tube(Vector3(0,.42,.03),Vector3(0,.5,.05),.075,.06,O,0,8)
	k.tube(Vector3(0,.5,.05),Vector3(0,.68,.11),.055,.006,"ffe14a",9,8)
	for i in 2: k.bone=2+i; k.ball(Vector3(0,-.07,0),Vector3(.055,.1,.055),M,0,8,6); k.ball(Vector3(0,-.15,0),.06,O,0,8,6)
	for i in 2: k.bone=4+i; k.ball(Vector3(0,-.03,.03),Vector3(.075,.06,.11),O,0,8,6)
	k.bone=6
	k.tube(Vector3.ZERO,Vector3(0,.09,-.18),.035,.03,"2a2f58",0,7)
	k.tube(Vector3(0,.09,-.18),Vector3(0,.22,-.27),.03,.03,"2a2f58",0,7)
	k.box(Vector3(0,.2,-.29),Vector3(.15,.12,.12),O,0)
	for s in [-1,1]: k.box(Vector3(s*.04,.31,-.29),Vector3(.022,.09,.022),"e8ecff",0)
	k.bone=7
	k.box(Vector3.ZERO,Vector3(.24,.045,.62),"ff5fa8",0)
	for z in [-.18,.18]:
		for s in [-1,1]: k.tube(Vector3(s*.1-.02,-.03,z),Vector3(s*.1+.02,-.03,z),.045,.045,"ffe14a",0,8)
	return [Vector3(0,.36,0),Vector3(0,.52,0),Vector3(-.2,.44,.03),Vector3(.2,.44,.03),Vector3(-.1,.17,.02),Vector3(.1,.17,.02),Vector3(0,.32,-.16),Vector3(0,.08,0)]

# 번개깨비: 방망이를 든 날쌘 소년 도깨비
# 뼈: 0 몸 1 머리 2 왼팔 3 오른팔+방망이 4 왼발 5 오른발 6 꼬리 7 목도리
func make_pal2(k):
	var M="38d0c8"
	var C="fff4dc"
	var O="ff7a3a"
	k.bone=0
	k.tube(Vector3(0,-.18,0),Vector3(0,.22,.02),.18,.27,M,0,10)
	k.ball(Vector3(0,.2,.02),Vector3(.29,.17,.21),M,0,10,7)
	bolt_(k,Vector3(0,.12,.235),.34,"ffe14a",.035)
	k.tube(Vector3(0,-.3,0),Vector3(0,-.12,0),.27,.2,O,0,10)
	for i in 5: k.box(Vector3(cos(i*1.256+.3)*.235,-.29,sin(i*1.256+.3)*.235),Vector3(.09,.09,.09),"3a2a4a",0)
	for s in [-1,1]: k.ball(Vector3(s*.31,.26,0),Vector3(.14,.12,.14),"ffe14a",0,9,6)
	k.bone=1
	k.ball(Vector3(0,.18,0),Vector3(.27,.255,.25),M,0,13,9)
	k.ball(Vector3(0,.08,.09),Vector3(.17,.13,.175),C,0,10,7)
	for s in [-1,1]:
		eye(k,Vector3(s*.112,.185,.205),.078,"ff4a6a")
		k.hexa([Vector3(s*.02,.25,.25),Vector3(s*.2,.31,.2),Vector3(s*.2,.31,.16),Vector3(s*.02,.25,.2),Vector3(s*.02,.285,.26),Vector3(s*.2,.36,.2),Vector3(s*.2,.36,.16),Vector3(s*.02,.285,.2)] if s>0 else [Vector3(-.2,.31,.2),Vector3(-.02,.25,.25),Vector3(-.02,.25,.2),Vector3(-.2,.31,.16),Vector3(-.2,.36,.2),Vector3(-.02,.285,.26),Vector3(-.02,.285,.2),Vector3(-.2,.36,.16)],"17405a",0)
		k.tube(Vector3(s*.21,.24,-.02),Vector3(s*.56,.46,-.16),.095,.012,M,0,8)
		k.tube(Vector3(s*.4,.36,-.09),Vector3(s*.57,.468,-.165),.05,.01,O,0,8)
	for q in [[0,.36,-.1,0,.62,-.34],[.09,.34,-.12,.2,.5,-.38],[-.09,.34,-.12,-.2,.5,-.38],[0,.24,-.2,0,.3,-.5]]: k.tube(Vector3(q[0],q[1],q[2]),Vector3(q[3],q[4],q[5]),.09,.008,"17607a",0,7)
	k.box(Vector3(.045,.04,.258),Vector3(.03,.05,.03),"ffffff",0)
	k.box(Vector3(-.045,.04,.258),Vector3(.03,.05,.03),"ffffff",0)
	k.tube(Vector3(0,.4,.08),Vector3(0,.47,.1),.08,.07,O,0,8)
	k.tube(Vector3(0,.47,.1),Vector3(0,.8,.2),.062,.006,"ffe14a",9,8)
	for i in 2:
		k.bone=2+i
		k.tube(Vector3.ZERO,Vector3(0,-.24,0),.07,.06,M,0,8)
		k.tube(Vector3(0,-.2,0),Vector3(0,-.36,0),.085,.1,"3a2a4a",0,8)
		k.ball(Vector3(0,-.42,0),.092,C,0,8,6)
		if i==1:
			# 도깨비 방망이
			k.tube(Vector3(0,-.42,-.16),Vector3(0,-.42,.24),.035,.045,"7a4a3a",0,7)
			k.tube(Vector3(0,-.42,.22),Vector3(0,-.42,.72),.08,.14,"ff5fa8",0,9)
			for j in 10: k.ball(Vector3(cos(j*2.4)*.125,-.42+sin(j*2.4)*.125,.32+j*.038),.04,"ffe14a",9,6,4)
	for i in 2:
		k.bone=4+i
		k.tube(Vector3(0,.16,0),Vector3(0,-.12,0),.095,.07,M,0,8)
		k.ball(Vector3(0,-.18,.05),Vector3(.1,.08,.17),O,0,9,6)
	k.bone=6
	k.tube(Vector3.ZERO,Vector3(0,.12,-.32),.045,.04,"2a2f58",0,7)
	k.tube(Vector3(0,.12,-.32),Vector3(0,.4,-.5),.04,.04,"2a2f58",0,7)
	k.box(Vector3(0,.38,-.52),Vector3(.2,.15,.15),O,0)
	for s in [-1,1]: k.box(Vector3(s*.055,.52,-.52),Vector3(.03,.13,.03),"e8ecff",0)
	k.bone=7
	k.tube(Vector3(0,0,-.02),Vector3(0,.07,-.02),.2,.17,"ff5fa8",0,10)
	for s in [-1,1]: k.hexa([Vector3(s*.1-.06,.0,-.16),Vector3(s*.1+.06,.0,-.16),Vector3(s*.22+.09,.1,-.85),Vector3(s*.22-.09,.1,-.85),Vector3(s*.1-.06,.04,-.16),Vector3(s*.1+.06,.04,-.16),Vector3(s*.22+.09,.14,-.85),Vector3(s*.22-.09,.14,-.85)],"ff5fa8",0)
	return [Vector3(0,.82,0),Vector3(0,1.12,.02),Vector3(-.34,1.06,0),Vector3(.34,1.06,0),Vector3(-.13,.42,0),Vector3(.13,.42,0),Vector3(0,.7,-.18),Vector3(0,1.08,0)]

# 천둥깨비: 네온 날개와 북을 멘 큰 도깨비
# 뼈: 0 몸 1 머리 2 왼팔 3 오른팔 4 왼다리 5 오른다리 6 꼬리 7 왼날개 8 오른날개 9 북 고리
func make_pal3(k):
	var M="2f7fd8"
	var C="fff0d8"
	var O="ff7a3a"
	k.bone=0
	k.tube(Vector3(0,-.42,0),Vector3(0,.34,.03),.26,.5,M,0,12)
	k.ball(Vector3(0,.34,.02),Vector3(.55,.3,.36),M,0,12,8)
	k.ball(Vector3(0,.18,.17),Vector3(.32,.28,.25),"ffe14a",0,10,7)
	bolt_(k,Vector3(0,.18,.45),.46,"ffffff",.03)
	k.tube(Vector3(0,-.72,0),Vector3(0,-.32,0),.44,.3,O,0,12)
	for i in 7: k.hexa([Vector3(cos(i*.9)*.4-.07,-.74,sin(i*.9)*.4+.07),Vector3(cos(i*.9)*.4+.07,-.74,sin(i*.9)*.4+.07),Vector3(cos(i*.9)*.4+.07,-.74,sin(i*.9)*.4-.07),Vector3(cos(i*.9)*.4-.07,-.74,sin(i*.9)*.4-.07),Vector3(cos(i*.9)*.38-.03,-.45,sin(i*.9)*.38+.05),Vector3(cos(i*.9)*.38+.03,-.45,sin(i*.9)*.38+.05),Vector3(cos(i*.9)*.38+.03,-.45,sin(i*.9)*.38-.05),Vector3(cos(i*.9)*.38-.03,-.45,sin(i*.9)*.38-.05)],"3a2a4a",0)
	for s in [-1,1]:
		k.ball(Vector3(s*.6,.44,0),Vector3(.26,.22,.26),"ffe14a",0,10,7)
		k.tube(Vector3(s*.62,.6,0),Vector3(s*.78,.92,-.05),.08,.008,"ffffff",9,7)
	k.bone=1
	k.ball(Vector3(0,.2,0),Vector3(.31,.3,.3),M,0,13,9)
	k.ball(Vector3(0,.08,.12),Vector3(.21,.16,.2),C,0,10,7)
	for s in [-1,1]:
		eye(k,Vector3(s*.125,.2,.255),.08,"ff4a6a")
		k.hexa([Vector3(s*.11-.12,.27-s*.03,.3),Vector3(s*.11+.12,.27+s*.03,.26 if s>0 else .3),Vector3(s*.11+.12,.27+s*.03,.2),Vector3(s*.11-.12,.27-s*.03,.2),Vector3(s*.11-.12,.35-s*.05,.3),Vector3(s*.11+.12,.35+s*.05,.28),Vector3(s*.11+.12,.35+s*.05,.2),Vector3(s*.11-.12,.35-s*.05,.2)],"ffe14a",0)
		k.tube(Vector3(s*.25,.24,-.02),Vector3(s*.66,.56,-.22),.11,.012,M,0,8)
		k.box(Vector3(s*.07,.0,.3),Vector3(.045,.09,.04),"ffffff",0)
	for i in 7:
		var a=(i-3)*.42
		k.tube(Vector3(sin(a)*.2,.3,-.16),Vector3(sin(a)*.62,.42+cos(a)*.5,-.62),.12,.008,"ffe14a" if i%2 else "17305a",9 if i%2 else 0,7)
	k.tube(Vector3(0,.46,.12),Vector3(0,.56,.16),.11,.095,O,0,9)
	k.tube(Vector3(0,.56,.16),Vector3(0,1.08,.34),.085,.006,"ffffff",9,9)
	for i in 2:
		k.bone=2+i
		k.tube(Vector3.ZERO,Vector3(0,-.4,0),.13,.12,M,0,9)
		k.tube(Vector3(0,-.36,0),Vector3(0,-.74,0),.15,.2,"3a2a4a",0,9)
		k.tube(Vector3(0,-.5,0),Vector3(0,-.56,0),.185,.19,"7ff4ff",9,9)
		k.ball(Vector3(0,-.84,0),.18,C,0,9,7)
		k.bone=4+i
		k.tube(Vector3(0,.3,0),Vector3(0,-.18,0),.18,.12,M,0,9)
		k.tube(Vector3(0,-.12,0),Vector3(0,-.42,0),.13,.16,"3a2a4a",0,9)
		k.ball(Vector3(0,-.48,.08),Vector3(.16,.12,.26),O,0,9,6)
	k.bone=6
	k.tube(Vector3.ZERO,Vector3(0,.1,-.5),.07,.06,"2a2f58",0,8)
	k.tube(Vector3(0,.1,-.5),Vector3(0,.55,-.85),.06,.06,"2a2f58",0,8)
	k.box(Vector3(0,.52,-.88),Vector3(.32,.24,.24),O,0)
	for s in [-1,1]: k.box(Vector3(s*.09,.74,-.88),Vector3(.05,.22,.05),"7ff4ff",9)
	for i in 2:
		k.bone=7+i
		var s=-1. if i==0 else 1.
		for j in 4:
			var a=.95-j*.42
			var e=Vector3(s*cos(a)*(1.75-j*.2),sin(a)*(1.75-j*.2),-.25-j*.05)
			var m=Vector3(s*cos(a-.2)*(.9-j*.08),sin(a-.2)*(.9-j*.08)-.08,-.12)
			k.tube(Vector3(s*.05,0,0),e*.52+Vector3(0,.06,0),.075,.06,"7ff4ff",9,6)
			k.tube(e*.52+Vector3(0,.06,0),e,.09,.01,["7ff4ff","ffffff","ff5fa8","ffe14a"][j],9,6)
			k.ink=.8
			k.begin()
			var co=k.c("9ae8ff" if j%2 else "6fc8ff",0)
			var o=Vector3(s*.05,0,0)
			if s>0:
				k.tri(o,m,e,co)
				k.tri(o,e,m,co)
			else:
				k.tri(o,e,m,co)
				k.tri(o,m,e,co)
			k.done()
			k.ink=1.5
	k.bone=9
	for i in 7:
		var a=PI*i/6.
		var o=Vector3(cos(a)*1.02,sin(a)*1.02,0)
		k.tube(o+Vector3(0,0,-.09),o+Vector3(0,0,.09),.17,.17,"e8433a",0,10)
		k.ink=0.
		k.tube(o+Vector3(0,0,.09),o+Vector3(0,0,.1),.13,.13,"fff4dc",0,10)
		k.ink=1.5
	return [Vector3(0,1.5,0),Vector3(0,2.,.04),Vector3(-.66,1.9,0),Vector3(.66,1.9,0),Vector3(-.22,.6,0),Vector3(.22,.6,0),Vector3(0,1.2,-.24),Vector3(-.2,1.86,-.3),Vector3(.2,1.86,-.3),Vector3(0,1.7,-.36)]

# 먹통이: 깨진 화면 얼굴을 한 먹물 덩어리. 뼈: 0 몸 1 얼굴 2 왼손 3 오른손
func make_blob(k):
	var D="4a2f8a"
	k.bone=0
	k.ball(Vector3(0,.42,0),Vector3(.6,.5,.56),D,0,12,8,.07,1)
	k.ball(Vector3(0,.12,0),Vector3(.74,.2,.7),"33206a",0,12,6,.12,2)
	for q in [[-.3,.8,-.1,-.44,1.18,-.18],[.26,.84,-.05,.36,1.3,-.1],[0,.88,-.16,-.05,1.12,-.3]]: k.tube(Vector3(q[0],q[1],q[2]),Vector3(q[3],q[4],q[5]),.12,.02,D,0,7)
	k.bone=1
	k.box(Vector3(0,-.24,-.03),Vector3(.74,.5,.1),"1c1430",0)
	k.box(Vector3(0,-.19,.03),Vector3(.62,.4,.06),"ff4a9a",9)
	k.ink=0.
	for s in [-1,1]: k.hexa([Vector3(s*.15-.1,-.02-s*.03,.1),Vector3(s*.15+.1,-.02+s*.03,.1),Vector3(s*.15+.1,-.02+s*.03,.06),Vector3(s*.15-.1,-.02-s*.03,.06),Vector3(s*.15-.1,.12-s*.05,.1),Vector3(s*.15+.1,.12+s*.05,.1),Vector3(s*.15+.1,.12+s*.05,.06),Vector3(s*.15-.1,.12-s*.05,.06)],"1c1430",0)
	for i in 5: k.box(Vector3(-.2+i*.1,-.14+.035*(i%2),.095),Vector3(.075,.05,.02),"ffffff",0)
	k.ink=1.5
	for i in 2:
		k.bone=2+i
		k.ball(Vector3.ZERO,Vector3(.17,.15,.17),D,0,8,6)
		for j in 3: k.tube(Vector3(-.09+j*.09,-.02,.1),Vector3(-.12+j*.12,-.08,.27),.045,.008,"e8dcff",0,6)
	return [Vector3.ZERO,Vector3(0,.55,.5),Vector3(-.66,.42,.2),Vector3(.66,.42,.2)]

# 삐딱새: 끊어진 안테나 새. 뼈: 0 몸 1 왼날개 2 오른날개
func make_bird(k):
	var D="7a3a9a"
	k.bone=0
	k.ball(Vector3.ZERO,Vector3(.32,.3,.42),D,0,11,8)
	k.ball(Vector3(0,.18,.34),Vector3(.25,.23,.24),D,0,10,7)
	k.tube(Vector3(0,.14,.52),Vector3(0,.04,.95),.11,.01,"ffb03a",0,7)
	for s in [-1,1]:
		k.ink=0.
		k.ball(Vector3(s*.13,.24,.5),Vector3(.085,.07,.06),"ffe14a",9,8,6)
		k.ball(Vector3(s*.12,.235,.555),Vector3(.03,.045,.02),"1c1430",0,6,4)
		k.ink=1.5
		k.tube(Vector3(s*.1,.36,.3),Vector3(s*.32,.82,.12),.03,.025,"c8c8d8",0,5)
		k.ball(Vector3(s*.32,.84,.12),.065,"ff4a6a",9,7,5)
	for i in 3: k.tube(Vector3((i-1)*.1,0,-.36),Vector3((i-1)*.34,.1,-.95),.09,.015,"3a2060",0,6)
	for i in 2:
		k.bone=1+i
		var s=-1. if i==0 else 1.
		for j in 4: k.tube(Vector3(s*j*.16,0,.02-j*.03),Vector3(s*(.55+j*.22),.04,-.5+j*.09),.11,.015,["5a2a8a","ff4a9a"][j%2],0,6)
		k.tube(Vector3.ZERO,Vector3(s*.95,.12,.0),.09,.03,D,0,7)
	return [Vector3.ZERO,Vector3(-.26,.08,0),Vector3(.26,.08,0)]

# 고철게: 버려진 손수레와 안전 고깔을 뒤집어쓴 게. 뼈: 0 몸 1 왼집게 2 오른집게 3 다리 앞 4 다리 뒤
func make_crab(k):
	k.bone=0
	k.ball(Vector3(0,.72,0),Vector3(.95,.42,.72),"8a4a5a",0,12,7)
	k.box(Vector3(0,.95,-.1),Vector3(1.5,.34,1.),"9aa0b8",0)
	k.box(Vector3(0,1.2,-.1),Vector3(1.62,.09,1.12),"c8ccdc",0)
	k.tube(Vector3(.3,1.28,-.2),Vector3(.3,2.02,-.2),.36,.06,"ff6a2a",0,10)
	k.tube(Vector3(.3,1.55,-.2),Vector3(.3,1.74,-.2),.255,.185,"ffffff",0,10)
	k.box(Vector3(-.42,1.28,-.1),Vector3(.5,.42,.5),"b8925a",5)
	for s in [-1,1]:
		k.tube(Vector3(s*.3,1.,.55),Vector3(s*.36,1.42,.72),.05,.045,"8a4a5a",0,6)
		k.ball(Vector3(s*.36,1.46,.74),.15,"ffffff",0,9,6)
		k.ink=0.
		k.ball(Vector3(s*.35,1.45,.86),Vector3(.07,.09,.05),"ff2a5a",9,7,5)
		k.ink=1.5
	for i in 6: k.box(Vector3(-.28+i*.112,.5+.04*(i%2),.68),Vector3(.09,.1,.07),"ffffff",0)
	for i in 2:
		k.bone=1+i
		k.tube(Vector3(0,0,-.3),Vector3(0,.1,.1),.12,.15,"8a4a5a",0,7)
		k.ball(Vector3(0,.12,.3),Vector3(.28,.24,.32),"e8483a",0,9,7)
		k.tube(Vector3(-.1,.18,.45),Vector3(.02,.26,.95),.14,.02,"e8483a",0,7)
		k.tube(Vector3(.12,.02,.45),Vector3(.04,.1,.86),.1,.02,"ffb03a",0,7)
	for i in 2:
		k.bone=3+i
		for s in [-1,1]:
			var z=.28 if i==0 else -.32
			k.tube(Vector3(s*.7,.6,z),Vector3(s*1.2,.72,z*1.4),.08,.07,"8a4a5a",0,6)
			k.tube(Vector3(s*1.2,.72,z*1.4),Vector3(s*1.38,.0,z*1.7),.07,.015,"e8483a",0,6)
	return [Vector3.ZERO,Vector3(-.85,.7,.6),Vector3(.85,.7,.6),Vector3.ZERO,Vector3.ZERO]

# 먹통대왕: 꺼진 전광판을 두른 큰 먹물. 뼈: 0 몸 1 얼굴 2 왼손 3 오른손 4 왕관
func make_boss(k):
	var D="3a2478"
	k.bone=0
	k.ball(Vector3(0,1.7,0),Vector3(1.7,1.75,1.45),D,0,16,11,.05,3)
	k.ball(Vector3(0,.4,0),Vector3(2.3,.6,2.1),"26165a",0,16,7,.13,5)
	for i in 6:
		var a=i*1.05+.5
		k.tube(Vector3(cos(a)*1.2,2.,sin(a)*1.),Vector3(cos(a)*2.1,3.1+.3*(i%3),sin(a)*1.7-.3),.26,.02,D,0,7)
	for i in 4: k.box(Vector3(-1.05+i*.7,.62-(i%2)*.14,1.5-absf(i-1.5)*.2),Vector3(.5,.34,.16),["ff5fa8","7ff4ff","ffe14a","8affb0"][i],9)
	k.bone=1
	k.box(Vector3(0,-.78,-.12),Vector3(2.5,1.62,.34),"1c1430",0)
	k.box(Vector3(0,-.62,.1),Vector3(2.2,1.32,.16),"ff3a6a",9)
	k.ink=0.
	for s in [-1,1]:
		k.hexa([Vector3(s*.52-.34,-.06-s*.12,.32),Vector3(s*.52+.34,-.06+s*.12,.32),Vector3(s*.52+.34,-.06+s*.12,.2),Vector3(s*.52-.34,-.06-s*.12,.2),Vector3(s*.52-.34,.36-s*.2,.32),Vector3(s*.52+.34,.36+s*.2,.32),Vector3(s*.52+.34,.36+s*.2,.2),Vector3(s*.52-.34,.36-s*.2,.2)],"1c1430",0)
		k.box(Vector3(s*.5,.0,.3),Vector3(.16,.16,.06),"ffe14a",9)
	k.box(Vector3(0,-.52,.26),Vector3(1.5,.32,.06),"1c1430",0)
	for i in 7: k.box(Vector3(-.6+i*.2,-.5+.12*(i%2),.31),Vector3(.15,.16,.04),"ffffff",0)
	k.ink=1.5
	for i in 2:
		k.bone=2+i
		k.ball(Vector3.ZERO,Vector3(.62,.56,.62),D,0,11,8)
		for j in 3: k.tube(Vector3(-.32+j*.32,-.05,.36),Vector3(-.42+j*.42,-.3,.98),.16,.02,"e8dcff",0,7)
	k.bone=4
	k.tube(Vector3.ZERO,Vector3(0,.3,0),.72,.78,"ffc83a",0,12)
	for i in 6: k.tube(Vector3(cos(i*1.047)*.66,.26,sin(i*1.047)*.66),Vector3(cos(i*1.047)*.82,.86,sin(i*1.047)*.82),.17,.01,"ffc83a",0,6)
	return [Vector3.ZERO,Vector3(0,2.05,1.36),Vector3(-2.1,1.35,.7),Vector3(2.1,1.35,.7),Vector3(0,3.3,-.05)]
