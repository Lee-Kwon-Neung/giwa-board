extends Node
# 음악, 효과음, 목소리. 구르는 소리와 바람은 빠르기를, 동네 소리는 시간을, 전철은 거리를 따라간다.
var game
var on=true
var begun=false
var music=AudioStreamPlayer.new()
var fight_=AudioStreamPlayer.new()     # 먹통대왕 곡
var fanfare=AudioStreamPlayer.new()    # 진화 곡
var mouth=[]                           # 목소리: 주인공, 그 밖
var mood=0.
var duck=0.
var loops={}
var pool=[]
var clip={}
var next=0
var surf=1.
var tick_=0.

func _ready():
	for n in ["jump","land","twice","flip","boost","pad","wisp","rail","no","push","zap","thunder","bam","evolve","ready","roar","hurt","dash","cure","clap","stage","cans","capsule","boing","splash","spin","crate","flap","skid","wall","charge","final","snack","sms","beat","ribbon","lamp","piece","snap","tadak","catch","drag","swing0","swing1","smack","thud","crunch","boom","suck","glass"]: clip[n]=load("res://sound/%s.wav"%n)
	for n in ["hero_go0","hero_go1","hero_evo","hero_hurt","hero_jump0","hero_jump1","hero_dash","hero_wow","pal1","pal2","pal3","pal4","cheer","die_boss"]: clip["v_"+n]=load("res://sound/v_%s.wav"%n)
	for n in ["box","light","phone","kick","vend"]:
		for q in ["cry_","die_"]: clip["v_"+q+n]=load("res://sound/v_%s%s.wav"%[q,n])
	for i in 2:
		mouth.append(AudioStreamPlayer.new())
		add_child(mouth[i])
	for n in ["roll","grind","wind","day","night","train","rain"]:
		var s=load("res://sound/%s.wav"%n).duplicate()
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=int(s.get_length()*s.mix_rate)
		var p=AudioStreamPlayer.new()
		p.stream=s
		p.volume_db=-80.
		add_child(p)
		loops[n]=[p,0.]
	var m=load("res://sound/bgm.ogg")
	m.loop=true
	music.stream=m
	music.volume_db=-11.
	add_child(music)
	var b=load("res://sound/boss.ogg")
	b.loop=true
	fight_.stream=b
	fight_.volume_db=-80.
	add_child(fight_)
	fanfare.stream=load("res://sound/evo.ogg")
	fanfare.stream.loop=false
	fanfare.volume_db=-6.
	add_child(fanfare)
	for i in 20:
		pool.append(AudioStreamPlayer.new())
		add_child(pool[i])

func begin():
	if begun: return
	begun=true
	if DisplayServer.get_name()=="headless": return
	music.play()
	for k in loops: loops[k][0].play()

func toggle():
	on=not on
	AudioServer.set_bus_mute(0,not on)

func hit(n,db=0.,pitch=1.):
	if not begun or DisplayServer.get_name()=="headless": return
	var p=pool[next]
	next=(next+1)%pool.size()
	p.stream=clip[n]
	p.volume_db=db
	p.pitch_scale=pitch
	p.play()

# 한 방은 닿는 소리, 무게, 울림을 겹친다. 셀수록 겹이 늘고, 그 직전에 음악이 숨을 죽인다.
var gasp=0.
func smash(tier,how=""):
	var p=randf_range(.92,1.08)
	hit("smack",[-11.,-6.,-3.][tier],p*[1.25,1.05,.92][tier])
	if how=="board": hit("catch",-7.,.8*p)
	if tier>0: hit("thud",[0.,-5.,-1.][tier],p*[1.,1.1,.9][tier])
	if tier>1:
		hit("crunch",-6.,p)
		hit("boom",-4.,p)
		gasp=.55
	elif tier==1: gasp=maxf(gasp,.16)

func voice(n,db=0.):
	if not begun or DisplayServer.get_name()=="headless": return
	var p=mouth[0 if n.begins_with("hero") else 1]
	# 몬스터가 나오는 소리는 다른 말을 끊지 않는다.
	if n.begins_with("cry") and p.playing: return
	p.stream=clip["v_"+n]
	p.volume_db=db
	p.pitch_scale=randf_range(.95,1.06)
	p.play()

func speaking(): return mouth[0].playing

func jingle():
	duck=4.6
	if begun and DisplayServer.get_name()!="headless":
		fanfare.stream=load("res://sound/evo.ogg")
		fanfare.volume_db=-6.
		fanfare.play()

# 장면 음악: 도는 동안 본래 곡은 비켜 준다.
func score(n,from=0.):
	if not begun or DisplayServer.get_name()=="headless": return
	fanfare.stop()
	fanfare.stream=load("res://sound/%s.ogg"%n)
	fanfare.stream.loop=false
	fanfare.volume_db=-5.
	fanfare.play(from)
func hush():
	if fanfare.playing and game.cinema.kind in ["story","open","next"]: fanfare.stop()

func wisp(n): hit("wisp",-9.,[1.,1.125,1.335,1.5,1.78,2.][n%6])

func hear(what,data):
	if what=="boost":
		hit("dash",-4.,randf_range(.96,1.05))
		voice("hero_dash",-9.)
	elif what in ["twice","pad"] and randf()<.6: voice("hero_go%d"%(randi()%2),-12.)
	match what:
		"jump":
			hit("snap",-5.,randf_range(.95,1.08))
			hit("jump",-15.,randf_range(.95,1.08))
			if randf()<.45: voice("hero_jump%d"%(randi()%2),-13.)
		"land":
			hit("tadak",-9.+data*7.,randf_range(1.02,1.12)-data*.25)
			if data>.4: hit("land",-16.+data*9.,1.2-data*.3)
		"bail":
			hit("bam",-12.,1.2)
			hit("cans",-15.,.8)
			voice("hero_hurt",-8.)
		"twice","flip","boost","pad","rail": hit(what,{"twice":-8.,"flip":-10.,"boost":-9.,"pad":-5.,"rail":-9.}[what],randf_range(.96,1.05))
		"trick": pass
		"empty": hit("no",-12.)
		"push": hit("push",-13.,randf_range(.9,1.12))
		"hurt":
			hit("hurt",-9.)
			hit("bam",-9.,.8)
			voice("hero_hurt",-6.)

func run(dt):
	var r=game.rider
	var sp=r.v.length()
	# 바닥마다 바퀴 소리가 다르다: 아스팔트는 낮게, 보도블록은 덜컹, 옥상은 맑게
	surf=lerpf(surf,1.32 if r.on_roof else (1.14 if absf(r.pos.x)>26. or r.pos.z>53. else (1.22 if r.on_wall() else .94)),1.-exp(-dt*8.))
	if r.state=="ground" and not r.on_roof and (absf(r.pos.x)>26. or r.pos.z>53.) and sp>5.:
		tick_-=dt*sp
		if tick_<=0.:
			tick_=2.4
			hit("tadak",-25.,1.5)
	var want={"rain":.42*game.rainy,"roll":clampf(sp/16.,0.,1.)*.55 if r.state=="ground" else 0.,"grind":.34 if r.state=="rail" else 0.,"wind":clampf((sp-10.)/16.,0.,1.)*.7,"day":.13*(game.when.x+.6*game.when.y),"night":.20*game.when.z,"train":.5*clampf(1.-Vector3(game.town.train.position.x,7.75,49).distance_to(r.pos)/52.,0.,1.) if game.town.train.visible else 0.}
	for k in loops:
		var a=loops[k]
		a[1]=lerpf(a[1],want[k] if game.mode=="play" and game.menu.open=="" and not game.cinema.on else 0.,1.-exp(-dt*14.))
		a[0].volume_db=linear_to_db(maxf(a[1],.0001))
		a[0].pitch_scale=clampf(.7+sp*.032,.7,1.7)*(surf if k=="roll" else 1.) if k in ["roll","grind","wind"] else 1.
	# 대왕이 나오면 곡이 바뀌고, 진화할 때는 잠깐 비켜 준다.
	duck=maxf(0.,duck-dt)
	if game.cinema.on: duck=maxf(duck,.6)
	mood=move_toward(mood,1. if game.fight.boss!=null or game.fight.chief!=null else 0.,dt*1.4)
	if begun and DisplayServer.get_name()!="headless":
		if mood>0. and not fight_.playing: fight_.play()
		elif mood<=0. and fight_.playing: fight_.stop()
	gasp=maxf(0.,gasp-dt)
	var low=(1.-.75*clampf(gasp*5.,0.,1.))*(1.-(1. if game.cinema.on and game.cinema.kind!="intro" else .88)*clampf(duck*1.7,0.,1.))
	music.volume_db=linear_to_db(maxf(.0001,.30*(1.-mood)*low))
	fight_.volume_db=linear_to_db(maxf(.0001,.34*mood*low))
