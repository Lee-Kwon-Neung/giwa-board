extends MeshInstance3D
# Original drawings sit at the moving skull pivot. The depth buffer still hides
# them behind arms and scenery. Keep the 3D head for steep views and ghosts.
const SOL=preload("res://art/sol_acting.png")
const CAT=preload("res://art/jjirrit_acting.png")
const SHADER=preload("res://cels.gdshader")
var key=-1
var cat=false
var base
var line
var mat
var active=false
var gaze=Vector2.ZERO
var roll=0.
func bind(rig,kitty):
	cat=kitty
	base=rig.body.get_surface_override_material(0)
	line=rig.body.get_surface_override_material(1)
	mesh=QuadMesh.new()
	mesh.size=Vector2.ONE*(.835 if cat else .597)
	mat=ShaderMaterial.new()
	mat.shader=SHADER
	mat.set_shader_parameter("sheet",CAT if cat else SOL)
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.sk.add_child(self)
	visible=false
	extra_cull_margin=1.
	return self

func update_pose(sk,cam,expression,flick):
	var bone=1 if cat else 2
	var frame=Basis(sk.get_bone_pose_rotation(bone))
	var anchor=sk.get_bone_pose_position(bone)+frame*(Vector3(0,.108,0) if cat else Vector3(.005,.15,0))
	var ray=sk.global_transform.affine_inverse()*cam-anchor
	var local=frame.inverse()*ray.normalized()
	var eye=Vector3(-local.x,local.y,local.z) if cat else Vector3(local.z,local.y,local.x)
	var show_cel=absf(eye.y)<(.87 if active else .78) and ray.length_squared()>.025
	if active!=show_cel:
		active=show_cel
		visible=active
		for material in [base,line]: material.set_shader_parameter("use_cel",active)
	if not active: return
	var angle=atan2(eye.x,eye.z)*16./TAU
	if key<0 or absf(wrapf(angle-key,-8.,8.))>.61: key=posmod(roundi(angle),16)
	position=anchor+ray.normalized()*(.32 if cat else .145)
	var camera=get_viewport().get_camera_3d()
	if camera:
		var up=camera.global_basis.inverse()*(sk.global_basis*frame.y)
		roll=clampf(atan2(-up.x,up.y),-.42,.42)
	mat.set_shader_parameter("lean",roll)
	var target=base.get_shader_parameter("gaze")
	if target!=null: gaze=target.limit_length(1.)
	mat.set_shader_parameter("glance",gaze*float(expression in [0,3,4,5] and mini(key,16-key)<3))
	mat.set_shader_parameter("kitty",cat)
	mat.set_shader_parameter("flick",clampf(flick,-.039,.039))
	mat.set_shader_parameter("tile",Vector4(mini(key,16-key),expression,float(key>8),.5-eye.y))
	for name_ in ["shaded","dim","flash","tint","blank"]:
		var value=base.get_shader_parameter(name_)
		if value!=null: mat.set_shader_parameter(name_,value)
