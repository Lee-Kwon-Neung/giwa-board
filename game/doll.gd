extends Node3D
# 사람 몸. 관절 자리 18개를 받아 매끈한 몸(shapes.gd)의 뼈를 놓는다. 앞은 +x, 발은 y 0.
# 동작은 art/moves.bin (Quaternius Universal Animation Library, CC0)에서 관절 자리만 가져온 것이다.
const Kit=preload("res://kit.gd")
const Shapes=preload("res://shapes.gd")
enum {HIP,CHEST,HEAD,AL,FL,HL,AR,FR,HR,TL,SL,OL,TR,SR,OR,SWING,COAT}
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
	var B=Shapes.bind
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
func dress(l,own=true,low=true):
	hero_=l.get("wear","")=="hero"
	load_moves()
	Shapes.open()
	var B=Shapes.bind
	len_={"arm":B[4].distance_to(B[5]),"fore":B[5].distance_to(B[6]),"thigh":B[10].distance_to(B[11]),"shin":B[11].distance_to(B[12]),"spine":B[0].distance_to(B[2]),"shoulder":B[4].distance_to(B[7])*.5}
	var idle=clip("idle",0.)
	ankle=minf(idle[J.AL].y,idle[J.AR].y)
	var k=Shapes.new()
	var z="_lo" if low else ""
	var skin=l.get("skin","ffc79c")
	var face=int(l.get("face",4))
	k.add("head"+z,skin,18 if l.has("lively") else 17,1.,face)
	if not hero_: k.add("hair_"+("under" if l.has("cap") or l.has("helmet") else l.get("style","short"))+z,l.get("hair","3a3048"),10)
	k.add("hand"+z,skin,0,.8)
	if l.has("glove"): k.add("glove"+z,l.glove,0,.6)
	var top=l.get("top","5fb8f0")
	match l.get("wear","shirt"):
		"hero":
			# 솔이의 옷 한 벌
			for q in [["hjacket",top],["hcollar",l.trim],["htrim",l.trim],["hbolt",l.trim],["tee",l.tee],["hscarf",l.scarf],["harms",skin],["hglove",l.trim],["hplate",top],["hlegs",skin],["hbaggy",pants_(l)],["hshoe",l.shoe],["htoe","ffffff"],["hsole","ffffff"]]: k.add(q[0],q[1],30 if q[0] in ["harms","hlegs"] else 29,.24 if q[0] in ["htrim","hbolt","hstripe","hplate","htoe","tee","hsole"] else .8)
		"jacket":
			k.add("jacket"+z,top)
			k.add("tee"+z,l.get("tee","ffffff"))
			k.add("hood"+z,l.get("hood",top))
			k.add("hem"+z,l.get("hem",top),0,.7)
			k.add("cuff"+z,l.get("hem",top),0,.7)
		"tshirt":
			k.add("tshirt"+z,top)
			k.add("arms"+z,skin,0,.8)
		"coat":
			k.add("coat"+z,top)
			k.add("tee"+z,l.get("tee","ffffff"))
		_:
			k.add("shirt"+z,top)
			if l.has("hood"): k.add("hood"+z,l.hood)
	var pants=l.get("bottom","4a5688")
	var kind=l.get("legs","slacks")
	if l.get("wear","")=="hero":
		k.studio("sol")
		k.cheeks()
		k.turntable(0)
		return finish(k,own)
	if kind in ["shorts","skirt"]:
		k.add("legs"+z,skin,0,.8)
		k.add("sock"+z,l.get("sock","ffffff"),0,.7)
	k.add(kind+(z if kind!="cargo" else ""),pants)
	if kind=="cargo": k.add("pocket",l.get("pocket",pants),0,.8)
	if kind in ["pants","cargo"]: k.add("cuffleg"+z,l.get("ankle",pants),0,.7)
	k.add("shoe"+z,l.get("shoe","ffffff"))
	k.add("sole"+z,l.get("sole","ffffff"),0,.8)
	if l.has("shoe2"): k.add("trim"+z,l.shoe2,0,.5)
	for q in ["apron","bag","cap","helmet","glasses"]:
		if l.has(q): k.add(q+z,l[q],0,1. if q!="glasses" else .4)
	if l.has("helmet"): k.add("visor"+z,"8fe0ff",9,.6)
	if l.has("phones"):
		k.add("phones",l.phones,0,.7)
		k.add("phonelight","7ff4ff",9,.3)
	if l.has("streak"): k.add("streak",l.streak,10,.8)
	if l.has("mp3"):
		k.add("mp3",l.mp3,0,.5)
		k.add("mp3face","9affb0",9,.2)
		k.add("band",l.band,0,.5)
	if l.has("neon"):
		k.add("neon",l.neon,9,.45)
		k.add("emblem",l.get("emblem","ffe14a"),9,.6)
	return finish(k,own)

static func pants_(l): return l.get("bottom","262d52")

func finish(k,own):
	var B=Shapes.bind
	if rests.is_empty():
		# 구울 때의 자세를 한 번 입혀서 뼈의 제자리를 얻는다.
		sk=Skeleton3D.new()
		for i in 17: sk.add_bone("b%d"%i)
		apply(PackedVector3Array(B))
		for i in 17: rests.append(Transform3D(Basis(sk.get_bone_pose_rotation(i)),sk.get_bone_pose_position(i)))
		sk.free()
	sk=k.puppet(rests,own)
	body=sk.get_meta("body")
	add_child(sk)
	if hero_:
		var v=Vector3.ONE
		big={HEAD:v*1.15,SWING:v*1.15,HL:v*1.24,HR:v*1.24,OL:Vector3(1.16,1.10,1.14),OR:Vector3(1.16,1.10,1.14),TL:Vector3(.92,1,.92),TR:Vector3(.92,1,.92),SL:Vector3(.92,1,.92),SR:Vector3(.92,1,.92),HIP:Vector3(.93,1,.90),CHEST:Vector3(.96,1,.95)}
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

# 살아 있는 얼굴: 카메라가 보는 각도에 맞는 그림을 고른다. 바뀌는 자리에서 깜빡거리지 않게 조금 버틴다.
var view=0
var drawing
func face(cam,cell,mouth,gaze,iris=0.):
	var H=(sk.global_transform*Transform3D(Basis(sk.get_bone_pose_rotation(HEAD)).scaled_local(big.get(HEAD,Vector3.ONE)),sk.get_bone_pose_position(HEAD))).affine_inverse()
	var q=H*cam-Vector3(.0162,.1485,0)
	var yaw=absf(atan2(q.z,q.x))
	var pit=atan2(q.y,Vector2(q.x,q.z).length())
	var k=.06
	var want=view
	if yaw>.98+(-k if view==2 else k): want=2
	elif yaw>.32+(-k if view in [1,2] else k): want=1
	elif pit>.42+(-k if view==3 else k): want=3
	elif pit<-.30-(-k if view==4 else k): want=4
	else: want=0
	view=want
	var A=[0.,.628,1.396,0.,0.][view]
	var P=[0.,0.,0.,.524,-.489][view]
	shade("head_in",H)
	shade("look_from",q.normalized())
	shade("view",view)
	shade("slip",Vector2((sin(yaw)-sin(A))*.50,(sin(pit)-sin(P))*.46))
	shade("cell",float(cell))
	if hero_ and body.get_blend_shape_count()>=6:
		Shapes.direct(body,Vector3(q.z,q.y,q.x),0)
		if drawing==null: drawing=preload("res://cels.gd").new().bind(self,false)
		var row=1 if cell==1 else (2 if cell==3 else (4 if cell in [5,6] else (3 if cell in [2,4,7] else (5 if mouth in [1,2,3,5,9] else 0))))
		drawing.update_pose(sk,cam,row,sway.x*.09+sway.z*.08)
		body.set_blend_shape_value(0,float(cell in [1,3]))
		body.set_blend_shape_value(1,float(mouth in [2,3,5,9]))
		body.set_blend_shape_value(2,float(cell in [2,5,8]))
	shade("mouth",float(mouth))
	shade("gaze",gaze)
	shade("iris",iris)

func shade(name_,v):
	for i in body.mesh.get_surface_count():
		var m=body.get_surface_override_material(i)
		if m!=null and i==0: m.set_shader_parameter(name_,v)
