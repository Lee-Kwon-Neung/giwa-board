extends Node3D
# 사람 몸. 관절 자리 18개를 받아 매끈한 몸(cast.gd)의 뼈를 놓는다. 앞은 +x, 발은 y 0.
# 동작은 art/moves.bin (Quaternius Universal Animation Library, CC0)에서 관절 자리만 가져온 것이다.
const Kit=preload("res://kit.gd")
const Cast=preload("res://cast.gd")
enum {HIP,CHEST,HEAD,AL,FL,HL,AR,FR,HR,TL,SL,OL,TR,SR,OR,SWING,COAT}
const BIND=[Vector3(0.0, 0.74, 0.0), Vector3(0.0, 0.935, 0.0), Vector3(0.0, 1.13, 0.0), Vector3(0.0, 1.17, 0.0), Vector3(0.0, 1.085, -0.15), Vector3(0.0, 0.9536, -0.3448), Vector3(0.0, 0.8305, -0.5272), Vector3(0.0, 1.085, 0.15), Vector3(0.0, 0.9536, 0.3448), Vector3(0.0, 0.8305, 0.5272), Vector3(0.0, 0.71, -0.085), Vector3(0.012, 0.4, -0.112), Vector3(0.0, 0.1, -0.128), Vector3(0.13, 0.04, -0.128), Vector3(0.0, 0.71, 0.085), Vector3(0.012, 0.4, 0.112), Vector3(0.0, 0.1, 0.128), Vector3(0.13, 0.04, 0.128)]   # 몸을 구울 때의 관절 자리. tools/cast/frame.py와 같다
enum J {PELVIS,SPINE,NECK,HEAD,UL,LL,WL,UR,LR,WR,HL,KL,AL,BL,HR,KR,AR,BR}
static var clips={}
static var blob=PackedByteArray()
static var fps=20.
static var len_={}
var sk
var body

static func load_moves():
	if clips.size(): return
	var f=FileAccess.open("res://art/moves.bin",FileAccess.READ)
	var n=f.get_32()
	var h=JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	blob=f.get_buffer(f.get_length()-4-n)
	fps=h.fps
	for c in h.clips: clips[c.n]=c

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

# 자료의 관절을 이 몸의 길이로 옮긴다. 방향은 그대로 두고 길이만 바꾼다.
const LINKS=[[J.NECK,J.PELVIS],[J.HEAD,J.NECK],[J.UL,J.NECK],[J.LL,J.UL],[J.WL,J.LL],[J.UR,J.NECK],[J.LR,J.UR],[J.WR,J.LR],[J.HL,J.PELVIS],[J.KL,J.HL],[J.AL,J.KL],[J.BL,J.AL],[J.HR,J.PELVIS],[J.KR,J.HR],[J.AR,J.KR],[J.BR,J.AR]]
static func fit(c,sit=false,leg=1.):
	var B=BIND
	var o=PackedVector3Array()
	o.resize(18)
	o[0]=c[0]
	for l in LINKS: o[l[0]]=o[l[1]]+(c[l[0]]-c[l[1]]).normalized()*B[l[0]].distance_to(B[l[1]])*(leg if l[0] in [J.KL,J.AL,J.KR,J.AR] else 1.)
	o[J.SPINE]=(o[J.PELVIS]+o[J.NECK])*.5
	if not sit:
		var up=B[J.AL].y+minf(c[J.AL].y,c[J.AR].y)-ankle-minf(o[J.AL].y,o[J.AR].y)
		for i in 18: o[i].y+=up
	return o
static var ankle=.1
const LEG=1.10      # 주인공은 다리가 길다
var big={}          # 뼈마다 키우는 정도: 머리, 손, 발은 크게

# 옷차림: skin hair style wear(jacket shirt tshirt coat) top sleeve bottom legs(pants slacks shorts skirt) shoe ...
func dress(l):
	who=l.get("id","sol")
	hero_=who=="sol"
	load_moves()
	var B=BIND
	len_={"arm":B[4].distance_to(B[5]),"fore":B[5].distance_to(B[6]),"thigh":B[10].distance_to(B[11]),"shin":B[11].distance_to(B[12]),"spine":B[0].distance_to(B[2]),"shoulder":B[4].distance_to(B[7])*.5}
	var idle=clip("idle",0.)
	ankle=minf(idle[J.AL].y,idle[J.AR].y)
	return finish()
var who="sol"

func finish():
	var B=BIND
	if rests.is_empty():
		# 구울 때의 자세를 한 번 입혀서 뼈의 제자리를 얻는다.
		sk=Skeleton3D.new()
		for i in 17: sk.add_bone("b%d"%i)
		apply(PackedVector3Array(B))
		for i in 17: rests.append(Transform3D(Basis(sk.get_bone_pose_rotation(i)),sk.get_bone_pose_position(i)))
		sk.free()
	sk=Cast.puppet(who,rests)
	body=sk.get_meta("body")
	keys=range(body.mesh.get_blend_shape_count()).map(func(i): return String(body.mesh.get_blend_shape_name(i)))
	add_child(sk)
	if hero_: big={HIP:Vector3.ONE}   # 뼈 길이만 늘인다. 굵기는 몸에 이미 들어 있다.
	apply(PackedVector3Array(B))
	return self
var hero_=false
static var rests=[]
var sway=Vector3.ZERO      # 머리카락과 옷자락이 쏠리는 방향

func seat(b,a,y,x,long=1.):
	# a에 놓고 +y를 y로, +x를 x 가까이 맞춘다.
	y=y.normalized()
	x=(x-y*x.dot(y))
	x=x.normalized() if x.length()>.001 else (Vector3.UP if absf(y.y)<.9 else Vector3.RIGHT)
	var z=x.cross(y)
	sk.set_bone_pose_position(b,a)
	sk.set_bone_pose_rotation(b,Quaternion(Basis(x,y,z).orthonormalized()))
	if big.size(): sk.set_bone_pose_scale(b,big.get(b,Vector3.ONE)*Vector3(1.,clampf(long,.9,1.6),1.))

func apply(j):
	var up=(j[J.NECK]-j[J.PELVIS])
	var hside=(j[J.HR]-j[J.HL]).normalized()
	var cside=(j[J.UR]-j[J.UL]).normalized()
	var hf=Vector3.UP.cross(hside)
	seat(HIP,j[J.PELVIS],up.lerp(Vector3.UP*up.length(),.5),up.cross(hside))
	seat(CHEST,j[J.PELVIS],up,up.cross(cside))
	var hy=(j[J.HEAD]-j[J.NECK]).normalized().lerp(Vector3.UP,.35)
	var hx=look if look!=null else up.cross(cside).lerp(hf,.4)
	seat(HEAD,j[J.HEAD],hy,hx)
	# 머리끝은 머리보다 늦게 따라온다.
	seat(SWING,j[J.HEAD],hy+sway,hx+sway*.35)
	seat(COAT,j[J.PELVIS],up,up.cross(hside))
	for s in 2:
		var u=j[[J.UL,J.UR][s]]
		var e=j[[J.LL,J.LR][s]]
		var w=j[[J.WL,J.WR][s]]
		var f=(up.cross(cside)).normalized()
		seat([AL,AR][s],u,e-u,f,u.distance_to(e)/len_.arm)
		seat([FL,FR][s],e,w-e,f,e.distance_to(w)/len_.fore)
		seat([HL,HR][s],w,w-e,f)
		var h=j[[J.HL,J.HR][s]]
		var n=j[[J.KL,J.KR][s]]
		var a=j[[J.AL,J.AR][s]]
		var b=j[[J.BL,J.BR][s]]
		seat([TL,TR][s],h,n-h,hf,h.distance_to(n)/len_.thigh)
		seat([SL,SR][s],n,a-n,hf,n.distance_to(a)/len_.shin)
		var fd=b-a
		fd.y*=.6
		var fy=Vector3.UP
		if fd.length()>.01:
			fd=fd.normalized()
			fy=(Vector3.UP-fd*fd.y).normalized()
		seat([OL,OR][s],a,fy,fd)
var look=null

# 표정: 눈매와 입 번호를 얼굴이 실제로 움직이는 이름과 세기로 옮긴다.
const EYES=[{},{"Blink":1.},{"EyeAngry":.8,"BrowAngry":1.},{"EyeJoy":1.,"BrowJoy":.7},{"EyeAngry":.6,"BrowAngry":.8,"Blink":.12},{"EyeWide":1.,"BrowUp":1.},{"Blink":.72,"BrowSad":1.},{"BrowAngry":.45,"BrowUp":.25},{"BrowAngry":.6,"EyeAngry":.35},{"EyeWide":.55,"BrowUp":.8},{"EyeWide":1.,"BrowSad":.6}]
const LIPS=[{"Grin":.35},{"I":.55},{"Joy":.7,"A":.45},{"Joy":1.},{"Growl":1.},{"O":.9},{"Growl":.55,"Sad":.6},{"Grin":1.},{"Grin":.15},{"A":.8}]
var act={}
func face(_cam,cell,mouth,gaze,iris=0.):
	if not hero_: return
	var want={}
	for d in [EYES[clampi(cell,0,10)],LIPS[clampi(mouth,0,9)]]: for k in d: want[k]=want.get(k,0.)+d[k]
	if iris>0.: want["EyeWide"]=1.
	want["LookX"]=gaze.x
	want["LookY"]=-gaze.y
	var eyes_shut=maxf(want.get("Blink",0.),want.get("EyeJoy",0.))
	if eyes_shut>.9: want["EyeWide"]=0.
	for i in keys.size():
		var n=keys[i]
		if n.begins_with("Fist"): continue
		var v=want.get(n,0.)
		# 셀 애니메이션처럼 두어 장 만에 바뀐다. 눈은 더 빠르다.
		var now=act.get(n,0.)
		now=v if absf(v-now)<.04 else lerpf(now,v,.75 if n in ["Blink","EyeJoy"] else .5)
		if act.get(n,-9.)!=now: body.set_blend_shape_value(i,now)
		act[n]=now
var keys=[]
func hand(i,v):
	var n=["FistL","FistR"][i]
	if keys.has(n): body.set_blend_shape_value(keys.find(n),v)

func shade(name_,v): Cast.shade(body,name_,v)

# 동네 사람: 가끔 눈을 깜빡이고, 반가우면 웃는다.
func mood(blink,joy):
	for q in [["Blink",blink],["Joy",joy]]:
		if act.get(q[0],0.)==q[1]: continue
		act[q[0]]=q[1]
		var i=keys.find(q[0])
		if i>=0: body.set_blend_shape_value(i,q[1])
