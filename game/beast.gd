extends Node3D
# 파트너와 몬스터의 몸. tools/creatures.py가 구운 매끈한 몸에 뼈를 달아 움직인다. 모두 이 게임을 위해 지은 모습이다. 앞은 +z.
const Kit=preload("res://kit.gd")
const Shapes=preload("res://shapes.gd")
static var made={}  # 같은 몬스터는 그물을 함께 쓴다
var sk
var body
var rest=[]        # 뼈마다 제자리
var kind=""

func build(kind_,own=true):
	kind=kind_
	Shapes.open()
	if not made.has(kind):
		var k=Shapes.new()
		var names=Shapes.lib.keys().filter(func(n): return n.begins_with(kind+"/"))
		names.sort()
		if kind.begins_with("pal"): names.clear()
		if kind.begins_with("pal"): k.studio(kind)
		for n in names:
			var q=Shapes.lib[n]
			k.add(n,null,-1,1.,int(q.get("face",-1)),Vector3.BACK)
		if kind.begins_with("pal"): k.turntable(int(kind.right(1)))
		made[kind]=k.mesh()
	rest=Shapes.rigs[kind].map(func(q): return Vector3(q[0],q[1],q[2]))
	var k=Shapes.new()
	sk=k.puppet(rest.map(func(q): return Transform3D(Basis.IDENTITY,q)),own,made[kind])
	body=sk.get_meta("body")
	body.custom_aabb=AABB(Vector3(-5,-2,-5),Vector3(10,10,10))
	add_child(sk)
	for i in rest.size(): put(i)
	return self

var held=false      # 애니 박자 사이에는 자세를 그대로 둔다
func put(i,move=Vector3.ZERO,turn=Vector3.ZERO,size=Vector3.ONE):
	if held: return
	sk.set_bone_pose_position(i,rest[i]+move)
	sk.set_bone_pose_rotation(i,Quaternion.from_euler(turn))
	sk.set_bone_pose_scale(i,size)

var drawing
func direct(cam,id):
	if id==1 and body.get_surface_override_material(0)!=null:
		if drawing==null: drawing=preload("res://cels.gd").new().bind(self,true)
		var blink=body.get_blend_shape_value(0)
		var call_=body.get_blend_shape_value(1)
		var row=1 if blink>.6 else (3 if body.get_blend_shape_value(2)>.77 else (4 if call_>.85 else (5 if call_>.36 else 0)))
		if body.get_surface_override_material(0).get_shader_parameter("cell")==1. and blink<.6: row=2
		drawing.update_pose(sk,cam,row,sk.get_bone_pose_rotation(8).z*.08)
	var eye=global_transform.affine_inverse()*cam-rest[1]
	Shapes.direct(body,sk.get_bone_pose_rotation(1).inverse()*eye,id)

func emote(blink,call_,focus):
	if body.get_blend_shape_count()<8: return
	body.set_blend_shape_value(0,blink)
	body.set_blend_shape_value(1,call_)
	body.set_blend_shape_value(2,focus*(1.-blink))

func shade(n,v):
	if n=="cell": emote(float(v==1.),float(v==3.),float(v==2.))
	if n=="gaze" and body.get_blend_shape_count()>=8:
		var fade=1.-body.get_blend_shape_value(0)
		body.set_blend_shape_value(3,clampf(v.x,-1.,1.)*fade)
		body.set_blend_shape_value(4,-clampf(v.y,-1.,1.)*fade)
	var m=body.get_surface_override_material(0)
	if m!=null: m.set_shader_parameter(n,v)
