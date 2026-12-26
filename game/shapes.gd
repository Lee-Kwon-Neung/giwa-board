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

func mesh():
	Kit.mats()
	var out=ArrayMesh.new()
	if morph.size():
		out.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
		var names=["Blink","Call","Focus","TrackX","TrackY"]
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
