extends RefCounted
# art/shapes.bin(tools/shapes.py가 구운 매끈한 몸)을 읽어 뼈대 있는 그물로 조립한다.
const Kit=preload("res://kit.gd")
static var lib={}
static var raw=PackedByteArray()
static var rigs={}
static var bind=[]
static var FACES
static var DRAWN
static var INK      # 인물 선: 배경 선보다 또렷하다
var p=PackedVector3Array()
var n=PackedVector3Array()
var uv=PackedVector2Array()
var uv2=PackedVector2Array()
var col=PackedColorArray()
var hull=PackedColorArray()
var bn=PackedInt32Array()
var wt=PackedFloat32Array()
var ix=PackedInt32Array()

static func open():
	if lib.size(): return
	var f=FileAccess.open("res://art/shapes.bin",FileAccess.READ)
	var h=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	raw=f.get_buffer(f.get_length()-f.get_position()).decompress(int(h.size),FileAccess.COMPRESSION_DEFLATE)
	lib=h.parts
	rigs=h.rigs
	for j in h.bind: bind.append(Vector3(j[0],j[1],j[2]))
	Kit.mats()
	INK=Kit.INK.duplicate()
	INK.set_shader_parameter("calli",1.)
	FACES=load("res://art/faces.png")
	DRAWN=load("res://art/hero.png")

# 부품 하나를 더한다. face가 0 이상이면 얼굴 칸 번호, front는 얼굴이 보는 쪽.
func add(name_,color=null,kind=-1,ink=1.,face=-1,front=Vector3.RIGHT):
	open()
	if not lib.has(name_):
		push_error("없는 부품 "+name_)
		return
	var q=lib[name_]
	var c=int(q.v)
	var o=int(q.at)
	var base=p.size()
	var P=raw.slice(o,o+c*12).to_vector3_array()
	o+=c*12
	var N=raw.slice(o,o+c*12).to_vector3_array()
	o+=c*12
	bn.append_array(raw.slice(o,o+c*16).to_int32_array())
	o+=c*16
	wt.append_array(raw.slice(o,o+c*16).to_float32_array())
	o+=c*16
	var I=raw.slice(o,o+int(q.i)*4).to_int32_array()
	o+=int(q.i)*4
	for i in I.size(): I[i]+=base
	ix.append_array(I)
	p.append_array(P)
	n.append_array(N)
	if q.has("uv"): uv.append_array(raw.slice(o,o+c*8).to_vector2_array())
	else: uv.resize(uv.size()+c)
	var co=Color.from_string(str(color if color!=null else q.get("c","ffffff")),Color.WHITE)
	co.a=(kind if kind>=0 else int(q.get("k",0)))/32.
	var C=PackedColorArray()
	C.resize(c)
	C.fill(co)
	col.append_array(C)
	C.fill(Color(ink*float(q.get("ink",1.)),float(co.a*32.<23.5),0))
	hull.append_array(C)
	var U=PackedVector2Array()
	U.resize(c)
	U.fill(Vector2.ZERO)
	if face>=0:
		for i in c: U[i]=Vector2(face,N[i].dot(front))
	elif kind==10 and name_ in ["hair_hero","streak"]: U.fill(Vector2(-1,0))
	uv2.append_array(U)

# Blender rest-space geometry. Both faces and their ink shells share the same keys.
static var thunder={}
static var data=PackedByteArray()
var morph=[]
var key_names=[]
func studio(id):
	if thunder.is_empty():
		var f=FileAccess.open("res://art/thunder.bin",FileAccess.READ)
		var h=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
		thunder=h[1]
		data=f.get_buffer(f.get_length()-f.get_position()).decompress(int(h[0]),FileAccess.COMPRESSION_DEFLATE)
	var q=thunder[id]
	var at=int(q[0])
	var count=int(q[1])
	var base=p.size()
	p.append_array(data.slice(at,at+count*12).to_vector3_array())
	at+=count*12
	n.append_array(data.slice(at,at+count*12).to_vector3_array())
	at+=count*12
	bn.append_array(data.slice(at,at+count*16).to_int32_array())
	at+=count*16
	wt.append_array(data.slice(at,at+count*16).to_float32_array())
	at+=count*16
	var end=at+int(q[2])*4
	var inds=data.slice(at,end).to_int32_array()
	for i in inds.size(): inds[i]+=base
	ix.append_array(inds)
	at=end
	for layer in 2:
		var arr=data.slice(at,at+count*16).to_float32_array()
		at+=count*16
		for i in range(0,arr.size(),4):
			var color=Color(arr[i],arr[i+1],arr[i+2],arr[i+3])
			if layer==0: col.append(color)
			else: hull.append(color)
	uv.resize(p.size())
	uv2.resize(p.size())
	for i in int(q[3]):
		var delta=data.slice(at,at+count*12).to_vector3_array()
		at+=count*12
		var key=[]
		key.resize(Mesh.ARRAY_MAX)
		key[Mesh.ARRAY_VERTEX]=delta
		var normals=PackedVector3Array()
		normals.resize(count)
		key[Mesh.ARRAY_NORMAL]=normals
		morph.append(key)

func cheeks():
	# 솔이의 볼, 턱과 눈썹 주변을 머리뼈 기준으로 변형한다.
	for j in 3:
		var offsets=PackedVector3Array()
		offsets.resize(p.size())
		for i in p.size():
			if roundi(col[i].a*32.)!=18: continue
			var q=p[i]-Vector3(0,1.17,0)
			var side=smoothstep(.023,.105,absf(q.z))*smoothstep(.01,.095,q.x)
			var jaw=(1.-smoothstep(.06,.13,q.y))*smoothstep(.0,.09,q.x)
			match j:
				0: offsets[i]=Vector3(.007,.012,signf(q.z)*.011)*side*(1.-smoothstep(.12,.18,q.y))
				1: offsets[i]=Vector3(-.005,-.019,0)*jaw
				2: offsets[i]=Vector3(.009,-.005,0)*side*smoothstep(.1,.17,q.y)
		var key=[]
		key.resize(Mesh.ARRAY_MAX)
		key[Mesh.ARRAY_VERTEX]=offsets
		var normals=PackedVector3Array()
		normals.resize(p.size())
		key[Mesh.ARRAY_NORMAL]=normals
		morph.append(key)

# Neutral mesh plus three additive corrections. Interpolate the 16 ink poses in view space.
# Keeping three basis shapes avoids 16 copies of both mesh surfaces on mobile.
func turntable(id):
	var sol=id==0
	var h=[1.32,.66,1.29,2.24,1.86][id]
	var width=[.17,.32,.37,.46,.37][id]
	for layer in 3:
		var offsets=PackedVector3Array()
		offsets.resize(p.size())
		for i in p.size():
			var a=p[i]
			var coord=Vector3(a.z,a.y-h,a.x) if sol else Vector3(a.x,a.y-h,a.z)
			var bone=bn[4*i]
			var head=bone in [2,15] if sol else bone in ([1,8,9,10] if id<3 else [1,10,11,12])
			var center=bone in [0,1,16] if sol else bone==0
			if head and id<=1 and layer==0:
				uv2[i].y=-128.
				hull[i].b=1.
			if not head and not center: continue
			var d=Vector3.ZERO
			var w=clampf(coord.y/width,-1.,1.)
			var profile=smoothstep(-.2,.68,coord.z/width)
			match layer:
				0: # chin and chest in profile
					d.z=width*.091*profile*(1.-absf(w)) if head else coord.z*.085
					d.x=-coord.x*.045 if head else coord.x*.06
				1: # near cheek and far shoulder
					d.x=width*.054*profile*(1.-absf(w)) if head else 0.
					d.z=coord.x*(.035 if head else .065)
				2: # overhead and low-angle foreshortening
					d.y=width*.048*profile if head else 0.
					d.z=width*.06*w if head else coord.z*.05
			offsets[i]=Vector3(d.z,d.y,d.x) if sol else d
		var key=[]
		key.resize(Mesh.ARRAY_MAX)
		key[Mesh.ARRAY_VERTEX]=offsets
		var normals=PackedVector3Array()
		normals.resize(p.size())
		key[Mesh.ARRAY_NORMAL]=normals
		morph.append(key)
	key_names=["Blink","Call","Focus","TrackX","TrackY"].slice(0,morph.size()-3)
	key_names.append_array(["Profile","Cheek","Pitch"])

# front, 3/4, side, rear 3/4 and back. x=profile, y=cheek, z=shadow bias, w=line.
const ANGLES=[
	Vector4(.00,.00,.10,.99),Vector4(.16,.34,.06,.94),Vector4(.52,.75,.01,1.02),Vector4(.88,.97,-.04,1.09),
	Vector4(1.,.83,-.11,1.16),Vector4(.79,.49,-.09,1.12),Vector4(.39,.29,-.04,1.04),Vector4(.12,.10,.02,1.01),
	Vector4(.0,.0,.04,.96),Vector4(.12,-.10,.02,1.01),Vector4(.39,-.29,-.04,1.04),Vector4(.79,-.49,-.09,1.12),
	Vector4(1.,-.83,-.11,1.16),Vector4(.88,-.97,-.04,1.09),Vector4(.52,-.75,.01,1.02),Vector4(.16,-.34,.06,.94)]
static func direct(body,eye,id):
	var start=body.get_blend_shape_count()-3
	if start<0 or eye.length_squared()<.00001: return
	var phase=fposmod(atan2(eye.x,eye.z)*16./TAU,16.)
	var i=int(phase)%16
	var q=ANGLES[i].lerp(ANGLES[(i+1)%16],smoothstep(0.,1.,phase-floorf(phase)))
	var up=clampf(eye.normalized().y*1.48,-1.,1.)
	var factor=[.91,1.,.88,.68,.77][id]
	body.set_blend_shape_value(start,q.x*factor)
	body.set_blend_shape_value(start+1,q.y*factor)
	body.set_blend_shape_value(start+2,up*factor)
	var fill=body.get_surface_override_material(0)
	var edge=body.get_surface_override_material(1)
	fill.set_shader_parameter("director",Vector4(q.x,q.y,q.z+.05*up,up))
	edge.set_shader_parameter("stroke",q.w*(1.+up*.095))
	edge.set_shader_parameter("calli",.9)

func mesh():
	Kit.mats()
	var out=ArrayMesh.new()
	if morph.size():
		out.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
		var names=key_names
		for i in morph.size(): out.add_blend_shape(names[i])
	for s in 2:
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=p
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=col if s==0 else hull
		if s==0:
			a[Mesh.ARRAY_TEX_UV]=uv
			a[Mesh.ARRAY_TEX_UV2]=uv2
		a[Mesh.ARRAY_BONES]=bn
		a[Mesh.ARRAY_WEIGHTS]=wt
		a[Mesh.ARRAY_INDEX]=ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,morph)
		out.surface_set_material(s,Kit.CEL if s==0 else INK)
	return out

# rests: 뼈마다 구울 때의 자리(Transform3D). shared를 주면 이미 만든 그물을 다시 쓴다.
func puppet(rests,own=true,shared=null):
	var sk=Skeleton3D.new()
	for i in rests.size():
		sk.add_bone("b%d"%i)
		sk.set_bone_rest(i,rests[i])
	var m=MeshInstance3D.new()
	m.mesh=shared if shared!=null else mesh()
	m.custom_aabb=AABB(Vector3(-2.5,-1,-2.5),Vector3(5,5,5))
	if own:
		for i in 2: m.set_surface_override_material(i,(Kit.CEL if i==0 else INK).duplicate())
		var q=m.get_surface_override_material(0)
		q.set_shader_parameter("faces",FACES)
		q.set_shader_parameter("drawn",DRAWN)
		q.set_shader_parameter("actor",1.)
	sk.add_child(m)
	m.skeleton=NodePath("..")
	sk.set_meta("body",m)
	return sk
