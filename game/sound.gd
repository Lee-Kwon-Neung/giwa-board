extends Node
# 음악과 효과음. 구르는 소리와 바람은 빠르기를 따라간다.
var game
var on=true
var begun=false
var music=AudioStreamPlayer.new()
var loops={}
var pool=[]
var clip={}
var next=0

func _ready():
	for n in ["jump","land","twice","flip","boost","pad","wisp","rail","no","push","zap","thunder","bam","evolve","ready","roar","hurt"]: clip[n]=load("res://sound/%s.wav"%n)
	for n in ["roll","grind","wind"]:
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
	for i in 12:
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

func wisp(n): hit("wisp",-9.,[1.,1.125,1.335,1.5,1.78,2.][n%6])

func hear(what,data):
	match what:
		"jump": hit("jump",-8.,randf_range(.95,1.08))
		"land": hit("land",-14.+data*9.,1.2-data*.3)
		"twice","flip","boost","pad","rail": hit(what,{"twice":-8.,"flip":-10.,"boost":-6.,"pad":-5.,"rail":-9.}[what],randf_range(.96,1.05))
		"empty": hit("no",-12.)
		"push": hit("push",-13.,randf_range(.9,1.12))
		"hurt": hit("hurt",-6.)

func run(dt):
	var r=game.rider
	var sp=r.v.length()
	var want={"roll":clampf(sp/16.,0.,1.)*.55 if r.state=="ground" else 0.,"grind":.34 if r.state=="rail" else 0.,"wind":clampf((sp-10.)/16.,0.,1.)*.7}
	for k in loops:
		var a=loops[k]
		a[1]=lerpf(a[1],want[k] if game.mode=="play" else 0.,1.-exp(-dt*14.))
		a[0].volume_db=linear_to_db(maxf(a[1],.0001))
		a[0].pitch_scale=clampf(.7+sp*.032,.7,1.7)
