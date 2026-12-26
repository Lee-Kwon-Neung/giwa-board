extends RefCounted
# 주인공과 파트너의 몸(art/cast.bin). tools/cast 아래 스크립트가 굽는다.
# 정점마다: 자리, 그림자용으로 고른 방향(NORMAL), 먹선이 부푸는 방향(TANGENT), 그림 자리, 재질과 선 굵기(COLOR), 뼈 넷.
const FILL=preload("res://storm.gdshader")
const LINE=preload("res://storm_ink.gdshader")
static var book={}
static var raw=PackedByteArray()
static var meshes={}
static var skins={}

static func open():
	if book.size(): return
	var f=FileAccess.open("res://art/cast.bin",FileAccess.READ)
	var h=JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	raw=f.get_buffer(f.get_length()-f.get_position()).decompress(int(h.size),FileAccess.COMPRESSION_DEFLATE)
	book=h.cast

static func mesh(id):
	open()
	if meshes.has(id): return meshes[id]
	var q=book[id]
	var c=int(q.v)
	var o=[int(q.at)]
	var take=func(n):
		var b=raw.slice(o[0],o[0]+n)
		o[0]+=n
		return b
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=take.call(c*12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=take.call(c*12).to_vector3_array()
	a[Mesh.ARRAY_TANGENT]=take.call(c*16).to_float32_array()
	a[Mesh.ARRAY_TEX_UV]=take.call(c*8).to_vector2_array()
	var raw_c=take.call(c*4)
	var col=PackedColorArray()
	col.resize(c)
	for i in c: col[i]=Color(raw_c[i*4]/255.,raw_c[i*4+1]/255.,raw_c[i*4+2]/255.,raw_c[i*4+3]/255.)
	a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_BONES]=take.call(c*16).to_int32_array()
	a[Mesh.ARRAY_WEIGHTS]=take.call(c*16).to_float32_array()
	a[Mesh.ARRAY_INDEX]=take.call(int(q.i)*4).to_int32_array()
	var out=ArrayMesh.new()
	var keys=[]
	if q.keys.size():
		# 상대값으로 넣으면 방향이 눌려 저장되며 그늘이 틀어진다. 온전한 값을 넣고 섞는다.
		out.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for n in q.keys:
			out.add_blend_shape(n)
			# 움직이는 꼭짓점만 적어 두었다.
			var m=take.call(4).decode_u32(0)
			var at=take.call(m*4).to_int32_array()
			var d=take.call(m*12).to_vector3_array()
			var P=a[Mesh.ARRAY_VERTEX].duplicate()
			for i in m: P[at[i]]+=d[i]
			var k=[]
			k.resize(Mesh.ARRAY_MAX)
			k[Mesh.ARRAY_VERTEX]=P
			k[Mesh.ARRAY_NORMAL]=a[Mesh.ARRAY_NORMAL]
			k[Mesh.ARRAY_TANGENT]=a[Mesh.ARRAY_TANGENT]
			keys.append(k)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,keys)
	out.custom_aabb=AABB(Vector3(-5,-2,-5),Vector3(10,10,10))
	meshes[id]=out
	return out

static func skin(id):
	# 색칠과 먹선은 같은 그물을 두 번 그린다.
	var fill=ShaderMaterial.new()
	fill.shader=FILL
	fill.set_shader_parameter("paint",load("res://art/cast_%s.png"%id))
	var line=ShaderMaterial.new()
	line.shader=LINE
	fill.next_pass=line
	return fill

# 뼈대와 몸 하나. rests는 구울 때의 뼈 자리.
static func puppet(id,rests):
	var sk=Skeleton3D.new()
	for i in rests.size():
		sk.add_bone("b%d"%i)
		sk.set_bone_rest(i,rests[i])
	var m=MeshInstance3D.new()
	m.mesh=mesh(id)
	m.custom_aabb=AABB(Vector3(-5,-2,-5),Vector3(10,10,10))
	m.set_surface_override_material(0,skin(id))
	sk.add_child(m)
	m.skeleton=NodePath("..")
	sk.set_meta("body",m)
	return sk

static func shade(body,n,v):
	var m=body.get_surface_override_material(0)
	m.set_shader_parameter(n,v)
	if n in ["dim","blank","tint","bold"] and m.next_pass!=null: m.next_pass.set_shader_parameter(n,v)
