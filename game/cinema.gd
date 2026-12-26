extends Node3D
# 장면 연출: 오프닝, 첫 진화 이야기 셋, 진화 장면, 대장 소개, 다음 이야기. 도는 동안 놀이는 멈춘다.
# 장면 하나는 [길이, 함수 이름, 자막들]. 자막은 [나오는 때, 말하는 이, 말]. 이야기와 인물은 모두 이 게임의 것이다.
const Doll=preload("res://doll.gd")
const Kit=preload("res://kit.gd")
const O=Vector3(0,-300,0)      # 진화 장면을 찍는 빈 무대
const SPOT=Vector3(-22.2,0,59.5) # 처음 만난 문방구 앞
var game
var on=false
var list=[]
var no=0
var at=0.
var T=0.
var first=true
var after
var keep={}
var star          # 연기하는 주인공
var stage_n=2
var from_n=1
var again=false
var line=null
var line_t=0.
var white=0.
var black=0.
var memory=0.
var card=[]       # 이름판 [작은 글, 큰 글, 나온 뒤 시간]
var slam=[]       # 크게 박히는 이름 [글, 시간]
var logo=0.
var backdrop
var silk=MeshInstance3D.new()
var box
var lamp=[]
var talk_t=0.
var instant=DisplayServer.get_name()=="headless"  # 자동 시험에서는 장면을 건너뛴다
var piece=0
var people=[]
var kind=""

func setup(g):
	game=g
	backdrop=MeshInstance3D.new()
	var s=SphereMesh.new()
	s.radius=40.
	s.height=80.
	backdrop.mesh=s
	backdrop.material_override=ShaderMaterial.new()
	backdrop.material_override.shader=load("res://backdrop.gdshader")
	backdrop.material_override.render_priority=-90
	backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(backdrop)
	silk.mesh=ImmediateMesh.new()
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	silk.material_override=m
	silk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	silk.custom_aabb=AABB(Vector3(-500,-500,-500),Vector3(1000,1000,1000))
	add_child(silk)
	var k=Kit.new()
	k.hard=false
	# 젖은 종이 상자
	for q in [[Vector3(0,0,-.26),Vector3(.72,.34,.04)],[Vector3(0,0,.26),Vector3(.72,.34,.04)],[Vector3(-.34,0,0),Vector3(.04,.34,.52)],[Vector3(.34,0,0),Vector3(.04,.34,.52)],[Vector3(0,0,0),Vector3(.70,.03,.52)]]: k.box(q[0],q[1],"c89a62",5)
	k.box(Vector3(0,.30,.36),Vector3(.70,.03,.20),"d8aa70",5)
	box=k.node()
	add_child(box)
	for i in 14:
		k=Kit.new()
		k.hard=false
		k.box(Vector3(0,-.09,0),Vector3(.09,.18,.025),["d8dcec","ff8ab8","3a3448","8fd0ff"][i%4],0)
		k.box(Vector3(0,.0,.02),Vector3(.07,.08,.01),"fff6c8",9)
		k.ink=0.
		k.ball(Vector3(0,.04,.03),.16,"fff0b0",9,8,6)
		var o=k.node()
		add_child(o)
		lamp.append(o)
	# 색이 바뀌기 전에 미리 만들어 둔다.
	star=Doll.new()
	add_child(star)
	star.dress(game.hero.LOOK,true,false)
	hide_()

func hide_():
	for q in [backdrop,box]+lamp: q.visible=false
	silk.mesh.clear_surfaces()
	if star!=null: star.visible=false

# ---------- 틀고 끄기
func open(shots,then=null):
	if on: finish()
	after=then
	if instant:
		done()
		return
	on=true
	list=shots
	no=0
	at=0.
	T=0.
	first=true
	line=null
	white=0.
	black=1.
	card=[]
	slam=[]
	logo=0.
	var R=game.rider
	keep={"clock":game.clock,"yaw":game.yaw,"fov":game.cam.fov,"note":game.note_t}
	for q in ["pos","v","state","ahead","up","n","boost","spin","slide","lean","squash","line","airtime","where","pace","twice"]: keep["r_"+q]=R.get(q)
	keep.stage=game.fight.stage
	game.fight.bun.visible=false
	game.fight.saddle=0.
	game.hero.mount=0.
	game.hero.board.visible=true
	for i in range(1,5): game.fight.pals[i].held=false
	keep.hidden=[]
	for f in game.fight.foes:
		if f.o.visible:
			keep.hidden.append(f.o)
			f.o.visible=false
	for d in game.crowd.all: d.o.visible=false
	game.fight.zap.visible=false
	game.shade.visible=false
	game.trail.clear()
	game.trail_mesh.mesh.clear_surfaces()
	game.fx.clear()
	game.draw_fx(0.)
	game.words.clear()
	game.pops.clear()
	game.ghost_run.body.visible=false
	for g in game.ghosts: g.o.visible=false
	for m in game.story.marks: m[0].visible=false
	game.stick=Vector2.ZERO
	R.hold=false
	game.stop=0.
	game.mono=0.
	game.flash_look()
	clear_stage()

func clear_stage():
	hide_()
	game.hero.visible=false
	for i in range(1,5):
		var p=game.fight.pals[i]
		p.visible=false
		p.scale=Vector3.ONE
		p.held=false
		p.shade("tint",Color(0,0,0,0))
		p.shade("flash",0.)
		for j in p.rest.size(): p.put(j)
	for d in people: d.o.visible=false
	people=[]
	for f in game.fight.foes:
		f.o.shade("tint",Color(0,0,0,0))
		if not f.on or on: f.o.visible=false

func done():
	var q=after
	after=null
	if q!=null: q.call()

func finish():
	if not on: return
	on=false
	clear_stage()
	var R=game.rider
	for k in keep: if k.begins_with("r_"): R.set(k.substr(2),keep[k])
	game.clock=keep.clock
	game.yaw=keep.yaw
	game.cam.fov=keep.fov
	game.cam.h_offset=0.
	game.cam.v_offset=0.
	for o in keep.hidden: o.visible=true
	game.hero.visible=true
	game.hero.prev=null
	game.hero.front=false
	game.fight.zap.visible=true
	game.fight.pals[game.fight.stage].visible=true
	memory=0.
	white=0.
	black=0.
	line=null
	card=[]
	slam=[]
	logo=0.
	game.film.material.set_shader_parameter("memory",0.)
	game.audio.hush()
	game.cam_target=R.pos+Vector3(0,1.,0)
	game.beat=1.
	done()

# 누르면 넘긴다. 이야기 중이면 진화 장면으로, 그다음은 끝으로.
func skip():
	if not on or T<.5: return
	if kind=="story":
		for i in range(no,list.size()):
			if list[i][1] in ["e_call","oath","e_start"] and i>no:
				no=i
				at=0.
				T=0.
				kind="evo"
				line=null
				first=true
				clear_stage()
				return
	finish()

func run(real):
	if not on: return
	T+=real
	at+=real
	talk_t-=real
	line_t+=real
	for q in [card,slam]: if q.size(): q[-1]+=real
	black=maxf(0.,black-real*2.8)
	white=maxf(0.,white-real*1.9)
	var q=list[no]
	if at>=q[0]:
		at-=q[0]
		no+=1
		first=true
		line=null
		card=[]
		if no>=list.size(): return finish()
		q=list[no]
		clear_stage()
	var k=clampf(at/q[0],0.,1.)
	game.t+=real
	call(q[1],k,real)
	first=false
	for s in q[2]:
		if at>=s[0] and at-real<s[0]:
			line=[s[1],s[2]]
			line_t=0.
			talk_t=.10*s[2].length() if s[1]!="" else 0.
	game.film.material.set_shader_parameter("memory",memory)
	game.props.peek(game.cam_at)

# ---------- 도구
func look(a,b,fov=38.):
	var tall=game.hud.size.y>game.hud.size.x
	game.cam.fov=minf(100.,fov*(1.55 if tall else 1.))
	game.cam.h_offset=0.
	game.cam.v_offset=0.
	game.cam.look_at_from_position(a,b)
	game.cam_at=a
	game.dome.position=a
	backdrop.position=a
	backdrop.material_override.set_shader_parameter("asp",game.hud.size.x/maxf(1.,game.hud.size.y))

func env(clock,clean=true,dark=0.):
	game.clock=clock
	game.dim=dark
	game.hours(0.)
	game.season(0.)
	if clean: Kit.CEL.set_shader_parameter("zone",[Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])

func ink_town(w):
	# 온 동네가 물든 모습
	Kit.CEL.set_shader_parameter("zone",[Vector4(0,0,140.*w,1.),Vector4.ZERO,Vector4.ZERO])

func beat12(t): return floorf(t*12.)/12.

func hero_(clip_,pos,dir,cell=0,mouth=0,size=1.05,sit=false,t0=0.):
	star.visible=true
	star.position=pos
	star.scale=Vector3.ONE*size
	star.rotation=Vector3(0,atan2(-dir.z,dir.x),0)
	star.sway=Vector3(sin(T*2.1)*.05,0,cos(T*1.7)*.04)
	star.apply(Doll.fit(Doll.clip(clip_,beat12(T+t0)),sit,Doll.LEG))
	if talk_t>0. and line!=null and line[0]=="솔이": mouth=[1,5,2,9,1,3][int(T*11.)%6]
	star.face(game.cam_at,cell if fmod(T,3.1)>.14 or cell!=0 else 1,mouth,Vector2.ZERO,0.)

func pal_(n,pos,dir,cell=0,happy=false,swing=0.,size=1.,sp=0.):
	var F=game.fight
	var o=F.pals[n]
	o.visible=true
	F.t=beat12(T)
	F.ear=Vector3.ZERO
	F.pose_pal(o,n,sp,swing,happy)
	o.position=pos
	o.scale=Vector3.ONE*size
	o.rotation=Vector3(0,atan2(dir.x,dir.z),0)
	if talk_t>0. and line!=null and line[0]==F.NAMES[n] and int(T*9.)%2: cell=[3,3,2,3,0][cell]
	# 4는 슬픈 얼굴: 파트너마다 따로 그린 칸
	o.shade("cell",float(cell if fmod(T,2.7)>.13 or cell!=0 else 1) if cell<4 else float(20+n-1-(n-1)*4))
	o.shade("gaze",Vector2.ZERO)
	o.direct(game.cam_at,n)
	return o

func neighbor(i,pos,dir,clip_):
	var d=game.crowd.all[i%game.crowd.all.size()]
	d.o.visible=true
	d.o.position=pos
	d.o.rotation.y=atan2(-dir.z,dir.x)
	d.o.apply(Doll.fit(Doll.clip(clip_,beat12(T+i*.37)),false))
	if not d in people: people.append(d)
	return d.o

func shadow_boss(k,pos,dir,size,stain=.66):
	for f in game.fight.foes:
		if f.k==k and not (f.o in keep.get("hidden",[]) and k!="boss"):
			var o=f.o
			o.visible=true
			o.held=false
			o.position=pos
			o.scale=Vector3.ONE*size
			o.rotation=Vector3(0,atan2(dir.x,dir.z),0)
			o.shade("stain",stain)
			game.fight.clean(f,0.)
			for i in o.rest.size(): o.put(i,Vector3(0,.04*sin(T*2.+i),0),Vector3(0,0,.05*sin(T*1.7+i)))
			if k=="boss": for i in [5,6,9,10]: o.put(i,Vector3.ZERO,Vector3.ZERO,Vector3.ONE*.001)
			if f.has("crown"): f.crown.visible=true
			return o

func skate(pos,dir,speed,dt,state="ground",y=0.,extra={}):
	var R=game.rider
	var h=game.hero
	h.visible=true
	h.front=false
	R.pos=pos
	R.ahead=dir
	R.v=dir*speed+Vector3(0,y,0)
	R.up=Vector3.UP
	R.n=Vector3.UP
	R.state=state
	R.boost=0.
	R.slide=0.
	for k in extra: R.set(k,extra[k])
	h.transform=Transform3D(Basis(dir.cross(Vector3.UP).normalized(),Vector3.UP,-dir),pos)
	game.beat+=dt
	if game.beat>=1./24.:
		h.pose(game.beat,R)
		game.beat=0.
	h.doll.shade("shaded",0.)
	h.flutter(dt,game.cam_at,R.v)

func strip(im,pts,w,col,eye):
	for i in pts.size()-1:
		var d=(pts[i+1]-pts[i]).normalized()
		var s=d.cross((eye-pts[i]).normalized()).normalized()
		var a=sin(PI*clampf(float(i)/(pts.size()-1),.02,1.))*w
		var b=sin(PI*clampf(float(i+1)/(pts.size()-1),0.,.98))*w
		im.surface_set_color(col)
		for v in [pts[i]+s*a,pts[i]-s*a,pts[i+1]-s*b,pts[i]+s*a,pts[i+1]-s*b,pts[i+1]+s*b]: im.surface_add_vertex(v)

func ribbons(amount,tight,tall,cols):
	# 몸을 감는 빛의 띠
	var im=silk.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(Color.WHITE)
	for i in 3: im.surface_add_vertex(O)
	for n in 5:
		var pts=[]
		var a0=n*TAU/5.+T*5.
		for i in 22:
			var u=i/21.
			if u>amount: break
			var r=tight*(1.+.35*sin(u*5.+n))
			pts.append(O+Vector3(cos(a0+u*7.)*r,-.1+u*tall+.12*sin(T*6.+n+u*9.),sin(a0+u*7.)*r))
		if pts.size()>2:
			strip(im,pts,.085,Color("1d1222"),game.cam_at)
			var top=[]
			for p in pts: top.append(p+(game.cam_at-p).normalized()*.06)
			strip(im,top,.062,Color(cols[n%cols.size()]),game.cam_at)
	im.surface_end()

func motes(center,n,spread,k,cols):
	# 모여드는 빛 조각
	var im=silk.mesh
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(Color.WHITE)
	for i in 3: im.surface_add_vertex(center)
	for i in n:
		var h=fposmod(sin(i*51.7)*437.5,1.)
		var u=fposmod(h+k,1.)
		var a=i*2.399+u*2.
		var away=(1.-u*u)*spread*(.5+h)
		var o=center+Vector3(cos(a)*away,(h-.4)*away,sin(a)*away)
		var z=(game.cam_at-o).normalized()
		var x=z.cross(Vector3.UP).normalized()*(.018+.028*u)*clampf(o.distance_to(game.cam_at)*.45,.35,2.5)
		var y=x.cross(z)*1.6
		im.surface_set_color(Color(cols[i%cols.size()]))
		for v in [-x,-y,x,-x,x,y]: im.surface_add_vertex(o+v)
	im.surface_end()

# ---------- 진화
func evolve(n,was):
	stage_n=n
	from_n=was
	var S=game.story
	var new_=not S.seen.has(str(n))
	again=not new_
	var shots=[]
	if new_:
		S.seen[str(n)]=true
		S.save()
		shots+=call("story%d"%n)
	kind="story" if new_ else "evo"
	shots.append([.82,"e_call",[[.08,"솔이",game.fight.NAMES[was]+", 같이 가자!"]]])
	shots.append([.66,"oath",[]])
	if new_: shots+=[[.92,"e_start",[]],[1.04,"e_wrap",[]],[1.52,"e_parts",[]],[.7,"e_eyes",[]],[2.12 if n<4 else 2.3,"e_pose",[]]]
	else: shots+=[[1.7,"e_parts",[]],[.7,"e_eyes",[]],[1.9,"e_pose",[]]]
	open(shots,game.fight.landed_evo)
	if not new_ and on: game.audio.score("evolve8",2.6)

func e_call(k,_dt):
	arena(.1)
	black=0.
	var eye=O+Vector3(.47-.35*k,1.46,1.38-.37*k)
	look(eye,O+Vector3(0,1.34,0),36.)
	star.look=Vector3(1.,.02,-.22).normalized()
	hero_("cast",O,Vector3(.05,0,1),8 if k<.27 else 2,1 if k<.29 else 2,1.04,false,.42-T+k*.24)
	star.look=null
	if first: game.audio.voice("hero_evo",-4.)
	white=.35*smoothstep(.81,1.,k)

func oath(k,_dt):
	if first: game.audio.hit("charge",-5.)
	arena(.2+.7*k)
	white=maxf(0.,(k-.89)*8.)
	black=0.

func colors():
	var fast=game.story.kin!=2
	return [[],[],[Color("0f4a6a") if fast else Color("6a1a4a"),Color("2ad0e0") if fast else Color("ff5a9a"),Color("ffe14a")],[Color("16246a") if fast else Color("5a1a20"),Color("3f7fe8") if fast else Color("e0502a"),Color("ff9ad0") if fast else Color("ffd23f")],[Color("141a4a"),Color("7ff4ff") if fast else Color("ff9a5a"),Color("ffdf7a")]][stage_n]
func tall_(n): return [0.,1.1,1.8,2.9,2.4][n]

func arena(k):
	env(230.)
	Kit.CEL.set_shader_parameter("snow",0.)
	game.sky.visible=false
	backdrop.visible=true
	var m=backdrop.material_override
	var c=colors()
	m.set_shader_parameter("mode",stage_n-1)
	m.set_shader_parameter("k",k)
	for i in 3: m.set_shader_parameter(["a","b","c"][i],Vector3(c[i].r,c[i].g,c[i].b))
	memory=0.

func hue(): game.fight.dress_pals()

func e_start(k,_dt):
	if first:
		game.audio.score("evolve8")
		game.audio.voice("pal%d"%from_n,-4.)
		white=1.
		hue()
	arena(.0)
	var h=tall_(from_n)
	look(O+Vector3(.6-.5*k,h*.55,h*(3.0-1.1*k)),O+Vector3(0,h*.55,0),34.)
	var o=pal_(from_n,O+Vector3(0,.12*sin(k*PI),0),game.cam_at-O,2 if k<.6 else 0,false,0.,1.+.06*sin(k*40.)*k)
	o.shade("tint",Color(1,1,1,.55*smoothstep(.5,1.,k)))
	silk.mesh.clear_surfaces()
	motes(O+Vector3(0,h*.5,0),70,h*2.4,T*1.3,colors())

func e_wrap(k,_dt):
	if first: game.audio.hit("ribbon",-4.)
	arena(.15*k)
	var h=lerpf(tall_(from_n),tall_(stage_n),smoothstep(.4,1.,k))
	var a=k*2.6
	look(O+Vector3(sin(a)*h*2.7,h*(.9-.5*k),cos(a)*h*2.7),O+Vector3(0,h*.5,0),36.)
	var o=pal_(from_n,O,Vector3(sin(k*k*22.),0,cos(k*k*22.)),1,false,0.,1.+.5*smoothstep(.4,1.,k))
	var c=colors()[1].lerp(Color.WHITE,.6)
	o.shade("tint",Color(c.r,c.g,c.b,.55+.45*minf(1.,k*3.)))
	ribbons(smoothstep(0.,.6,k),h*(.55-.22*k),h*1.05,["ffffff","ffe14a","7ff4ff","ff9ad0","b8a0ff"])

const PARTS=[[],[],[[4,5],[2,3],[6,7],[8,9],[10]],[[4,5],[2,3],[6,9],[7,8],[11,12,10]],[[4,5],[2,3,13,14],[15,6],[7,8],[11,12,10],[9]]]
func e_parts(k,_dt):
	# 새 몸이 아래에서 위로 한 조각씩 맞춰진다.
	if first:
		piece=0
		if again: hue()
	arena(.2+.6*k)
	var h=tall_(stage_n)
	var a=lerpf([0.,0.,1.25,-1.36,2.25][stage_n],[0.,0.,-.46,.44,-.76][stage_n],smoothstep(0.,1.,k))
	var y=h*lerpf(.20,.84,smoothstep(.05,.85,k))
	look(O+Vector3(sin(a)*h*1.25,y+h*.08,cos(a)*h*1.25),O+Vector3(0,y,0),36.)
	var o=pal_(stage_n,O,Vector3(0,0,1),1)
	var c=colors()[1].lerp(Color.WHITE,.45)
	var order=PARTS[stage_n]
	for i in order.size():
		var s=clampf((k-(.10+i*.80/order.size()))/.10,0.,1.)
		if i>=piece and s>0.:
			piece=i+1
			game.audio.hit("piece",-5.,.85+.11*i)
			white=maxf(white,.28)
		for b in order[i]:
			var was=o.sk.get_bone_pose_scale(b)
			o.sk.set_bone_pose_scale(b,was*maxf(.001,s*(1.+.5*sin(s*PI))))
	o.direct()
	o.shade("tint",Color(c.r,c.g,c.b,1.-.35*smoothstep(.7,1.,k)))
	ribbons(1.-.8*k,h*.27,h*1.05,["ffffff","ffe14a","7ff4ff"])

func e_eyes(k,_dt):
	if first: game.audio.hit("beat",-2.)
	arena(.85)
	var h=game.fight.EYES[stage_n]
	look(O+Vector3(.10*k,h+.02,(1.23 if stage_n==2 else .9+.25*float(stage_n==3))),O+Vector3(0,h,0),34.)
	var o=pal_(stage_n,O,Vector3(0,0,1),1 if k<.52 else 2)
	o.shade("tint",Color(.04,.03,.10,.72*(1.-smoothstep(.50,.56,k))))
	if k>.52 and white<.5 and k<.60:
		white=.55
		game.audio.hit("lamp",-3.,1.3)

func e_pose(k,_dt):
	var h=tall_(stage_n)
	if first:
		white=1.
		slam=[game.fight.title()+"!",0.]
		game.audio.voice("pal%d"%stage_n,-1.)
		game.audio.hit("final",-7.)
		game.buzz(180)
	arena(1.)
	var q=1.-pow(1.-minf(1.,k*3.),3.)
	var o=pal_(stage_n,O+Vector3(0,.05*sin(T*3.),0),Vector3(.25,0,1),2 if k<.75 else 1,true,maxf(0.,1.-k*5.))
	o.shade("flash",maxf(0.,.8-k*6.))
	var reveal=game.fight.Motion.sample(game.fight.Motion.REVEAL.slice((stage_n-2)*4,(stage_n-1)*4),k)
	o.position+=Vector3(0,reveal.y,reveal.w)
	o.rotation.x+=reveal.x*.42
	o.rotation.y+=reveal.z
	o.emote(0.,clampf(.12+reveal.y*2.,.05,1.),.8)
	var beat=sin(PI*smoothstep(.05,.48,k))
	match stage_n:
		2:
			o.position.z+=.32*beat
			o.rotation.x-=.22*beat
			o.emote(0.,beat,.84)
			for i in 2: o.put(i+2,Vector3.UP*.07*beat,Vector3(-.87*beat,0,(i*2.-1.)*.16))
		3:
			o.position.y+=h*.27*beat
			o.rotation.y-=.53*beat
			if k>=.47 and k-_dt/list[no][0]<.47:
				game.audio.hit("land",-4.)
				white=.29
				game.buzz(90)
		4:
			o.position.y+=.30*beat
			o.rotation.y+=TAU*smoothstep(0.,.52,k)
			for i in 2: o.put(7+i,Vector3.ZERO,Vector3(0,(i*2-1)*beat*.63,0))
	look(O+Vector3(-.55*h+.3*k,h*(.16+.05*k),h*(lerpf(.97,1.90,q)+.12*k)),O+Vector3(0,h*(.50+.03*k),0),42.)
	silk.mesh.clear_surfaces()
	motes(O+Vector3(0,h*.5,0),46,h*2.6,-T*.6,["fff0a0","ffffff","7ff4ff"])

# ---------- 이야기 1: 비 오는 날의 약속
func story2(): return [
	[4.6,"a_rain",[[.7,"","몇 해 전, 비가 많이 오던 날."]]],
	[5.4,"a_box",[[1.6,"솔이","어...? 여기 누가 있어."]]],
	[5.6,"a_near",[[.5,"솔이","너도 혼자야?"],[3.0,"찌릿","찌...릿."]]],
	[6.0,"a_side",[[.5,"솔이","괜찮아. 비 그칠 때까지 같이 있자."],[3.6,"","둘은 이어폰을 하나씩 나눠 꼈다."]]],
	[6.2,"a_sunny",[[.5,"","그날부터 우리는 늘 함께였다."],[3.4,"","넘어져도, 같이 일어났다."]]],
	[4.8,"a_dark",[[.6,"솔이","찌릿, 도망쳐! 너까지 다쳐!"]]],
	[5.0,"a_stand",[[.7,"찌릿","싫어."],[2.3,"찌릿","이번엔... 내가 지켜 줄 거야!"]]],
	[4.6,"a_hands",[[.5,"솔이","그래. 우리, 같이 가자!"]]]]

func rainy(): env(140.)
func a_rain(k,_dt):
	if first: game.audio.score("heart")
	memory=1.
	rainy()
	var p=SPOT+Vector3(9.-6.*k,0,-3.2)
	look(SPOT+Vector3(3.5,2.6+.5*k,-10.5),SPOT+Vector3(2.5,1.0,-1.5),36.)
	hero_("walk",p,Vector3(-1,0,0),6 if false else 0,8,.80)

func a_box(k,_dt):
	memory=1.
	rainy()
	box.visible=true
	box.position=SPOT
	look(SPOT+Vector3(-1.9+.5*k,1.15,-2.7),SPOT+Vector3(.35,.42,0),36.)
	hero_("crouch",SPOT+Vector3(1.05,0,-.35),Vector3(-1,0,.25),5 if k<.5 else 0,5 if k<.5 else 8,.80)
	var o=pal_(1,SPOT+Vector3(sin(T*31.)*.008,.02,0),Vector3(-.2,0,-1),1 if fmod(T,1.7)<.9 else 3,false,0.,.62)
	o.shade("tint",Color(.25,.25,.45,.30+.25*float(fmod(T,.9)<.12)))

func a_near(k,_dt):
	memory=1.
	rainy()
	box.visible=true
	box.position=SPOT
	hero_("crouch",SPOT+Vector3(.85,0,-.75),Vector3(-.75,0,.8),0,0,.80)
	if at<2.7: look(SPOT+Vector3(-1.05,1.05,.22),SPOT+Vector3(.72,.93,-.68),34.)
	else: look(SPOT+Vector3(.42,.62,-1.45),SPOT+Vector3(0,.42,0),30.-3.*k)
	var o=pal_(1,SPOT+Vector3(0,.02,0),Vector3(.45,0,-1),3 if at<3.6 else 0,false,0.,.62)
	o.shade("tint",Color(.3,.3,.5,.22*(1.-k)))

func a_side(k,_dt):
	memory=1.-.2*k
	rainy()
	var s=SPOT+Vector3(-.2,0,.55)
	look(s+Vector3(.4-.8*k,1.0,-3.6+.5*k),s+Vector3(-.1,.55,0),32.)
	hero_("sit",s+Vector3(.42,-.12,0),Vector3(-.12,0,-1),3 if k>.6 else 0,0,.80,true)
	pal_(1,s+Vector3(-.36,.02+.02*sin(T*4.),-.12),Vector3(.18,0,-1),1 if k>.45 else 0,false,0.,.62)
	# 나눠 낀 이어폰 줄
	var im=silk.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts=[]
	for i in 12:
		var u=i/11.
		pts.append((s+Vector3(.30,.86,-.22)).lerp(s+Vector3(-.28,.56,-.26),u)-Vector3(0,sin(u*PI)*.22,.02))
	strip(im,pts,.014,Color("fff6ff"),game.cam_at)
	im.surface_end()

func a_sunny(k,dt):
	if first: white=1.
	memory=.55
	env(62.)
	if k<.52:
		# 처음 배우는 보드: 넘어지고 웃는다
		var q=k/.52
		var p=Vector3(3,0,34.-5.*q)
		look(p+Vector3(3.4,1.1,-2.4),p+Vector3(0,.7,-.2),36.)
		skate(p,Vector3(0,0,-1),4.,dt)
		game.hero.scale=Vector3.ONE*.80
		game.hero.wob=.8
		pal_(1,p+Vector3(-1.1,.06,.7),Vector3(0,0,-1),3 if q<.5 else 1,q>.5,0.,.7,.4)
	else:
		game.hero.visible=false
		var q=(k-.52)/.48
		var p=Vector3(3,0,27)
		look(p+Vector3(1.6-.4*q,.9,-3.0),p+Vector3(-.2,.62,0),34.)
		hero_("yes",p+Vector3(.42,0,0),Vector3(-.5,0,-1),3,3,.86)
		pal_(1,p+Vector3(-.55,.05+.28*absf(sin(T*7.)),0),Vector3(.4,0,-1),1,true,0.,.75)

func a_dark(k,_dt):
	if first:
		black=1.
		game.audio.hit("roar",-6.,.8)
	memory=0.
	env(150.)
	ink_town(1.)
	var p=Vector3(2,0,22)
	look(p+Vector3(2.4,.55,5.2-.6*k),p+Vector3(-.2,1.5,-1.),44.)
	shadow_boss("boss",p+Vector3(-.6,-.1,-6.5+1.2*k),Vector3(.1,0,1),1.25)
	hero_("knock",p+Vector3(.4,0,1.5),Vector3(-.2,0,-1),6 if k<.4 else 2,6 if k<.4 else 2,1.05,false,.6-T+minf(at*.5,.35))
	pal_(1,p+Vector3(1.9,.05,.4),Vector3(-.5,0,-1),4)

func a_stand(k,_dt):
	memory=0.
	env(150.)
	ink_town(1.)
	var p=Vector3(2,0,22)
	shadow_boss("boss",p+Vector3(-.6,-.1,-5.6),Vector3(.1,0,1),1.25)
	if at<2.1:
		look(p+Vector3(.2,.75,-3.0),p+Vector3(.1,.62,-1.),34.)
		pal_(1,p+Vector3(sin(T*36.)*.012,.05,-1.2),Vector3(.05,0,-1),2,false,0.,1.)
		hero_("crouch",p+Vector3(.3,0,.9),Vector3(0,0,-1),5,5)
	else:
		look(p+Vector3(-1.5,.62,-3.0),p+Vector3(.05,.66,-1.2),28.)
		pal_(1,p+Vector3(sin(T*30.)*.008,.05,-1.2),Vector3(-.55,0,-1).lerp(Vector3(-.2,0,1),smoothstep(.45,.6,k)).normalized(),2 if k<.8 else 1,k>.8,0.,1.)

func a_hands(k,_dt):
	memory=0.
	env(150.)
	ink_town(1.-.9*smoothstep(.4,1.,k))
	var p=Vector3(2,0,22)
	look(p+Vector3(3.0-.5*k,1.05,-.35),p+Vector3(0,.88,-.35),38.)
	hero_("cast",p+Vector3(0,0,.42),Vector3(0,0,-1),10 if k<.45 else 2,0 if k<.12 else 2,1.05,false,.45-T+minf(at*.25,.25))
	pal_(1,p+Vector3(0,.10+.30*k,-1.0),Vector3(0,0,1),0 if k<.5 else 1,k>.4)
	if first: game.audio.hit("beat",-3.)
	silk.mesh.clear_surfaces()
	motes(p+Vector3(0,.95,-.42),int(20+90*k),2.6,T*1.1,["ffffff","ffe14a","7ff4ff"])
	if k>.86: white=maxf(white,(k-.86)*7.)

# ---------- 이야기 2: 무서워도 앞에 서는 것
func story3(): return [
	[4.6,"b_night",[[.7,"","온 동네의 불이 꺼진 밤."]]],
	[5.6,"b_shake",[[.6,"번개깨비","나... 사실은 천둥이 무서워."],[3.2,"솔이","도깨비가 천둥을?"]]],
	[6.2,"b_share",[[.6,"솔이","괜찮아. 나도 무섭거든."],[3.2,"솔이","무서울 땐, 하나씩 나눠 끼는 거야."]]],
	[4.8,"b_child",[[.6,"꼬마","살려 주세요...!"],[2.6,"번개깨비","저 아이는... 더 무서울 거야."]]],
	[5.2,"b_step",[[.6,"번개깨비","무섭지만, 앞에 설래."],[3.0,"솔이","응. 내가 바로 뒤에 있을게!"]]]]
const TOP=Vector3(-3,12,-61)
func night(): env(196.,true,.56)
func b_night(k,_dt):
	if first: game.audio.score("heart",12.)
	memory=0.
	night()
	Kit.CEL.set_shader_parameter("lamp",.6)
	look(TOP+Vector3(9-3*k,5.5,13),TOP+Vector3(0,1.,-3),44.)
	for i in 5: neighbor(i,TOP+Vector3(-3.+i*1.3,0,-3.+(i%2)),Vector3(.2,0,1),["idle","no","talk","arms","idle"][i])
	shadow_boss("boss",TOP+Vector3(-2,-.3,-15+2.*k),Vector3(.1,0,1),1.8,.66)

func b_shake(k,_dt):
	night()
	Kit.CEL.set_shader_parameter("lamp",.6)
	look(TOP+Vector3(1.3,1.35,3.2-.4*k),TOP+Vector3(.1,1.12,0),34.)
	pal_(2,TOP+Vector3(-.35+sin(T*34.)*.012,0,0),Vector3(.25,0,1),4)
	hero_("idle",TOP+Vector3(.85,0,-.25),Vector3(-.65,0,.7),5 if at>3. else 0,8)

func b_share(k,_dt):
	night()
	Kit.CEL.set_shader_parameter("lamp",.6)
	look(TOP+Vector3(.1,1.2,2.5-.4*k),TOP+Vector3(.05,1.16,0),32.)
	pal_(2,TOP+Vector3(-.42,0,0),Vector3(.55,0,1),4 if k<.5 else 1)
	hero_("talk",TOP+Vector3(.52,0,0),Vector3(-.75,0,.75),0 if k<.55 else 3,0)
	var im=silk.mesh
	im.clear_surfaces()
	if k>.45:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts=[]
		for i in 12:
			var u=i/11.
			pts.append((TOP+Vector3(.40,1.40,.12)).lerp(TOP+Vector3(-.20,1.60,.02),u)-Vector3(0,sin(u*PI)*.20,-.05))
		strip(im,pts,.012,Color("fff6ff"),game.cam_at)
		im.surface_end()

func b_child(k,_dt):
	night()
	Kit.CEL.set_shader_parameter("lamp",.6)
	var p=TOP+Vector3(-5,0,-5)
	if at<2.4:
		if first: game.audio.hit("roar",-6.)
		look(p+Vector3(1.4,.7,3.0),p+Vector3(0,.95,-.4),42.)
		neighbor(12,p,Vector3(.1,0,1),"crouch")
		for d in game.crowd.all: if d.o.scale.x<.85 and not d in people:
			d.o.visible=true
			d.o.position=p+Vector3(.7,0,.2)
			d.o.rotation.y=-PI*.5
			d.o.apply(Doll.fit(Doll.clip("no",beat12(T)),false))
			people.append(d)
			break
		shadow_boss("boss",p+Vector3(-.5,-.2,-5.5+k*2.),Vector3(.1,0,1),1.4)
	else:
		for d in people: d.o.visible=false
		for f in game.fight.foes: f.o.visible=false
		look(TOP+Vector3(.1,1.42,1.25),TOP+Vector3(-.3,1.36,0),26.)
		pal_(2,TOP+Vector3(-.35,0,0),Vector3(0,0,1),4 if at<3.4 else 2)

func b_step(k,_dt):
	night()
	Kit.CEL.set_shader_parameter("lamp",.6)
	var p=TOP+Vector3(-4,0,-3)
	shadow_boss("boss",p+Vector3(-.6,-.2,-6.),Vector3(.1,0,1),1.4)
	if at<2.8:
		look(p+Vector3(1.8,.5,-1.6),p+Vector3(0,.85,1.2),40.)
		pal_(2,p+Vector3(0,0,2.2-1.4*smoothstep(0.,.5,k)),Vector3(0,0,-1),2)
		hero_("jog",p+Vector3(.9,0,3.6-1.2*k),Vector3(0,0,-1),4,4)
	else:
		look(p+Vector3(-1.2,.5,-2.6),p+Vector3(.2,1.25,.7),36.)
		pal_(2,p+Vector3(0,0,.75),Vector3(-.1,0,-1),2,k>.75)
		hero_("cast",p+Vector3(.75,0,1.9),Vector3(-.1,0,-1),2,2,1.05,false,.5-T)
		if fmod(at,.7)<_dt:
			white=.5
			game.audio.hit("thunder",-6.,randf_range(.9,1.2))
		silk.mesh.clear_surfaces()
		motes(p+Vector3(0,1.2,.7),80,4.,T,["ffffff","ffe14a","7fa8ff"])
	if k>.92: white=1.

# ---------- 이야기 3: 온 동네의 불빛
func story4(): return [
	[5.2,"c_fall",[[.7,"","첫눈이 내리던 밤, 마지막 불까지 꺼졌다."]]],
	[5.4,"c_knees",[[.6,"천둥깨비","미안해... 이제 힘이 없어."],[3.0,"솔이","아니야. 넌 충분히 했어."]]],
	[5.0,"c_one",[[.7,"이웃","저기... 나 기억해? 떡볶이 배달해 줬잖아."]]],
	[6.0,"c_all",[[.5,"이웃들","나도! 우리 빨래도 말려 줬어!"],[3.0,"이웃들","우리 동네 불은, 우리가 켤게!"]]],
	[5.2,"c_tear",[[.7,"솔이","봐. 이제 너도, 나도 혼자가 아니야."]]],
	[3.2,"c_past",[[.4,"","비 오던 그날의 약속처럼."]]],
	[5.0,"c_rise",[[.5,"모두","일어나, 천둥깨비!"],[2.8,"솔이","온 동네와 함께, 마지막 진화야!"]]]]
func snow(l=0.):
	# l: 동네에 불이 돌아온 정도
	env(246.,true,.60*(1.-l))
	Kit.CEL.set_shader_parameter("lamp",.6+.4*l)
func lights_on(n,center,k):
	for i in mini(n,lamp.size()):
		var a=-.2+i*(PI+.4)/maxf(1.,n-1.)
		var r=3.4+1.3*(i%3)
		var p=center+Vector3(cos(a)*r,0,-sin(a)*r*.8)
		var d=neighbor(i,p,(center-p).normalized(),["idle","yes","arms","idle"][i%4])
		var on_=clampf(k*(n+2.)-i,0.,1.)
		lamp[i].visible=on_>0.
		lamp[i].position=p+(center-p).normalized()*.28+Vector3(0,(1.35+.35*on_)*d.scale.y+.03*sin(T*2.+i),0)
		lamp[i].scale=Vector3.ONE*(.4+.6*on_)
		lamp[i].look_at(game.cam_at,Vector3.UP,true)

func c_fall(k,_dt):
	if first: game.audio.score("heart",18.)
	memory=0.
	snow()
	look(TOP+Vector3(7-2*k,4.5,10),TOP+Vector3(0,.9,-1.5),42.)
	pal_(3,TOP+Vector3(0,-.55,0),Vector3(.2,0,1),4)
	hero_("walk",TOP+Vector3(3.6-1.6*k,0,1.2),Vector3(-1,0,-.2),6,6)
	shadow_boss("boss",TOP+Vector3(-3,-.3,-13),Vector3(.2,0,1),1.9)

func c_knees(k,_dt):
	snow()
	look(TOP+Vector3(2.2-.5*k,1.5,3.7),TOP+Vector3(.5,1.25,.2),34.)
	pal_(3,TOP+Vector3(-.25,-.55,-.2),Vector3(.45,0,1),4)
	hero_("talk" if at>3. else "idle",TOP+Vector3(1.35,0,.55),Vector3(-.85,0,.35),10,0 if at<3. else 1)

func c_one(k,_dt):
	snow(.12+.25*float(k>.18))
	var p=TOP+Vector3(3.2,0,-3.)
	look(p+Vector3(-1.2,1.35,2.5-.4*k),p+Vector3(0,1.25,0),32.)
	var o=neighbor(6,p,Vector3(-.4,0,1),"phone")
	lamp[0].visible=k>.18
	if k>.18 and k-_dt/5.<=.18: game.audio.hit("lamp",-3.)
	lamp[0].position=p+Vector3(-.10,1.55*o.scale.y,.34)
	lamp[0].look_at(game.cam_at,Vector3.UP,true)

func c_all(k,_dt):
	snow(.25*k)
	look(TOP+Vector3(1.-2.*k,5.2,8.5),TOP+Vector3(0,.8,-1.),46.)
	pal_(3,TOP+Vector3(-.2,-.55,0),Vector3(.1,0,1),4 if k<.5 else 3)
	hero_("idle",TOP+Vector3(1.4,0,.6),Vector3(-.3,0,1),9,5)
	var n=mini(14,8+game.crowd.friends.size())
	if int(k*(n+2.))!=int((k-_dt/6.)*(n+2.)): game.audio.hit("lamp",-8.,.9+.05*int(k*(n+2.)))
	lights_on(n,TOP,k)

func c_tear(k,_dt):
	snow(.3)
	var p=TOP+Vector3(1.4,0,.6)
	look(p+Vector3(-.75,1.42,1.45-.2*k),p+Vector3(-.02,1.27,0),34.)
	hero_("idle",p,Vector3(-.35,0,1),10,0 if at<.7 or at>3.4 else 1)
	for i in 9:
		lamp[i].visible=true
		lamp[i].position=p+Vector3(-2.4+i*.6,1.1+.35*sin(i*2.2)+.04*sin(T*2.+i),-3.4-(i%3)*.6)
		lamp[i].scale=Vector3.ONE*1.3
		lamp[i].look_at(game.cam_at,Vector3.UP,true)

func c_past(k,dt):
	if first: white=1.
	a_side(.7+.3*k,dt)
	memory=1.

func c_rise(k,_dt):
	if first: white=1.
	memory=0.
	snow(.35+.65*k)
	look(TOP+Vector3(-2.2,.6+.4*k,5.8),TOP+Vector3(0,1.7,0),44.)
	pal_(3,TOP+Vector3(0,-.55+.55*smoothstep(.1,.5,k)+.25*k,-.2),Vector3(-.1,0,1),0 if k<.35 else 2,k>.6)
	hero_("cast",TOP+Vector3(1.6,0,1.1),Vector3(-.8,0,.5),2,2,1.05,false,.5-T)
	lights_on(12,TOP,1.)
	silk.mesh.clear_surfaces()
	motes(TOP+Vector3(0,1.8,0),int(40+110*k),7.,T*.9,["fff0a0","ffffff","ffd0e8"])
	if k>.9: white=1.

# ---------- 오프닝 (20초)
func opening(then=null):
	kind="open"
	open([[2.9,"o_dawn",[[.5,"","어느 동네에나, 아직 켜지지 않은 불빛이 있다."]]],[2.9,"o_feet",[]],[2.9,"o_run",[]],[3.0,"o_pals",[]],[2.2,"o_bosses",[]],[2.2,"o_town",[]],[2.2,"o_jump",[]],[2.0,"o_logo",[]]],then)

func o_dawn(k,_dt):
	if first: game.audio.score("open")
	env(284.+8.*k)
	look(Vector3(-20+10*k,30-4*k,44),Vector3(4,10,-40),52.)

func o_feet(k,dt):
	env(20.)
	var p=Vector3(1.5,0,32.-20.*k)
	if k<.5: look(p+Vector3(1.0,.35,-1.1),p+Vector3(0,.22,.1),40.)
	else:
		var D=game.hero.doll
		var e=D.sk.global_transform*D.sk.get_bone_pose_position(Doll.HEAD)+Vector3(0,.14,-.10)
		look(e+Vector3(-1.1,.05,-1.5),e,30.)
	skate(p,Vector3(0,0,-1),11.,dt,"ground",0.,{"push":fmod(T*1.7,1.),"pushing":1.})

func o_run(k,dt):
	if first: white=.8
	env(20.)
	var p=Vector3(0,0,20.+16.*k)
	look(p+Vector3(1.4-2.4*k,.55,4.6),p+Vector3(-.4,.95,0),46.)
	skate(p,Vector3(0,0,1),17.,dt)
	game.hero.glad=1.
	pal_(1,p+Vector3(-1.5,.12+.25*absf(sin(T*6.)),-.5),Vector3(.1,0,1),1,true,0.,1.,.8)

func o_pals(k,_dt):
	# 파트너들이 차례로 지나간다. 마지막은 그림자뿐.
	stage_n=2+mini(2,int(k*3.))
	var q=fmod(k*3.,1.)
	if first or fmod((k-_dt/3.)*3.,1.)>q:
		white=.7
		card=["파트너",[game.fight.NAMES[2],game.fight.NAMES[3],"???"][stage_n-2],0.]
		for i in range(1,5): game.fight.pals[i].visible=false
	env(230.)
	backdrop.visible=true
	var m=backdrop.material_override
	var c=colors()
	m.set_shader_parameter("mode",stage_n-1)
	m.set_shader_parameter("k",.4)
	for i in 3: m.set_shader_parameter(["a","b","c"][i],Vector3(c[i].r,c[i].g,c[i].b))
	game.sky.visible=false
	var h=tall_(stage_n)
	look(O+Vector3(-h*.8+q*.4,h*.35,h*1.9),O+Vector3(h*.12,h*.56,0),40.)
	var o=pal_(stage_n,O,Vector3(-.2,0,1),2,false,maxf(0.,1.-q*2.),1.,.5)
	if stage_n==4: o.shade("tint",Color(.05,.04,.14,1.))

func o_bosses(k,_dt):
	if first:
		black=.7
		game.audio.hit("roar",-9.,.9)
	backdrop.visible=true
	var m=backdrop.material_override
	env(230.)
	m.set_shader_parameter("mode",4)
	for q in [["a","3a0a2a"],["b","8a1a3a"],["c","ff5a5a"]]: m.set_shader_parameter(q[0],Vector3(Color(q[1]).r,Color(q[1]).g,Color(q[1]).b))
	game.sky.visible=false
	look(O+Vector3(.8-1.6*k,.8,8.2-.8*k),O+Vector3(0,1.9,0),44.)
	shadow_boss("boss",O+Vector3(0,.2,-3.),Vector3(0,0,1),1.35)
	shadow_boss("vend",O+Vector3(-3.0,0,0),Vector3(.3,0,1),1.35)
	shadow_boss("kick",O+Vector3(3.0,0,0),Vector3(-.3,0,1),1.35)
	shadow_boss("phone",O+Vector3(0,3.5+.2*sin(T*4.),-.5),Vector3(0,0,1),1.8)

func o_town(k,_dt):
	if first: white=.6
	env(20.)
	var p=Vector3(6,0,30)
	look(p+Vector3(2.4-1.2*k,1.3,5.6),p+Vector3(.2,1.05,0),42.)
	for i in 6: neighbor(i,p+Vector3(-2.5+i*1.05,0,-.4-(i%2)*.9),Vector3(-.05,0,1),["yes","dance","arms","yes","talk","dance"][i])

func o_jump(k,dt):
	if first: white=.6
	env(128.)
	Kit.CEL.set_shader_parameter("rain",0.)
	game.sky.visible=false
	var p=Vector3(1.-1.2*k,3.+3.4*sin(k*PI),27.-6.*k)
	look(Vector3(-1.2,.5,32.5),p+Vector3(.3,.65,0),27.)
	skate(p,Vector3(-.2,0,-1).normalized(),12.,dt,"air",6.-12.*k,{"spin":clampf(1.-k*1.25,0.,1.),"spins":2,"trick":8,"airtime":.5})

func o_logo(k,_dt):
	if first:
		white=1.
		logo=.001
		game.audio.hit("wall",-6.,1.1)
	logo+=_dt
	backdrop.visible=true
	env(20.)
	var m=backdrop.material_override
	m.set_shader_parameter("mode",5)
	for q in [["a","ffd84a"],["b","ff9a4a"],["c","ffffff"]]: m.set_shader_parameter(q[0],Vector3(Color(q[1]).r,Color(q[1]).g,Color(q[1]).b))
	look(O+Vector3(0,1.0,4.4),O+Vector3(0,1.0,0),40.)
	hero_("yes",O+Vector3(.75,-.42,0),Vector3(-.2,0,1),3,3)
	pal_(1,O+Vector3(-.75,-.30+.1*absf(sin(T*8.)),.3),Vector3(.15,0,1),1,true)

# ---------- 대장 소개와 다음 이야기
var chief_f
var chief_name=["",""]
func intro(f,small,big):
	chief_f=f
	chief_name=[small,big]
	kind="intro"
	open([[2.7,"i_chief",[]]])

func i_chief(k,_dt):
	var f=chief_f
	if first:
		game.audio.hit("roar",-2.)
		card=[chief_name[0],chief_name[1],0.]
	env(keep.clock,false)
	var h=game.fight.MID[f.k]*f.size*2.+.6
	var o=f.o
	o.visible=true
	o.held=false
	var p=f.p+Vector3(0,3.2 if f.k=="phone" else 0.,0)
	var d=(game.rider.pos-f.p)*Vector3(1,0,1)
	d=d.normalized() if d.length()>.5 else Vector3.BACK
	o.position=p
	o.scale=Vector3.ONE*f.size*(1.+.05*sin(k*40.)*(1.-k))
	o.rotation=Vector3(0,atan2(d.x,d.z),0)
	o.shade("flash",maxf(0.,.7-k*5.))
	var s=d.cross(Vector3.UP)
	var y=lerpf(.25,.62,smoothstep(0.,.75,k))*h
	var a=p+d*h*lerpf(1.25,2.1,smoothstep(.3,1.,k))+s*h*lerpf(.9,-.35,k)+Vector3(0,lerpf(.35,.30,k),0)
	var hit=game.rider.ray(p+Vector3(0,h*.5,0),a)
	if hit!=null: a=hit.position+(p+Vector3(0,h*.5,0)-a).normalized()*.4
	look(a,p+Vector3(0,y,0),48.)

var next_i=0
func preview(i,words):
	next_i=i
	kind="next"
	open([[1.9,"n_place",[[.2,"","다음 이야기"]]],[1.9,"n_foe",[[.1,"",words[0]]]],[2.2,"n_card",[[.1,"솔이",words[1]]]]])

func n_place(k,_dt):
	if first: game.audio.score("open",5.9)
	env(130.,false)
	Kit.CEL.set_shader_parameter("rain",0.)
	game.sky.visible=false
	var z=game.story.ZONES[mini(2,next_i)]
	if next_i>2: ink_town(1.)
	look(z.at+Vector3(9.-5.*k,6.,-13. if z.at.y<1. else 14.),z.at+Vector3(0,1.2,0),48.)

func n_foe(k,_dt):
	backdrop.visible=true
	env(230.)
	var m=backdrop.material_override
	m.set_shader_parameter("mode",4)
	for q in [["a","1a0a3a"],["b","5a1a6a"],["c","ff5aa0"]]: m.set_shader_parameter(q[0],Vector3(Color(q[1]).r,Color(q[1]).g,Color(q[1]).b))
	game.sky.visible=false
	var b=game.story.ZONES[next_i].boss if next_i<3 else "boss"
	look(O+Vector3(1.4-1.*k,.7,5.6-.8*k),O+Vector3(0,1.3,0),40.)
	var o=shadow_boss(b,O+Vector3(0,1.2 if b=="phone" else 0.,0),Vector3(.2,0,1),1.3 if b!="boss" else .9)
	if o!=null: o.shade("tint",Color(.04,.02,.10,.85))

func n_card(k,_dt):
	if first: white=.6
	for f in game.fight.foes: f.o.shade("tint",Color(0,0,0,0))
	env(20.)
	var p=Vector3(2,0,30)
	look(p+Vector3(.9-.3*k,1.35,2.6),p+Vector3(0,1.22,0),32.)
	hero_("arms" if next_i<3 else "cast",p+Vector3(.2,0,0),Vector3(.2,0,1),7,7)
	pal_(1,p+Vector3(-.75,.1+.12*absf(sin(T*6.)),.25),Vector3(.3,0,1),1,true)
