extends Node3D
# 기와보드. 달빛골목을 짓고, 카메라와 조작, 점수, 도깨비불을 맡는다.
const Town=preload("res://town.gd")
const Rider=preload("res://rider.gd")
const Hero=preload("res://hero.gd")
const Kit=preload("res://kit.gd")
const VERSION="v0.1"
var town
var rider
var hero
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var dome
var hud
var audio
var mode="title"
var t=0.
var yaw=0.
var pitch=.2
var free_look=0.
var dist=5.6
var shake=0.
var cam_at=Vector3.ZERO
var stick=Vector2.ZERO
var got={}
var fires
var fx=[]
var fx_mesh
var trail=[]
var trail_mesh=MeshInstance3D.new()
var shade
var combo=[]
var base=0
var rest=0.
var score=0
var best=0
var note=""
var note_t=0.
var words=[]
var ground_t=0.
var slow=0.
var fine=true
var pad_t=0.
var ghost=[]
var auto=null     # 시험용: 정해 둔 입력

func _ready():
	town=Town.new()
	add_child(town)
	var e=WorldEnvironment.new()
	e.environment=Environment.new()
	e.environment.background_mode=Environment.BG_COLOR
	e.environment.background_color=Color("e8906f")
	e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color=Color("8f86c4")
	e.environment.ambient_light_energy=.92
	e.environment.fog_enabled=true
	e.environment.fog_mode=Environment.FOG_MODE_DEPTH
	e.environment.fog_light_color=Color("e59a86")
	e.environment.fog_depth_begin=45.
	e.environment.fog_depth_end=250.
	e.environment.fog_density=.72
	add_child(e)
	sun.rotation_degrees=Vector3(-42,-52,0)
	sun.light_color=Color("ffe2b0")
	sun.light_energy=.8
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=42.
	sun.shadow_bias=.05
	sun.shadow_normal_bias=1.2
	add_child(sun)
	dome=MeshInstance3D.new()
	var b=SphereMesh.new()
	b.radius=380.
	b.height=760.
	b.radial_segments=32
	b.rings=16
	dome.mesh=b
	var m=ShaderMaterial.new()
	m.shader=load("res://sky.gdshader")
	m.render_priority=-100
	dome.material_override=m
	add_child(dome)
	rider=Rider.new()
	rider.town=town
	add_child(rider)
	hero=Hero.new()
	add_child(hero)
	rider.did.connect(on_did)
	cam.far=520.
	cam.near=.08
	add_child(cam)
	cam.current=true
	make_fires()
	make_fx()
	audio=load("res://sound.gd").new()
	audio.game=self
	add_child(audio)
	var layer=CanvasLayer.new()
	add_child(layer)
	hud=load("res://hud.gd").new()
	hud.game=self
	layer.add_child(hud)
	get_window().focus_exited.connect(func():
		stick=Vector2.ZERO
		rider.hold=false)
	reset()

func reset():
	rider.pos=Vector3(2.5,0,31)
	rider.v=Vector3.ZERO
	rider.state="air"
	rider.ahead=Vector3.FORWARD
	rider.up=Vector3.UP
	rider.line=null
	yaw=0.
	pitch=.2
	trail.clear()

func make_fires():
	var k=Kit.new()
	k.hard=false
	k.ink=1.6
	k.ball(Vector3.ZERO,Vector3(.24,.26,.24),"7fe8ff",9,9,7)
	k.tube(Vector3(0,.12,0),Vector3(.06,.62,0),.2,.004,"7fe8ff",9,8,false)
	k.ink=0.
	k.ball(Vector3(0,-.02,0),Vector3(.275,.16,.275),"eaffff",9,9,6)
	for x in [-.09,.09]: k.ball(Vector3(x,.05,.225),Vector3(.034,.055,.03),"241a33",0,6,5)
	k.ball(Vector3(0,-.06,.27),Vector3(.05,.03,.02),"241a33",0,6,4)
	fires=MultiMeshInstance3D.new()
	fires.multimesh=MultiMesh.new()
	fires.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	fires.multimesh.mesh=k.mesh()
	fires.multimesh.instance_count=town.wisps.size()
	fires.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fires)

func make_fx():
	fx_mesh=MultiMeshInstance3D.new()
	fx_mesh.multimesh=MultiMesh.new()
	fx_mesh.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	fx_mesh.multimesh.use_colors=true
	var s=SphereMesh.new()
	s.radius=.5
	s.height=1.
	s.radial_segments=8
	s.rings=4
	fx_mesh.multimesh.mesh=s
	fx_mesh.multimesh.instance_count=90
	fx_mesh.multimesh.visible_instance_count=0
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	fx_mesh.material_override=m
	fx_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fx_mesh)
	trail_mesh.mesh=ImmediateMesh.new()
	trail_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g=m.duplicate()
	g.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	g.cull_mode=BaseMaterial3D.CULL_DISABLED
	trail_mesh.material_override=g
	add_child(trail_mesh)
	# 발밑 그림자: 공중에서 어디에 내릴지 보여 준다.
	shade=MeshInstance3D.new()
	var d=CylinderMesh.new()
	d.top_radius=.5
	d.bottom_radius=.5
	d.height=.01
	d.radial_segments=18
	shade.mesh=d
	var h=StandardMaterial3D.new()
	h.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	h.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	h.albedo_color=Color(.12,.06,.2,.42)
	shade.material_override=h
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)

func puff(o,n,col,speed=2.,size=.2,life=.45,up=1.):
	for i in n:
		if fx.size()>=90: fx.pop_front()
		var a=Vector3(randf_range(-1,1),randf_range(-.2,1)*up,randf_range(-1,1))
		fx.append([o+a*.1,a*speed,0.,life*randf_range(.7,1.2),size*randf_range(.6,1.2),col])

func shout(s,col="ffe08a",big=1.): words.append([s,0.,col,big,randf_range(-.12,.12)])

func on_did(what,data):
	audio.hear(what,data)
	match what:
		"trick":
			combo.append(data[0])
			base+=data[1]
			rest=0.
			if combo.size()>9: combo.pop_front()
			rider.spirit=minf(100.,rider.spirit+4.)
		"rail":
			combo.append({"달빛길":"달빛길 타기","전깃줄":"전깃줄 타기","용마루":"용마루 타기"}.get(data,data+" 타기"))
			base+=150
			rest=0.
			shout(["촤아악!","끼이익!","스르륵!"][randi()%3],"9ff2ff")
		"land":
			shake=maxf(shake,data*.5)
			puff(rider.pos,int(3+data*8),Color("f0dcc0"),1.5+data*3.,.24)
			if data>.7: shout("쿵!","fff3d6",1.2)
		"jump":
			puff(rider.pos,4,Color("f0dcc0"),1.6,.18)
			if data: shout("탓!","fff3d6")
		"twice":
			puff(rider.pos,14,Color("7fe8ff"),4.,.24)
			shout("훅!","9ff2ff")
		"boost":
			puff(rider.pos,16,Color("7fe8ff"),4.,.28)
			shout("질주!","9ff2ff",1.4)
			shake=.35
			hero.shout=.5
		"pad":
			puff(rider.pos,22,Color("7fe8ff"),6.,.32)
			shout("으라차차!","ffd257",1.5)
			hero.shout=.7
			shake=.4
		"flip": hero.shout=.35
		"back": tell("도깨비가 건져 줬다!")
		"empty": tell("기운이 모자라! 묘기로 채우자")
		"grind":
			base+=int(ceil(data*6.))
			rest=0.
			rider.spirit=minf(100.,rider.spirit+data*.5)
			if randf()<.6: puff(rider.pos,1,Color("7fe8ff") if randf()<.6 else Color("ffd257"),3.,.12,.35)

func tell(s):
	note=s
	note_t=2.6

func start():
	if mode!="title": return
	mode="play"
	free_look=0.
	tell("도깨비불 %d개를 모아 보자!"%town.wisps.size())
	audio.begin()

func keys():
	var a=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return a.limit_length()

func _process(delta):
	step(minf(delta,.1))

func step(delta):
	t+=delta
	if rider.space==null:
		if get_world_3d().direct_space_state==null: return
		rider.space=get_world_3d().direct_space_state
	var look=Vector3(-sin(yaw),0,-cos(yaw))
	var side=Vector3(cos(yaw),0,-sin(yaw))
	var a=stick if stick.length()>.12 else keys()
	if auto!=null: a=auto
	rider.wish=(look*-a.y+side*a.x) if mode=="play" else Vector3.ZERO
	if t>.3:
		var n=ceili(delta/.0168)
		for i in n: rider.tick(delta/n)
	touch_things(delta)
	place(delta)
	watch(delta)
	tally(delta)
	draw_fx(delta)
	audio.run(delta)
	speed_watch(delta)
	hud.queue_redraw()

# 느린 기기에서는 그림자부터 끈다.
func speed_watch(delta):
	if mode!="play" or not fine: return
	slow=slow+delta if delta>.036 else maxf(0.,slow-delta*.7)
	if slow>2.5:
		fine=false
		sun.shadow_enabled=false
		sun.light_energy*=2.6   # 그림자를 끄면 이 렌더러의 빛 세기가 달라진다
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		if get_window().size.x*get_window().size.y>1.2e6: get_viewport().scaling_3d_scale=.75

func touch_things(delta):
	pad_t-=delta
	var p=rider.pos
	for q in town.pads:
		if pad_t<=0. and rider.state!="rail" and p.distance_squared_to(q[0])<1.7:
			pad_t=.6
			rider.pad(q[1])
	var mm=fires.multimesh
	for i in town.wisps.size():
		var o=town.wisps[i]
		if got.has(i):
			mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*.0001),o))
			continue
		var d=(cam_at-o)
		if mode=="play" and (p+rider.up*.7).distance_squared_to(o)<2.4:
			got[i]=true
			puff(o,12,Color("bff6ff"),3.5,.18)
			rider.spirit=minf(100.,rider.spirit+14.)
			base+=50
			audio.wisp(combo.size())
			if got.size()==town.wisps.size():
				tell("달빛골목 도깨비불을 모두 모았다!")
				shout("완주!","ffd257",2.)
			continue
		var s=1.+sin(t*5.+i)*.07
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,atan2(d.x,d.z)).scaled(Vector3(s,2.-s,s)),o+Vector3(0,sin(t*2.3+i)*.12,0)))

func place(delta):
	var f=rider.ahead
	var b=Basis(f.cross(rider.up).normalized(),rider.up,-f).orthonormalized()
	hero.transform=Transform3D(b,rider.pos)
	hero.pose(delta,rider)
	hero.flutter(delta,cam_at,rider.v)
	# 착지할 자리
	shade.visible=rider.state!="ground" or not fine
	if shade.visible:
		var h=rider.ray(rider.pos+Vector3(0,.2,0),rider.pos-Vector3(0,40,0))
		if h==null: shade.visible=false
		else:
			var q=Quaternion(Vector3.UP,h.normal)
			shade.transform=Transform3D(Basis(q).scaled(Vector3.ONE*clampf(1.5-rider.pos.distance_to(h.position)*.05,.5,1.4)),h.position+h.normal*.03)
	if mode=="play":
		var sp=rider.v.length()
		if (sp>9.5 or rider.state=="rail") and t>.5: trail.push_front([rider.pos+rider.up*.1,b.x,0.])
		for q in trail: q[2]+=delta
		while trail.size()>26 or trail.size() and trail[-1][2]>.42: trail.pop_back()
		if rider.state=="ground" and rider.slide>.5 and randf()<.7: puff(rider.pos,1,Color("f0dcc0"),1.4,.22)
	var im=trail_mesh.mesh
	im.clear_surfaces()
	if trail.size()>2:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in trail.size():
			var q=trail[i]
			var k=1.-float(i)/trail.size()
			im.surface_set_color(Color(.5,.92,1.,.75*k*clampf(1.-q[2]/.42,0.,1.)))
			im.surface_add_vertex(q[0]+q[1]*.16*k)
			im.surface_add_vertex(q[0]-q[1]*.16*k)
		im.surface_end()

func watch(delta):
	shake=move_toward(shake,0.,delta*1.8)
	free_look-=delta
	if mode=="title":
		var a=sin(t*.3)*.3+PI*.5+.75
		var o=rider.pos+Vector3(0,.95,0)
		cam.fov=42.
		# 가로 화면에서는 오른쪽으로 비켜 제목 자리를 낸다.
		var wide=hud.size.x>hud.size.y
		var from=o+Vector3(sin(a),.04,cos(a))*(3.1 if wide else 4.7)
		var s=Vector3(cos(a),0,-sin(a))
		cam.look_at_from_position(from,o-s*(.95 if wide else 0.)+Vector3(0,0. if wide else .25,0))
		cam_at=from
		dome.position=from
		return
	var v=rider.v
	var flat=Vector3(v.x,0,v.z)
	var sp=v.length()
	if free_look<=0. and flat.length()>2.5 and not (rider.on_wall() and absf(v.y)>flat.length()):
		var goal=atan2(-flat.x,-flat.z)
		var d=wrapf(goal-yaw,-PI,PI)
		var back=clampf(1.35-absf(d)/PI*1.5,.12,1.)
		yaw+=d*(1.-exp(-delta*2.6*back))
		pitch=lerpf(pitch,clampf(.2-v.y*.012,.04,.5),1.-exp(-delta*1.8))
	dist=lerpf(dist,3.9+sp*.085+float(rider.state!="ground")*.5,1.-exp(-delta*3.))
	var o=rider.pos+Vector3(0,1.1,0)+(rider.n*1.1 if rider.on_wall() else Vector3.ZERO)
	cam_target=cam_target.lerp(o,1.-exp(-delta*14.)) if cam_target.distance_to(o)<9. else o
	var dirv=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	var far_=dist
	var h=rider.ray(cam_target,cam_target+dirv*(dist+.3))
	if h!=null: far_=maxf(1.4,cam_target.distance_to(h.position)-.35)
	near_=far_ if far_<near_ else lerpf(near_,far_,1.-exp(-delta*4.))
	var from=cam_target+dirv*near_
	cam.look_at_from_position(from,cam_target+Vector3(0,.15,0))
	var port=hud.size.y>hud.size.x
	cam.fov=lerpf(cam.fov,(74. if port else 62.)+clampf(sp-8.,0.,14.)*1.3+(8. if rider.boost>0. else 0.),1.-exp(-delta*5.))
	cam.rotate_object_local(Vector3.FORWARD,rider.lean*.035)
	if shake>0.:
		cam.h_offset=sin(t*71.)*shake*.1
		cam.v_offset=sin(t*83.)*shake*.12
	cam_at=from
	dome.position=from
var cam_target=Vector3(0,1,30)
var near_=5.

func tally(delta):
	note_t-=delta
	for w in words: w[1]+=delta
	words=words.filter(func(w): return w[1]<.85)
	if words.size()>4: words=words.slice(-4)
	if rider.state=="ground" and not rider.on_wall(): rest+=delta
	else: rest=minf(rest,.0)
	if combo.size()+base>0 and rest>1.1:
		var win=base*maxi(1,combo.size())
		score+=win
		if win>best: best=win
		last=[win,combo.size(),0.]
		if combo.size()>=4: shout(["좋았어!","끝내준다!","신들렸다!"][mini(2,int(combo.size()/4)-1)],"ffd257",1.5)
		combo.clear()
		base=0
	last[2]+=delta
var last=[0,0,9.]

func draw_fx(delta):
	for f in fx:
		f[2]+=delta
		f[1]=f[1]*exp(-delta*3.)+Vector3(0,-3.,0)*delta
		f[0]+=f[1]*delta
	fx=fx.filter(func(f): return f[2]<f[3])
	var mm=fx_mesh.multimesh
	mm.visible_instance_count=fx.size()
	for i in fx.size():
		var f=fx[i]
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*f[4]*(1.-f[2]/f[3])),f[0]))
		mm.set_instance_color(i,f[5])

func press_jump():
	if mode=="title": return start()
	rider.want=.14
	rider.hold=true

func press_trick():
	if mode=="play": rider.flip()

func _unhandled_key_input(e):
	if not e is InputEventKey or e.echo: return
	if e.keycode in [KEY_SPACE,KEY_ENTER]:
		if e.pressed: press_jump()
		else: rider.hold=false
	elif e.pressed:
		if mode=="title": return start()
		match e.keycode:
			KEY_SHIFT,KEY_J,KEY_E: press_trick()
			KEY_R: reset()
			KEY_M: audio.toggle()
