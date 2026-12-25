extends Node3D
# 사람 몸. 관절 자리 18개를 받아 토막을 놓는다. 앞은 +x, 발은 y 0.
# 동작은 art/moves.bin (Quaternius Universal Animation Library, CC0)에서 관절 자리만 가져온 것이다.
const Kit=preload("res://kit.gd")
enum {HIP,CHEST,HEAD,AL,FL,HL,AR,FR,HR,TL,SL,OL,TR,SR,OR,TAIL}
enum J {PELVIS,SPINE,NECK,HEAD,UL,LL,WL,UR,LR,WR,HL,KL,AL,BL,HR,KR,AR,BR}
static var clips={}
static var blob=PackedByteArray()
static var fps=20.
static var len_={}
var sk
var body
var scale_=1.
var big=1.

static func load_moves():
	if clips.size(): return
	var f=FileAccess.open("res://art/moves.bin",FileAccess.READ)
	var n=f.get_32()
	var h=JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	blob=f.get_buffer(f.get_length()-4-n)
	fps=h.fps
	for c in h.clips: clips[c.n]=c
	var j=clip("idle",0.)
	len_={"arm":j[4].distance_to(j[5]),"fore":j[5].distance_to(j[6]),"thigh":j[10].distance_to(j[11]),"shin":j[11].distance_to(j[12]),"spine":j[0].distance_to(j[2]),"shoulder":j[4].distance_to(j[7])*.5}

static func span(n): return (clips[n].f-1)/fps

static func clip(n,t):
	var c=clips[n]
	var last=int(c.f)-1
	var x=t*fps
	x=fposmod(x,last) if c.loop else clampf(x,0.,last)
	var i=int(x)
	var k=x-i
	var a=int(c.at)+i*108
	var b=int(c.at)+mini(i+1,last)*108
	var out=PackedVector3Array()
	out.resize(18)
	for q in 18:
		var o=q*6
		out[q]=Vector3(lerpf(blob.decode_s16(a+o),blob.decode_s16(b+o),k),lerpf(blob.decode_s16(a+o+2),blob.decode_s16(b+o+2),k),lerpf(blob.decode_s16(a+o+4),blob.decode_s16(b+o+4),k))/8000.
	return out

static func mix_(a,b,k):
	var o=PackedVector3Array()
	o.resize(a.size())
	for i in a.size(): o[i]=a[i].lerp(b[i],k)
	return o

# 옷차림: skin hair style top bottom shoe hat bag skirt face apron stripe big(머리 크기)
func dress(l,own=true):
	load_moves()
	var k=Kit.new()
	k.hard=false
	k.ink=1.25
	var skin=l.get("skin","ffc79c")
	var hair=l.get("hair","3a3048")
	var top=l.get("top","5fb8f0")
	var sleeve=l.get("sleeve",top)
	var pants=l.get("bottom","4a5688")
	var shoe=l.get("shoe","ffffff")
	var fat=l.get("fat",1.)
	big=l.get("big",1.)
	var L=len_
	k.bone=HIP
	k.ball(Vector3(0,.02,0),Vector3(.135*fat,.13,.165*fat),pants,0,10,6)
	if l.has("skirt"): k.tube(Vector3(0,-.3,0),Vector3(0,.1,0),.27*fat,.16*fat,l.skirt,0,11)
	k.bone=CHEST
	# 몸통: 허리에서 어깨까지
	var h=L.spine
	k.tube(Vector3(0,.03,0),Vector3(0,h*.55,0),.145*fat,.165*fat,top,0,10)
	k.tube(Vector3(0,h*.53,0),Vector3(0,h*.93,0),.165*fat,.115,top,0,10)
	for s in [-1,1]: k.ball(Vector3(0,h*.86,s*L.shoulder*.86),.082,sleeve,0,8,6)
	k.tube(Vector3(0,.0,0),Vector3(0,.09,0),.158*fat,.156*fat,l.get("hem",top),0,10)
	k.tube(Vector3(0,h*.9,0),Vector3(.02,h*1.12,0),.055,.05,skin,0,8)
	if l.has("hood"):
		k.ball(Vector3(-.085,h*.96,0),Vector3(.1,.085,.15),l.hood,0,9,6)
		for s in [-1,1]: k.tube(Vector3(.115,h*.86,s*.045),Vector3(.165,h*.62,s*.05),.011,.011,"ffffff",0,4)
	if l.has("mark"): k.box(Vector3(.155*fat,h*.38,0),Vector3(.03,.13,.2),l.mark,0)
	if l.has("apron"): k.hexa([Vector3(.12,-.2,.13),Vector3(.12,-.2,-.13),Vector3(.1,-.2,-.13),Vector3(.1,-.2,.13),Vector3(.185*fat,h*.7,.1),Vector3(.185*fat,h*.7,-.1),Vector3(.1,h*.7,-.1),Vector3(.1,h*.7,.1)],l.apron,0)
	if l.has("bag"):
		k.box(Vector3(-.22,.06,0),Vector3(.17,.36,.28),l.bag,0)
		k.box(Vector3(-.315,.1,0),Vector3(.05,.15,.2),Color(l.bag).lightened(.18),0)
		for s in [-1,1]: k.box(Vector3(.1,h*.4,s*.1),Vector3(.17,.2,.04),l.bag,0)
	if l.has("phones"):
		for s in [-1,1]: k.tube(Vector3(.03,h*1.,s*.09),Vector3(.03,h*1.,s*.135),.062,.062,l.phones,0,9)
	k.bone=HEAD
	head(k,l,skin,hair)
	for s in 2:
		k.bone=[AL,AR][s]
		k.tube(Vector3.ZERO,Vector3(0,L.arm,0),.066,.06,sleeve,0,8)
		k.ball(Vector3(0,L.arm,0),.06,sleeve,0,8,5)
		k.bone=[FL,FR][s]
		var bare=l.get("short",false)
		k.tube(Vector3.ZERO,Vector3(0,L.fore*.9,0),.046 if bare else .06,.04 if bare else .066,skin if bare else sleeve,0,8)
		if not bare: k.tube(Vector3(0,L.fore*.82,0),Vector3(0,L.fore*.95,0),.058,.054,l.get("cuff",sleeve),0,8)
		k.bone=[HL,HR][s]
		k.ball(Vector3(0,.055,0),Vector3(.045,.07,.038),l.get("glove",skin),0,8,6)
		k.ball(Vector3(.045,.03,0),Vector3(.02,.035,.018),l.get("glove",skin),0,6,4)
		k.bone=[TL,TR][s]
		k.ball(Vector3.ZERO,.09*fat,pants,0,8,5)
		k.tube(Vector3.ZERO,Vector3(0,L.thigh,0),.092*fat,.074,skin if l.has("skirt") else pants,0,8)
		k.ball(Vector3(0,L.thigh,0),.073,skin if l.has("skirt") else pants,0,8,5)
		k.bone=[SL,SR][s]
		var bareleg=l.has("skirt") or l.get("shorts",false)
		k.tube(Vector3.ZERO,Vector3(0,L.shin*.93,0),.066 if bareleg else .075,.045 if bareleg else .078,skin if bareleg else pants,0,8)
		if not bareleg: k.tube(Vector3(0,L.shin*.84,0),Vector3(0,L.shin*.95,0),.07,.06,l.get("ankle",pants),0,8)
		else: k.tube(Vector3(0,L.shin*.72,0),Vector3(0,L.shin*.97,0),.052,.05,l.get("sock","ffffff"),0,8)
		k.bone=[OL,OR][s]
		k.ball(Vector3(.055,-.018,0),Vector3(.135,.066,.062),shoe,0,10,6)
		k.box(Vector3(.055,-.085,0),Vector3(.265,.035,.12),l.get("sole","ffffff"),0)
		k.tube(Vector3(-.01,.0,0),Vector3(-.01,.07,0),.062,.058,shoe,0,8)
		if l.has("shoe2"): k.box(Vector3(.05,-.03,0),Vector3(.09,.045,.128),l.shoe2,0)
	sk=k.puppet(16,own)
	body=sk.get_meta("body")
	add_child(sk)
	return self

func head(k,l,skin,hair):
	# 큼직한 만화 머리. 얼굴은 +x 쪽에 그림으로.
	var b=big
	var o=Vector3(.02,.13,0)*b
	var r=Vector3(.165,.178,.168)*b
	k.begin()
	var co=k.c(skin,17)
	var nu=14
	var nv=10
	var pt=func(i,j):
		var a=TAU*(i%nu)/nu
		var t=PI*j/nv
		var q=Vector3(cos(a)*sin(t),cos(t),sin(a)*sin(t))
		if q.y<0.: q.z*=1.+q.y*.22   # 턱을 갸름하게
		return q
	for i in nu:
		for j in nv:
			var q=[pt.call(i,j),pt.call(i+1,j),pt.call(i+1,j+1),pt.call(i,j+1)]
			var v=[]
			var u=[]
			var e=[]
			for m in q:
				v.append(o+m*r)
				u.append(Vector2(.5+m.z*.56,.5-m.y*.56))
				e.append(Vector2(l.get("face",4),m.x))
			if j>0: k.tri(v[0],v[1],v[2],co,u[0],u[1],u[2],q[0],q[1],q[2],e[0],e[1],e[2])
			if j<nv-1: k.tri(v[0],v[2],v[3],co,u[0],u[2],u[3],q[0],q[2],q[3],e[0],e[2],e[3])
	k.done()
	for s in [-1,1]: k.ball(o+Vector3(-.005,-.015,s*.168)*b,Vector3(.03,.045,.022)*b,skin,0,7,5)
	var cap=func(x,y): k.ball(o+Vector3(x,y,0)*b,Vector3(.172,.168,.183)*b,hair,0,12,7)
	var spike=func(q,w=.06): k.tube(o+Vector3(q[0],q[1],q[2])*b,o+Vector3(q[3],q[4],q[5])*b,w*b,.004,hair,0,6)
	match l.get("style","short"):
		"spiky":
			cap.call(-.035,.045)
			for q in [[.1,.13,0.,.26,.22,.02],[.1,.12,.08,.24,.13,.15],[.1,.12,-.08,.25,.14,-.13],[.03,.17,.05,.1,.36,.1],[.02,.17,-.05,.06,.38,-.08],[-.07,.17,.02,-.12,.37,.02],[-.09,.13,.1,-.2,.29,.19],[-.09,.13,-.1,-.2,.29,-.19],[-.14,.06,.07,-.33,.15,.12],[-.14,.06,-.07,-.33,.15,-.12],[-.05,.08,.14,-.08,.16,.3],[-.05,.08,-.14,-.08,.16,-.3],[-.14,-.03,.08,-.27,-.06,.15],[-.14,-.03,-.08,-.27,-.06,-.15],[-.15,0.,0.,-.33,0.,0.]]: spike.call(q,.07)
			for q in [[.12,.1,.03,.19,-.005,.04],[.12,.1,-.05,.19,.0,-.065],[.08,.08,.13,.1,-.06,.17],[.08,.08,-.13,.1,-.06,-.17]]: spike.call(q,.045)
		"long":
			cap.call(-.03,.035)
			k.ball(o+Vector3(-.09,-.12,0)*b,Vector3(.1,.24,.16)*b,hair,0,10,7)
			for q in [[.11,.1,.04,.17,-.0,.08],[.11,.1,-.05,.17,.01,-.09],[.06,.06,.14,.09,-.16,.16],[.06,.06,-.14,.09,-.16,-.16]]: spike.call(q,.045)
		"tail":
			cap.call(-.03,.035)
			k.ball(o+Vector3(-.2,.1,0)*b,.045*b,"ff5fa8",0,7,5)
			k.tube(o+Vector3(-.21,.1,0)*b,o+Vector3(-.33,-.18,0)*b,.065*b,.02*b,hair,0,7)
			for q in [[.11,.1,.04,.17,.0,.08],[.11,.1,-.05,.17,.01,-.09],[.06,.06,.14,.08,-.1,.17],[.06,.06,-.14,.08,-.1,-.17]]: spike.call(q,.045)
		"perm":
			for i in 13:
				var a=i*2.4
				var y=.16-.012*i
				k.ball(o+Vector3(-.05+cos(a)*(.05+.009*i),y,sin(a)*(.05+.01*i))*b,.075*b,hair,0,7,5)
		"bald":
			for s in [-1,1]: k.ball(o+Vector3(-.06,-.01,s*.13)*b,Vector3(.09,.07,.05)*b,hair,0,7,5)
		"bob":
			cap.call(-.025,.04)
			for s in [-1,1]: k.ball(o+Vector3(-.02,-.06,s*.13)*b,Vector3(.11,.13,.055)*b,hair,0,8,6)
			k.ball(o+Vector3(-.12,-.05,0)*b,Vector3(.07,.14,.14)*b,hair,0,8,6)
			k.box(o+Vector3(.125,.055,0)*b,Vector3(.06,.06,.22)*b,hair,0)
		_:
			cap.call(-.03,.04)
			for q in [[.11,.11,.05,.18,.04,.09],[.11,.12,-.03,.19,.05,-.03],[.09,.1,-.1,.15,.02,-.15],[.05,.05,.15,.06,-.06,.17],[.05,.05,-.15,.06,-.06,-.17]]: spike.call(q,.05)
	if l.has("cap"):
		k.ball(o+Vector3(-.02,.07,0)*b,Vector3(.19,.155,.198)*b,l.cap,0,12,6)
		k.box(o+Vector3(.2,.055,0)*b,Vector3(.17,.025,.2)*b,Color(l.cap).darkened(.15),0)
	if l.has("helmet"):
		k.ball(o+Vector3(-.01,.045,0)*b,Vector3(.205,.19,.21)*b,l.helmet,0,12,7)
		k.box(o+Vector3(.155,.03,0)*b,Vector3(.09,.05,.27)*b,"8fe0ff",0)
	if l.has("glasses"):
		for s in [-1,1]: k.box(o+Vector3(.168,-.022,s*.062)*b,Vector3(.02,.06,.085)*b,l.glasses,0)

func seat(b,a,y,x):
	# a에 놓고 +y를 y로, +x를 x 가까이 맞춘다.
	y=y.normalized()
	x=(x-y*x.dot(y))
	x=x.normalized() if x.length()>.001 else (Vector3.UP if absf(y.y)<.9 else Vector3.RIGHT)
	var z=x.cross(y)
	sk.set_bone_pose_position(b,a)
	sk.set_bone_pose_rotation(b,Quaternion(Basis(x,y,z)))

func apply(j):
	var up=(j[J.NECK]-j[J.PELVIS])
	var hside=(j[J.HR]-j[J.HL]).normalized()
	var cside=(j[J.UR]-j[J.UL]).normalized()
	var hf=Vector3.UP.cross(hside)
	seat(HIP,j[J.PELVIS],up.lerp(Vector3.UP*up.length(),.5),up.cross(hside))
	seat(CHEST,j[J.PELVIS],up,up.cross(cside))
	var hy=(j[J.HEAD]-j[J.NECK]).normalized().lerp(Vector3.UP,.35)
	seat(HEAD,j[J.HEAD]-hy*.02,hy,look if look!=null else up.cross(cside).lerp(hf,.4))
	for s in 2:
		var u=j[[J.UL,J.UR][s]]
		var e=j[[J.LL,J.LR][s]]
		var w=j[[J.WL,J.WR][s]]
		var f=(up.cross(cside)).normalized()
		seat([AL,AR][s],u,e-u,f)
		seat([FL,FR][s],e,w-e,f)
		seat([HL,HR][s],w,w-e,f)
		var h=j[[J.HL,J.HR][s]]
		var n=j[[J.KL,J.KR][s]]
		var a=j[[J.AL,J.AR][s]]
		var b=j[[J.BL,J.BR][s]]
		seat([TL,TR][s],h,n-h,hf)
		seat([SL,SR][s],n,a-n,hf)
		var fd=b-a
		fd.y*=.6
		var fy=Vector3.UP
		if fd.length()>.01:
			fd=fd.normalized()
			fy=(Vector3.UP-fd*fd.y).normalized()
		seat([OL,OR][s],a,fy,fd)
var look=null

func shade(name_,v):
	for i in body.mesh.get_surface_count():
		var m=body.get_surface_override_material(i)
		if m!=null and i==0: m.set_shader_parameter(name_,v)
