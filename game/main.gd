extends Node3D
# 기와보드. 번개동을 짓고, 카메라와 조작, 점수, 도깨비불, 때리는 맛(멈칫, 흔들림, 느린 장면)을 맡는다.
const Town=preload("res://town.gd")
const Rider=preload("res://rider.gd")
const Hero=preload("res://hero.gd")
const Kit=preload("res://kit.gd")
const VERSION="v2.3"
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
var paw_shadow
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
var fight
var impact
var crowd
var stop=0.       # 때린 순간 잠깐 멈칫
var slowmo=0.     # 진화와 결정타 장면
var smear=0.      # 훅 나갈 때 몸이 늘어나는 정도
var kick=0.       # 카메라가 훅 당겨지는 정도
var pace_now=1.
var pops=[]       # 화면에 붙는 숫자와 말풍선 [자리, 글, 나이, 색, 크기, 말풍선인지]
var mono=0.       # 마지막 한 방: 배경이 사라지고 흑백으로 번쩍
var push_cam=Vector3.ZERO # 때린 쪽으로 밀리는 화면
var props
var sky=null      # 비, 벚꽃, 눈
var rainy=0.
var snowy=0.
var weather=""
var wade=0.
var tint=Vector3.ONE  # 장소마다 다른 색
var story
var base_          # 옥상 비밀기지
var cinema
var blaze=0.      # 온 동네 불이 한꺼번에 켜진 순간
var drama=0.      # 큰 점프에서 아래로 내려가는 카메라
var sun_t=0.
var shade_now=0.
var shady=0.
var ghost_run
var menu
var timed=false
var left=0.
var perfects=0
var from_=""      # 문자 보낸 사람
var auto=null     # 시험용: 정해 둔 입력

func _ready():
	town=Town.new()
	add_child(town)
	var e=WorldEnvironment.new()
	e.environment=Environment.new()
	air=e.environment
	e.environment.background_mode=Environment.BG_COLOR
	e.environment.background_color=Color("b06ad0")
	e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color=Color("a6b0ec")
	e.environment.ambient_light_energy=.84
	e.environment.fog_enabled=true
	e.environment.fog_mode=Environment.FOG_MODE_DEPTH
	e.environment.fog_light_color=Color("9a6ad8")
	e.environment.fog_depth_begin=17.
	e.environment.fog_depth_end=215.
	e.environment.fog_density=.62
	add_child(e)
	sun.rotation_degrees=Vector3(-48,-38,0)
	sun.light_color=Color("ffe2bc")
	sun.light_energy=.52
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
	impact=load("res://impact.gd").new()
	add_child(impact)
	impact.setup(self)
	fight=load("res://fight.gd").new()
	add_child(fight)
	fight.setup(self)
	props=load("res://props.gd").new()
	add_child(props)
	props.setup(self)
	make_sky()
	base_=load("res://base.gd").new()
	add_child(base_)
	crowd=load("res://crowd.gd").new()
	add_child(crowd)
	crowd.setup(self)
	cam.far=520.
	cam.near=.08
	add_child(cam)
	cam.current=true
	make_fires()
	make_fx()
	story=load("res://story.gd").new()
	add_child(story)
	audio=load("res://sound.gd").new()
	audio.game=self
	add_child(audio)
	var lens=CanvasLayer.new()
	lens.layer=0
	add_child(lens)
	film=ColorRect.new()
	film.set_anchors_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.material=ShaderMaterial.new()
	film.material.shader=load("res://film.gdshader")
	lens.add_child(film)
	story.setup(self)
	base_.setup(self)
	ghost_run=load("res://ghost.gd").new()
	add_child(ghost_run)
	ghost_run.setup(self)
	cinema=load("res://cinema.gd").new()
	add_child(cinema)
	cinema.setup(self)
	for i in 4: ghosts.append(hero.ghost(["7ff4ff","ff9ad0","ffe14a","b8a0ff"][i]))
	var layer=CanvasLayer.new()
	add_child(layer)
	hud=load("res://hud.gd").new()
	hud.game=self
	layer.add_child(hud)
	menu=load("res://menu.gd").new()
	menu.game=self
	layer.add_child(menu)
	get_window().focus_exited.connect(func():
		stick=Vector2.ZERO
		rider.hold=false)
	reset()
	rider.ahead=Vector3.BACK
	rider.pos=Vector3(-3,0,36)

func reset():
	if fight:
		fight.prev_speed=0.
		fight.brake=0.
		fight.outing=0.
		fight.run_ahead=0.
		fight.perch=0.
		fight.worry=0.
		fight.look_back=false
	lane=0.
	survey=0.
	rider.pos=Vector3(2.5,0,31)
	rider.v=Vector3.ZERO
	rider.state="air"
	rider.ahead=Vector3.FORWARD
	rider.up=Vector3.UP
	rider.line=null
	yaw=0.
	pitch=.2
	trail.clear()

var pollen
func make_sky():
	pollen=MultiMeshInstance3D.new()
	var floats=MultiMesh.new()
	floats.transform_format=MultiMesh.TRANSFORM_3D
	var quad=QuadMesh.new()
	quad.size=Vector2(.045,.045)
	floats.mesh=quad
	floats.instance_count=112
	for j in 112:
		var pos=Vector3(fposmod(j*7.73,22.)-11.,fposmod(j*.671,5.),fposmod(j*1.871,22.)-11.)
		floats.set_instance_transform(j,Transform3D(Basis.IDENTITY,pos))
	pollen.multimesh=floats
	pollen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pollen.custom_aabb=AABB(Vector3(-15,-6,-15),Vector3(30,18,30))
	pollen.material_override=ShaderMaterial.new()
	pollen.material_override.shader=preload("res://fireflies.gdshader")
	add_child(pollen)
	sky=MultiMeshInstance3D.new()
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	var q=QuadMesh.new()
	q.size=Vector2(2,2)
	m.mesh=q
	m.instance_count=420
	var g=RandomNumberGenerator.new()
	g.seed=7
	for i in 420:
		m.set_instance_transform(i,Transform3D.IDENTITY)
		m.set_instance_custom_data(i,Color(g.randf(),g.randf(),g.randf(),g.randf()))
	sky.multimesh=m
	sky.material_override=ShaderMaterial.new()
	sky.material_override.shader=load("res://weather.gdshader")
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.custom_aabb=AABB(Vector3(-500,-100,-500),Vector3(1000,400,1000))
	sky.visible=false
	add_child(sky)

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
	fx_mesh.multimesh.use_custom_data=true
	var s=QuadMesh.new()
	s.size=Vector2(2,2)
	fx_mesh.multimesh.mesh=s
	fx_mesh.multimesh.instance_count=130
	fx_mesh.multimesh.visible_instance_count=0
	fx_mesh.custom_aabb=AABB(Vector3(-500,-100,-500),Vector3(1000,400,1000))
	var art=ShaderMaterial.new()
	art.shader=load("res://fx.gdshader")
	art.set_shader_parameter("art",load("res://art/fx.png"))
	fx_mesh.material_override=art
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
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
	var d=PlaneMesh.new()
	d.size=Vector2(1.,1.)
	shade.mesh=d
	var h=ShaderMaterial.new()
	h.shader=preload("res://contact.gdshader")
	shade.material_override=h
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	paw_shadow=shade.duplicate()
	add_child(paw_shadow)

# 손그림 효과 [자리, 빠르기, 나이, 수명, 크기, 색, 줄(0 연기 1 터짐 2 조각 3 먹물), 칸, 돌기]
func fling(o,v,life,size,col,row,at=0,turn=0.):
	if fx.size()>=130: fx.pop_front()
	fx.append([o,v,0.,life,size,col,row,at,turn if turn!=0. else randf()*TAU])
func puff(o,n,col,speed=2.,size=.2,life=.45,up=1.):
	for i in mini(n,14):
		var a=Vector3(randf_range(-1,1),randf_range(-.1,1)*up,randf_range(-1,1))
		fling(o+a*.12,a*speed,life*randf_range(.8,1.3),size*randf_range(.8,1.5),col,0)
func burst(o,size,col=Color.WHITE): fling(o,Vector3.ZERO,.26,size,col,1)
func ink(o,size):
	fling(o,Vector3.ZERO,.42,size,Color("6a3fd0"),3)
	for i in 5: fling(o,Vector3(randf_range(-1,1),randf_range(.2,1.2),randf_range(-1,1))*size*2.2,.5,size*.13,Color("8a5fe8"),2,3)
func spark(o,n,col):
	for i in n: fling(o,Vector3(0,.6,0),.5,.22,col,2,1,.001)
func stars(o,n,dir):
	# 맞은 자리에서 튀는 조각
	for i in n:
		var a=(Vector3(randf_range(-1,1),randf_range(-.6,1),randf_range(-1,1)).normalized()+dir*.6)
		fling(o,a*randf_range(6,14),randf_range(.25,.5),randf_range(.14,.30),Color(["ffe14a","ffffff","ff9ad0","7ff4ff"][i%4]),2,[0,2,4,6][i%4])

func pop(o,s,col,big=1.):
	pops.append([o,s,0.,col,big,false])
	if pops.size()>14: pops.pop_front()

func bubble(o,s,col,life=1.5):
	pops.append([o,s,0.,col,1.,true,life])
	if pops.size()>14: pops.pop_front()

func buzz(ms):
	if OS.has_feature("web") and hud.seen_touch: Input.vibrate_handheld(ms)

func near_miss():
	combo.append("아슬아슬")
	base+=40
	rest=0.
	rider.spirit=minf(100.,rider.spirit+5.)
	hero.dodge=1.
	hero.dodge_side*=-1.

func shout(s,col="ffe08a",big=1.): words.append([s,0.,col,big,randf_range(-.12,.12)])

func on_did(what,data):
	if mode=="title": return
	audio.hear(what,data)
	match what:
		"trick":
			# 같은 묘기만 되풀이하면 점수가 줄어든다.
			base+=int(data[1]*[1.,.6,.35,.15][mini(3,combo.count(data[0]))])
			combo.append(data[0])
			rest=0.
			if combo.size()>9: combo.pop_front()
			rider.spirit=minf(100.,rider.spirit+4.)
			fight.fill(2.5)
			story.trick()
			if combo.size()%4==0: crowd.cheer()
		"push":
			kick=maxf(kick,.16)
			puff(rider.pos-rider.ahead*.4,2,Color("d8d0ea"),1.4,.16)
		"hurt":
			shout("으악!","ff7a7a",1.4)
			shake=.9
			stop=.1
			combo.clear()
			base=0
			buzz(120)
			hero.play("hit")
			hero.sting=.8
			puff(rider.pos+Vector3(0,.7,0),12,Color("b08aff"),5.,.26)
		"bail":
			shout(["데구르르!","쿵!","우다다!"][data],"ffb04a",1.4)
			shake=.7
			buzz(80)
			combo.clear()
			base=0
			hero.sting=.7
			puff(rider.pos+Vector3(0,.3,0),12,Color("d8d0ea"),4.,.28)
			fight.fret()
			story.chat("bail")
		"rail":
			combo.append(data+" 타기")
			base+=150
			rest=0.
			fight.fill(2.5)
			stop=maxf(stop,.03)
			kick=maxf(kick,.35)
			shout(["촤아악!","끼이익!","스르륵!"][randi()%3] if data in rider.SKY else rider.GRINDS[rider.grind_kind]+"!","9ff2ff")
		"land":
			story.landed(data)
			if rider.perfect:
				# 딱 맞춰 내렸다: 속도를 잃지 않고 튀어 나간다.
				rider.perfect=false
				perfects+=1
				fight.dinged()
				var f=rider.v.normalized() if rider.v.length()>1. else rider.ahead
				rider.v=f*minf(rider.v.length()+6.,rider.FAST)
				rider.spirit=minf(100.,rider.spirit+15.)
				fight.fill(6.)
				combo.append("딱 착지")
				base+=200
				rest=0.
				slowmo=maxf(slowmo,.28)
				shout("딱!","7ff4ff",1.8)
				audio.hit("ready",-7.,1.4)
				hero.glad=.8
				story.chat("perfect")
				fight.rings.append([rider.pos+rider.n*.1,rider.n,0.,.4,4.,"7ff4ff",.3])
				burst(rider.pos+Vector3(0,.3,0),1.3,Color("7ff4ff"))
				data=minf(data,.4)
			if rider.on_wall(): hero.plant=.55
			hero.ollie=9.
			shake=maxf(shake,data*.7)
			puff(rider.pos,int(3+data*10),Color("d8d0ea"),1.5+data*4.,.24)
			hero.thump=clampf(data*1.6,.2,1.)
			if data>.45: stars(rider.pos+rider.n*.08-rider.ahead*.4,4+int(data*7.),-rider.ahead+Vector3.UP*.4)
			if data>.85 and rider.n.y>.9:
				impact.crater(rider.pos,.85)
				audio.hit("crunch",-9.,1.1)
				shake=maxf(shake,.8)
			if combo.size()>=3 and data<.62 and randf()<.6: hero.play("nose" if randf()<.5 else "yes")
			if data>.45:
				fight.rings.append([rider.pos+rider.n*.08,rider.n,0.,.32,1.6+data*2.4,"ffffff",.22])
				if data>.62:
					stop=maxf(stop,.045)
					buzz(25)
					shout("쿵!","fff3d6",1.2)
					if randf()<.55 and rider.v.length()>5. and rider.bail<=0.:
						# 넘어질 뻔했지만 버틴다.
						hero.wob=.95
						shout("휘청!","ffb04a",1.1)
						audio.hit("skid",-8.)
						combo.append("버티기")
						base+=60
					elif not hero.act in ["hit"]: hero.play("land")
		"jump":
			puff(rider.pos,4,Color("d8d0ea"),1.6,.18)
			hero.pop=1.
			hero.ollie=0.
			fight.pal_hop=1.
			fight.upper()
			if data:
				hero.plant=.3
				shout("탓!","fff3d6")
		"twice":
			story.again_jump()
			smear=.5
			puff(rider.pos,14,Color("7fe8ff"),4.,.24)
			shout("훅!","9ff2ff")
		"boost":
			puff(rider.pos,16,Color("7fe8ff"),4.,.28)
			shout("질주!","9ff2ff",1.5)
			fight.rings.append([rider.pos+Vector3(0,.8,0),rider.ahead,0.,.35,3.4,"7ff4ff",.35])
			kick=1.
			smear=1.
			stop=maxf(stop,.05)
			buzz(35)
			shake=.55
			hero.shout=.5
		"pad":
			puff(rider.pos,22,Color("7fe8ff"),6.,.32)
			shout("으라차차!","ffd257",1.5)
			hero.shout=.7
			shake=.4
		"flip":
			hero.shout=.35
			fight.copy(rider.trick)
			story.flipped()
		"back": tell("파트너가 건져 줬다!")
		"empty": tell("기운이 모자라! 묘기로 채우자")
		"grind":
			base+=int(ceil(data*6.))
			rest=0.
			rider.spirit=minf(100.,rider.spirit+data*.5)
			if randf()<.6: puff(rider.pos,1,Color("7fe8ff") if randf()<.6 else Color("ffd257"),3.,.12,.35)

# 이은 수만큼 곱한다. 열둘까지.
func many(): return clampi(combo.size(),1,12)

func tell(s,who=""):
	from_=who
	audio.hit("sms",-13.)
	note=s
	note_t=2.6

func start():
	if mode!="title": return
	mode="play"
	timed=false
	reset()
	free_look=0.
	audio.begin()
	tell("검은 신호가 동네를 물들였어! 파트너랑 색을 되찾자")
	if not story.seen.has("open"):
		story.seen["open"]=true
		story.save()
		cinema.opening()

# 처음 화면에서 오프닝 다시 보기
func show_opening():
	audio.begin()
	mode="play"
	cinema.opening(func(): home())

# 3분 한 판: 같은 자리에서 시작해 점수만 겨룬다.
func start_timed():
	audio.begin()
	mode="play"
	timed=true
	left=180.
	score=0
	best=0
	perfects=0
	combo.clear()
	base=0
	got.clear()
	fight.clear()
	fight.kills=0
	fight.boss_due=14
	fight.gauge=30.
	fight.ult=0.
	fight.stage=1
	fight.power=0.
	fight.spawn_t=1.5
	story.call=null
	story.chief_zone=-1
	rider.spirit=60.
	reset()
	free_look=0.
	ghost_run.begin()
	tell("3분 동안 신나게! 기록에 도전하자")
	shout("출발!","ffe14a",2.)

func home():
	mode="title"
	timed=false
	fight.clear()
	fight.stage=1
	fight.gauge=20.
	story.call=null
	story.chief_zone=-1
	combo.clear()
	base=0
	score=0
	got.clear()
	words.clear()
	pops.clear()
	fx.clear()
	note_t=0.
	reset()
	rider.ahead=Vector3.BACK
	rider.pos=Vector3(-3,0,36)
	ghost_run.ask()

func finish():
	score+=base*many()
	combo.clear()
	base=0
	menu.res={"score":score,"best":ghost_run.finish(score)}
	audio.hit("evolve",-4.)
	fight.clear()
	mode="end"
	menu.show_("result")

func keys():
	var a=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return a.limit_length()

func _process(delta):
	step(minf(delta,.1))

func step(real):
	if cinema.on:
		cinema.run(real)
		audio.run(real)
		story.save_tick(real)
		hud.queue_redraw()
		return
	if menu.open!="":
		# 가방을 여는 동안 놀이는 멈춘다.
		rider.wish=Vector3.ZERO
		audio.run(real)
		story.save_tick(real)
		hud.queue_redraw()
		menu.queue_redraw()
		return
	# 때린 순간에는 거의 멈추고, 진화할 때는 느리게 흐른다.
	stop=maxf(0.,stop-real)
	slowmo=maxf(0.,slowmo-real)
	mono=maxf(0.,mono-real)
	push_cam=push_cam*exp(-real*9.)
	pace_now=.06 if stop>0. else (.25 if slowmo>.25 else 1.-.75*slowmo/.25)
	if fight.staged: pace_now=1.     # 필살기 무대에서는 동네가 쉬고 장면만 제 속도로 흐른다
	kick=move_toward(kick,0.,real*3.2)
	var delta=real*pace_now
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
		if not fight.staged:
			for i in n: rider.tick(delta/n)
	touch_things(delta)
	impact.run(delta,real)
	place(delta)
	hours(delta)
	season(delta)
	flash_look()
	fight.run(delta)
	props.run(delta)
	story.run(delta,real)
	base_.run(delta)
	ghost_run.run(delta)
	if timed and mode=="play":
		var was=left
		left-=real
		if left<10. and ceili(left)!=ceili(was): audio.hit("clap",-8.,1.5)
		if left<=0.: finish()
	crowd.run(delta)
	trains(delta)
	watch(real,delta)
	if fight.staged: fight.duo.run(1.-fight.fin/fight.FIN)
	else: fight.pals[fight.stage].direct(cam_at,fight.stage)
	var wash=Vector3(1.,.997,.978)*when.x+Vector3(1.,.913,.86)*when.y+Vector3(.86,.91,1.)*when.z
	for actor in [hero.doll,fight.pals[fight.stage]]: actor.shade("wash",wash)
	tally(real)
	draw_fx(delta)
	neon(delta)
	audio.run(real)
	speed_watch(real)
	hud.queue_redraw()

# 벚꽃, 소나기, 첫눈이 하루에 한 번씩 지나간다.
func season(dt):
	var p=fposmod(clock,300.)
	var w=func(a,b): return smoothstep(a,a+6.,p)*(1.-smoothstep(b-6.,b,p))
	var petal=w.call(24.,84.)
	rainy=w.call(112.,166.)
	snowy=w.call(204.,276.)
	var now="벚꽃" if petal>.1 else ("소나기" if rainy>.1 else ("첫눈" if snowy>.1 else ""))
	if now!=weather:
		weather=now
		if mode=="play" and now!="" and not cinema.on: tell({"벚꽃":"벚꽃이 날린다! 봄이다","소나기":"소나기다! 물웅덩이로 첨벙!","첫눈":"첫눈이다! 소원 빌어!"}[now])
		if mode=="play" and now!="": story.chat(now)
	sky.visible=weather!="" and mono<=0.
	var m=sky.material_override
	m.set_shader_parameter("now",Vector3(rainy,petal*.9 if rainy<=0. else 0.,snowy))
	m.set_shader_parameter("eye",cam_at)
	Kit.CEL.set_shader_parameter("rain",rainy)
	Kit.CEL.set_shader_parameter("snow",smoothstep(212.,240.,p)*(1.-smoothstep(276.,296.,p)))
	air.ambient_light_energy*=1.-.16*rainy
	sun.light_energy*=1.-.45*rainy
	# 장소마다 다른 색: 시장은 주황, 옥상은 파랑, 고가 밑은 보라
	var o=rider.pos
	var goal=Vector3.ONE
	if absf(o.z-49.)<5. and o.y<6.: goal=Vector3(.95,.82,1.20)
	elif o.y>4. and (rider.on_roof or rider.state=="rail" and o.y>7.) and o.y-ground_y>2.6: goal=Vector3(.82,.98,1.22)
	elif o.z>52. or o.z<-40. and absf(o.x)<30.: goal=Vector3(1.18,1.00,.78)
	tint=tint.lerp(goal,1.-exp(-dt*2.2))
	film.material.set_shader_parameter("place",tint)
	var q=Vector3.ONE.lerp(tint,.55 if fine else .9)
	var c=air.ambient_light_color
	air.ambient_light_color=Color(c.r*q.x,c.g*q.y,c.b*q.z)
	# 물웅덩이를 지나면 물이 튄다.
	wade-=dt
	if mode=="play" and rider.state=="ground" and rider.n.y>.97 and not rider.on_roof and rider.v.length()>4. and puddle(o):
		story.splashed()
		if wade<=-.25: audio.hit("splash",-9.,randf_range(.9,1.15))
		if wade<=0.:
			wade=.05
			var side=rider.ahead.cross(Vector3.UP)
			for i in [-1.,1.,0.]:
				fling(o+side*i*.25,(side*i*1.6+Vector3.UP*randf_range(1.3,2.4)-rider.ahead*.5)*minf(2.6,rider.v.length()*.14),.42,randf_range(.12,.24),Color("dff4ff") if i else Color("a8dcf4"),2,3)

var ground_y=0.
func rnd2(x,y):
	x=fposmod(x*.1031,1.)
	y=fposmod(y*.1030,1.)
	var d=x*(y+33.33)+y*(x+33.33)
	x+=d
	y+=d
	return fposmod((x+y)*x*7.13+y,1.)
func noise2(x,y):
	var i=floorf(x)
	var j=floorf(y)
	var f=x-i
	var g=y-j
	f=f*f*(3.-2.*f)
	g=g*g*(3.-2.*g)
	return lerpf(lerpf(rnd2(i,j),rnd2(i+1.,j),f),lerpf(rnd2(i,j+1.),rnd2(i+1.,j+1.),f),g)
func puddle(o): return noise2(o.x*.16+3.,o.z*.16+3.)*.62+noise2(o.x*.47,o.z*.47)*.38>.54-.05*rainy

# 마지막 한 방: 배경은 하얗게 비우고 인물만 먹으로 남긴다.
var blank=false
func flash_look():
	var on=mono>0.
	film.visible=fine or on
	film.material.set_shader_parameter("mono",(1. if mono>.085 else 2.) if on else 0.)
	if on:
		air.background_color=Color.WHITE
		air.fog_light_color=Color.WHITE
	if on!=blank:
		blank=on
		Kit.CEL.set_shader_parameter("blank",1. if on else 0.)
		dome.visible=not on

# 낮, 노을, 밤이 천천히 돈다. 한 바퀴 5분.
var air
var dim=0.
var when=Vector3(1,0,0)
var clock=20.
func hours(dt):
	clock+=dt
	pollen.position=Vector3(floorf(rider.pos.x/22.)*22.,rider.pos.y,floorf(rider.pos.z/22.)*22.)
	pollen.visible=fine and not cinema.on and rainy<.5 and mode=="play"
	var p=fposmod(clock/300.,1.)
	var dusk=smoothstep(.30,.40,p)*(1.-smoothstep(.52,.62,p))+smoothstep(.90,.95,p)*(1.-smoothstep(.95,1.,p))*.7
	var night=smoothstep(.52,.62,p)*(1.-smoothstep(.90,.96,p))
	when=Vector3(maxf(0.,1.-dusk-night),dusk,night)
	pollen.material_override.set_shader_parameter("evening",night+dusk*.6)
	var mix3=func(a,b,c): return Color(a)*when.x+Color(b)*when.y+Color(c)*when.z
	air.ambient_light_color=mix3.call("c4d2ea","b8a4c8","9aa6e6")
	air.ambient_light_energy=.74*when.x+.80*when.y+.82*when.z
	sun.light_color=mix3.call("fff0cc","ffbe84","d8e0ff")
	sun.light_energy=(.50*when.x+.54*when.y+.42*when.z)*(1. if fine else 2.6)
	var morning=smoothstep(.92,1.,p)+1.-smoothstep(.0,.14,p)
	var late=smoothstep(.20,.41,p)*(1.-smoothstep(.44,.61,p))
	var evening=smoothstep(.45,.57,p)*(1.-smoothstep(.57,.72,p))
	var far_=mix3.call("cfe6ea","f0a47e","5a56a0").lerp(Color("eeecdd"),.64*morning).lerp(Color("a486c0"),evening*.66).lerp(Color("94a8c0"),rainy*.55)
	air.fog_light_color=far_
	air.background_color=far_
	var lamp=clampf(when.y*.75+when.z,0.,1.)
	blaze=maxf(0.,blaze-dt)
	if blaze>0.: lamp=maxf(lamp,minf(1.,blaze*2.))
	var C=Kit.CEL
	Kit.INK.set_shader_parameter("far_tone",Vector3(far_.r,far_.g,far_.b)*.82)
	C.set_shader_parameter("lamp",lamp)
	C.set_shader_parameter("sky_lo",mix3.call("e4f2ee","f6b48a","9a70b0").lerp(Color("fff5d9"),morning).lerp(Color("c699cd"),evening).lerp(Color("bccad7"),rainy*.72))
	C.set_shader_parameter("sky_hi",mix3.call("68b7e9","9085bb","202958").lerp(Color("b6dbef"),morning).lerp(Color("ed9b87"),late*.45).lerp(Color("768aab"),rainy*.7))
	C.set_shader_parameter("dim",0. if fight.staged else dim)
	town.leaf_mat.set_shader_parameter("day",(1.-lamp)*(1.-rainy))
	town.puddles.material_override.set_shader_parameter("lamp",lamp)
	film.material.set_shader_parameter("mood",Vector3(1.04,1.02,.96)*when.x+Vector3(1.10,.97,.90)*when.y+Vector3(.92,.97,1.10)*when.z)
	town.pool_mat.albedo_color=Color(lamp,lamp,lamp)
	dome.material_override.set_shader_parameter("w",when*(1.-dim*.7))

func trains(_dt):
	# 고가 위로 전철이 지나간다.
	var q=fposmod(t,26.)
	var x=-170.+q*30.
	town.train.position=Vector3(x,7.75,49)
	town.train.visible=x<170.
	if x>-60. and x<60. and rider.pos.distance_to(Vector3(clampf(rider.pos.x,x-24,x+24),7.75,49))<16.: shake=maxf(shake,.12)

# 느린 기기에서는 그림자부터 끈다.
func speed_watch(delta):
	if mode!="play" or not fine: return
	slow=slow+delta if delta>.036 else maxf(0.,slow-delta*.7)
	if slow>2.5:
		fine=false
		sun.shadow_enabled=false
		town.puddles.visible=false
		town.leaves.visible=false
		Kit.CEL.set_shader_parameter("worn",0.)
		sky.multimesh.visible_instance_count=170
		Kit.CEL.set_shader_parameter("wet",0.)
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		if get_window().size.x*get_window().size.y>1.2e6: get_viewport().scaling_3d_scale=.75

func touch_things(delta):
	pad_t-=delta
	var p=rider.pos
	if rider.state=="ground" and not rider.on_roof: ground_y=p.y
	rider.flow=move_toward(rider.flow,minf(4.5,combo.size()*.6),delta*3.)
	for q in town.bounce:
		if pad_t<=0. and rider.state!="rail" and absf(p.y-q[0].y)<.5 and Vector2(p.x-q[0].x,p.z-q[0].z).length()<q[1]:
			pad_t=.5
			rider.pad(17.5)
			audio.hit("boing",-3.,randf_range(.9,1.1))
			combo.append("방방")
			base+=80
			rest=0.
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
		if mode=="play" and (p+rider.up*.7).distance_squared_to(o)<story.reach():
			got[i]=true
			puff(o,12,Color("bff6ff"),3.5,.18)
			rider.spirit=minf(100.,rider.spirit+14.)
			fight.fill(5.)
			base+=50
			story.coins+=1 if i%3==0 and not timed else 0
			audio.wisp(combo.size())
			if got.size()==town.wisps.size():
				tell("번개동 도깨비불을 모두 모았다!")
				shout("완주!","ffd257",2.)
			continue
		var s=1.+sin(t*5.+i)*.07
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,atan2(d.x,d.z)).scaled(Vector3(s,2.-s,s)),o+Vector3(0,sin(t*2.3+i)*.12,0)))

func acting_period():
	if rider.state!="ground" or rider.spin>0. or fight.swing>0. or fight.fin>0. or fight.fun!="" or rider.bail>0.: return 1./24.
	var speed=rider.v.length()
	return 1./(12. if speed<.45 else (16. if speed<6. else 24.))

func place(delta):
	var f=rider.ahead
	var b=Basis(f.cross(rider.up).normalized(),rider.up,-f).orthonormalized()
	hero.transform=Transform3D(b,rider.pos)
	hero.front=mode=="title"
	var looking=hero.off>.85 and mode=="play" and rider.v.length()<.45 and rider.wish.length()<.1 and fight.fun=="" and fight.fin<=0. and fight.danger<.1 and fight.swing<=0. and free_look<=0.
	hero.glance=move_toward(hero.glance,1. if looking else 0.,delta*(1.4 if looking else 5.))
	if hero.glance>.001:
		var local=b.inverse()*(cam_at-rider.pos)
		var aim=atan2(-local.z,local.x)
		hero.rotate_object_local(Vector3.UP,wrapf(aim-.8,-PI,PI)*smoothstep(0.,1.,hero.glance))
	hero.mount=fight.saddle
	if hero.mount>.001:
		hero.position+=Vector3.UP*hero.mount*(1.07+.046*sin(fight.t*11.))
	hero.board.visible=hero.mount<.35
	# Change the drawing cadence, never the physics or follow camera.
	var period=acting_period()
	beat+=delta
	pose_delta+=delta
	if beat>=period:
		hero.view_at=cam_at
		hero.pose(pose_delta,rider)
		pose_delta=0.
		beat=fmod(beat,period)
		if hero.drag_:
			hero.drag_=false
			if mode=="play": audio.hit("drag",-12.)
		if hero.catch_:
			hero.catch_=false
			audio.hit("catch",-6.,randf_range(.95,1.1))
	smear=maxf(0.,smear-delta*5.)
	var press=hero.thump*hero.thump*cos((1.-hero.thump)*9.)
	hero.scale=Vector3(1.-.16*smear+.10*press,1.-.10*smear-.17*press,1.+.55*smear+.10*press)
	hero.talking=audio.speaking()
	hero.flutter(delta,cam_at,rider.v)
	hero.strokes(delta,cam_at,rider)
	hero.paint.visible=not fight.staged
	# 인물이 건물 그늘에 들면 통째로 어두워진다.
	sun_t-=delta
	if sun_t<=0. and rider.space!=null:
		sun_t=.12
		var a=rider.pos+Vector3(0,1.1,0)
		shady=1. if fine and rider.ray(a,a+sun.global_basis.z*60.)!=null else 0.
	shade_now=move_toward(shade_now,shady*.7,delta*6.)
	for o in [hero.doll]+fight.pals.slice(1):
		o.shade("shaded",shade_now)
		o.shade("lamp",Kit.CEL.get_shader_parameter("lamp"))
		# 해를 등지면 머리카락과 어깨 가장자리가 빛난다.
		o.shade("back_to",sun.global_basis.z)
		o.shade("back_c",Vector3(1.,.93,.74)*.55*when.x+Vector3(1.,.66,.36)*.95*when.y+Vector3(.60,.74,1.)*.55*when.z)
	# 빠른 동작에는 색 잔상이 남는다.
	ghost_t-=delta
	for g in ghosts:
		g.age+=delta
		g.o.visible=g.age<.16 and mode=="play"
		if g.o.visible: g.fade.set_shader_parameter("opacity",.125*(1.-g.age/.16))
	if ghost_t<=0. and mode=="play" and (rider.boost>0. or rider.v.length()>23.):
		ghost_t=.075
		ghost_n=(ghost_n+1)%ghosts.size()
		hero.stamp(ghosts[ghost_n])
	# 착지할 자리
	var buddy=fight.pals[fight.stage]
	paw_shadow.visible=false
	if buddy.visible and fight.stage==1 and fight.nap<=0. and fight.ride_<=0. and fight.perch<=0.:
		var paw=rider.ray(buddy.position+Vector3.UP*.55,buddy.position-Vector3.UP*1.2)
		if paw!=null and paw.normal.y>.5:
			paw_shadow.visible=true
			var size_=clampf(.99-buddy.position.distance_to(paw.position)*.42,.48,.97)
			paw_shadow.transform=Transform3D(Basis(Quaternion(Vector3.UP,paw.normal)).scaled(Vector3.ONE*size_),paw.position+paw.normal*.018)
	shade.visible=true
	if shade.visible:
		var h=rider.ray(rider.pos+Vector3(0,.2,0),rider.pos-Vector3(0,40,0))
		if h==null: shade.visible=false
		else:
			var q=Quaternion(Vector3.UP,h.normal)
			shade.transform=Transform3D(Basis(q).scaled(Vector3.ONE*clampf(1.23-rider.pos.distance_to(h.position)*.05,.5,1.22)),h.position+h.normal*.03)
	if mode=="play":
		var sp=rider.v.length()
		if (sp>9.5 or rider.state=="rail") and t>.5: trail.push_front([rider.pos+rider.up*.1,b.x,0.])
		for q in trail: q[2]+=delta
		while trail.size()>26 or trail.size() and trail[-1][2]>.42: trail.pop_back()
		if rider.state=="ground" and rider.slide>.5 and randf()<.7: puff(rider.pos,1,Color("d8d0ea"),1.4,.22)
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

func watch(real,delta):
	shake=move_toward(shake,0.,real*2.4)
	free_look-=delta
	if mode=="title":
		var a=sin(t*.44)*.085-PI*.5+.88
		var o=rider.pos+Vector3(0,.95,0)
		cam.fov=42.
		# 가로 화면에서는 오른쪽으로 비켜 제목 자리를 낸다.
		var wide=hud.size.x>hud.size.y
		var from=o+Vector3(sin(a),.12,cos(a))*(3.15 if wide else 5.25)
		var s=Vector3(cos(a),0,-sin(a))
		cam.look_at_from_position(from,o-s*(.95 if wide else .293)+Vector3(0,0. if wide else -.128,0))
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
		pitch=lerpf(pitch,clampf(.236-v.y*.011,.10,.5),1.-exp(-delta*1.8))
	survey-=real
	if survey<=0.:
		survey=.24
		var across=Vector3(cos(yaw),0,-sin(yaw))*4.6
		var center=rider.pos+Vector3.UP*1.23
		var walls=float(rider.ray(center,center+across)!=null)+float(rider.ray(center,center-across)!=null)
		lane=lerpf(lane,walls*.5 if free_look<=0. else 0.,.45)
	dist=lerpf(dist,3.24-.34*lane+minf(sp,23.)*.018+float(rider.state!="ground")*.46+(1.25 if fight.stage>=3 else .19*float(fight.stage==2))+1.05*drama,1.-exp(-delta*3.))
	# 크게 뛰면 카메라가 땅으로 내려가 올려다보고, 떨어질 때는 위로 올라간다.
	var big=float(rider.state=="air" and rider.airtime>.28 and rider.pos.y-ground_y>2.6 and not rider.sky and free_look<=0.)
	drama=lerpf(drama,big,1.-exp(-delta*(4.5 if big>drama else 6.)))
	var tilt=drama*clampf(rider.v.y*.045,-.42,.40)
	var o=rider.pos+Vector3(0,1.02+.28*fight.saddle,0)+flat.limit_length(22.)*.046+(rider.n*1.1 if rider.on_wall() else Vector3.ZERO)
	cam_target=cam_target.lerp(o,1.-exp(-delta*14.)) if cam_target.distance_to(o)<9. else o
	var portrait=hud.size.y>hud.size.x
	if portrait and fight.pal_at.distance_to(rider.pos)<4. and free_look<=0.:
		var right=Vector3(cos(yaw),0,-sin(yaw))
		var lateral=clampf((fight.pal_at-rider.pos).dot(right),-1.4,1.4)
		cam_target+=right*(lateral*.32-(cam_target-rider.pos).dot(right))*(1.-exp(-real*16.))
	var hit_zoom=smoothstep(.0,.19,fight.accent)*float(free_look<=0. and fight.fin<=0.)
	var pit=pitch-tilt-.028*hit_zoom-.045*hero.glance-.034*lane
	var chase=smoothstep(1.,9.,sp)*float(free_look<=0.)
	var dirv=Vector3(sin(yaw)*cos(pit),sin(pit),cos(yaw)*cos(pit))
	focus_pair=lerpf(focus_pair,float(fight.fun!="" and free_look<=0. and fight.fin<=0.),1.-exp(-real*5.))
	if focus_pair>.005:
		var pair_center=rider.pos.lerp(fight.pal_at,.45)+Vector3.UP*(.91+.14*(fight.stage-1))
		cam_target=cam_target.lerp(pair_center,focus_pair*.42)
		dirv=dirv.rotated(Vector3.UP,focus_pair*.63)
	dirv=dirv.rotated(Vector3.UP,(.17-.07*lane)*chase*(1.-focus_pair))
	var far_=dist-.33*hit_zoom-.56*focus_pair+.22*float(portrait)+.04*hero.glance
	var h=rider.ray(cam_target,cam_target+dirv*(dist+.3))
	if h!=null: far_=maxf(1.4,cam_target.distance_to(h.position)-.35)
	near_=far_ if far_<near_ else lerpf(near_,far_,1.-exp(-delta*4.))
	var from=cam_target+dirv*near_
	cam.look_at_from_position(from,cam_target+Vector3(0,.15,0))
	var port=hud.size.y>hud.size.x
	cam.fov=lerpf(cam.fov,-4.*hit_zoom-5.*focus_pair+(67. if port else 56.)+clampf(sp-6.,0.,18.)*.33+(2. if rider.boost>0. else 0.),1.-exp(-delta*5.))
	if fight.fin>0.:
		# 필살기: 앞에서 당겨 잡고, 둘레를 돌다가, 한 방에 뒤로 물러난다.
		var f=1.-fight.fin/fight.FIN
		var o3=rider.pos+Vector3(0,1.25,0)
		var a=yaw+PI-.55+f*2.4 if f<.62 else yaw+.25
		var d=(lerpf(2.4,4.2,smoothstep(.1,.6,f)) if f<.62 else lerpf(5.,8.5,smoothstep(.62,.8,f)))*(1.25 if port else 1.)*([0.,.85,1.05,1.5,1.2][fight.stage] if f<.62 else 1.)
		if f<.62: o3=o3.lerp(fight.pal_at+Vector3(0,fight.WAIST[fight.stage],0),.5)
		var y=lerpf(-.35,.5,smoothstep(0.,.6,f)) if f<.62 else 2.2
		var at_=o3+Vector3(sin(a)*d,y,cos(a)*d)
		var block=rider.ray(o3,at_)
		if block!=null: at_=block.position+(o3-at_).normalized()*.3
		var back=smoothstep(.90,1.,f)
		from=at_.lerp(from,back)
		cam.look_at_from_position(from,(o3-Vector3(sin(yaw),0,cos(yaw))*(0. if f<.62 else 2.)).lerp(cam_target+Vector3(0,.15,0),back))
	if impact.focus_t>0. and fight.fin<=0. and not cinema.on:
		var near_view=impact.view(from,cam_target+Vector3(0,.15,0))
		from=near_view[0]
		cam.look_at_from_position(from,near_view[1])
	if push_cam.length()>.01:
		from+=push_cam
		cam.position=from
	cam.rotate_object_local(Vector3.FORWARD,rider.lean*.05+drama*.10*signf(rider.lean+.01)+(.05 if rider.boost>0. else 0.))
	cam.fov=clampf(cam.fov+kick*real*46.,30.,112.)
	if shake>0.:
		var c=Time.get_ticks_msec()*.001
		cam.h_offset=sin(c*71.)*shake*.071
		cam.v_offset=sin(c*83.)*shake*.084
	cam_at=from
	dome.position=from
var cam_target=Vector3(0,1,30)
var focus_pair=0.
var lane=0.
var survey=0.
var near_=5.

func tally(delta):
	note_t-=delta
	for w in words: w[1]+=delta
	for p in pops: p[2]+=delta
	pops=pops.filter(func(p): return p[2]<(p[6] if p[5] else .7))
	words=words.filter(func(w): return w[1]<.85)
	if words.size()>4: words=words.slice(-4)
	if rider.state=="ground" and not rider.on_wall() and rider.manual<=0.: rest+=delta
	else: rest=minf(rest,.0)
	if combo.size()+base>0 and rest>1.1:
		var win=base*many()
		score+=win
		if win>best: best=win
		last=[win,combo.size(),0.]
		if combo.size()>=4: story.chat("win")
		if combo.size()>=5: fight.high_five()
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
		var k=f[2]/f[3]
		var size=f[4]*(1.+.25*k if f[6]!=2 else 1.-k*k)
		if f[6]==0 and f[0].distance_to(rider.pos)<5.: size*=.40
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*size),f[0]))
		mm.set_instance_color(i,f[5])
		mm.set_instance_custom_data(i,Color(f[6]*8+(mini(7,int(k*8.)) if f[6]!=2 else f[7]),f[8]+(f[2]*6. if f[6]==2 else 0.),0,0))

# 가장 가까운 네온이 주인공과 파트너의 둘레에 비친다.
var pose_delta=0.
var beat=0.
var film
var ghosts=[]
var ghost_t=0.
var ghost_n=0
var lamp_t=0.
var rim=Color(0,0,0,0)
var rim_goal=Color(0,0,0,0)
var rim_at=Vector3.ZERO
func neon(delta):
	lamp_t-=delta
	if lamp_t<=0.:
		lamp_t=.12
		var best=0.
		rim_goal=Color(1.,.95,.85,.25)
		for g in town.glowing:
			var d=g[0].distance_to(rider.pos)
			var k=(.15+.85*(when.y*.7+when.z))*g[3]*clampf(1.6-d/(g[1]+5.),0.,1.)
			if k>best:
				best=k
				rim_goal=Color(g[2].r,g[2].g,g[2].b,clampf(k*1.5,.35,1.))
				rim_to=g[0]+Vector3(0,2.6,0)
		if best<=0.: rim_to=rider.pos+Vector3(6,9,-20)
	rim=rim.lerp(rim_goal,1.-exp(-delta*7.))
	rim_at=rim_at.lerp(rim_to,1.-exp(-delta*7.))
	for o in [hero.doll,fight.pals[fight.stage]]:
		o.shade("rim",rim)
		o.shade("rim_at",rim_at)
var rim_to=Vector3.ZERO

func press_jump():
	if cinema.on: return cinema.skip()
	if menu.open!="": return
	if mode=="title": return start()
	fight.parry()
	rider.want=.14
	rider.hold=true

func press_pal():
	if cinema.on: return cinema.skip()
	if mode=="play" and menu.open=="": fight.evolve()

func press_trick():
	if cinema.on: return cinema.skip()
	if mode!="play" or menu.open!="": return
	if fight.parry(): return
	# 땅에 닿기 직전에 누르면 딱 착지
	if rider.state=="air" and rider.v.y<-3. and rider.airtime>.3:
		var t_=.17*story.eye()
		var h=rider.ray(rider.pos+Vector3(0,.3,0),rider.pos+rider.v*t_-Vector3(0,.1,0))
		if h!=null and h.normal.y>.35:
			rider.perfect=true
			return
	rider.flip()

func _unhandled_key_input(e):
	if not e is InputEventKey or e.echo: return
	if e.keycode in [KEY_SPACE,KEY_ENTER]:
		if e.pressed: press_jump()
		else: rider.hold=false
	elif e.pressed:
		if cinema.on: return cinema.skip()
		if e.keycode in [KEY_TAB,KEY_B,KEY_ESCAPE] and mode=="play":
			if menu.open=="bag": menu.close()
			else: menu.show_("bag")
			return
		if menu.open!="": return
		if mode=="title":
			if e.keycode in [KEY_T,KEY_3]: start_timed()
			else: start()
			return
		match e.keycode:
			KEY_SHIFT,KEY_J,KEY_E: press_trick()
			KEY_K,KEY_F,KEY_Q: press_pal()
			KEY_R: reset()
			KEY_M: audio.toggle()
