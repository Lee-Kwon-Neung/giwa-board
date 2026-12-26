extends SceneTree
# 타격 시험: 세 박자와 연속기, 띄우기와 내려찍기, 보드 공격, 단계별 합체 필살기, 굽는 몸이 다 있는지
var a
const Cast=preload("res://cast.gd")
var bad=0
func ok(n,v):
	print(("OK " if v else "FAIL ")+n)
	if not v: bad+=1
func adv(s): for i in int(round(s*60)): a.step(1./60.)
func put(p,v):
	var r=a.rider
	r.pos=p; r.v=v; r.state="ground"; r.n=Vector3.UP; r.up=Vector3.UP; r.spin=0.; r.bail=0.; r.boost=0.
	if v.length()>.1: r.ahead=v.normalized()
func _initialize(): run.call_deferred()
func run():
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	for i in 4: await physics_frame
	a.cinema.instant=true
	adv(.5)
	a.start()
	var F=a.fight
	F.spawn_t=1e9
	a.story.call_t=1e9
	for id in ["sol","pal1","pal2","pal3","pal4","box","light","phone","kick","vend","boss"]+range(11).map(func(i): return "p%d"%i):
		ok("몸 "+id,Cast.mesh(id).get_surface_count()==1)
	ok("동네 사람 모두 새 몸",a.crowd.all.all(func(d): return d.o.who.begins_with("p")))
	for st in [1,2,3,4]:
		F.stage=st
		F.power=99.
		put(Vector3(2,.2,33),Vector3(0,0,-.5))
		var f=F.wake("kick",Vector3(2,0,29))
		adv(1.)
		f.hp=300.
		f.max=300.
		var high=0.
		var slam=false
		var seen={}
		for i in 420:
			a.step(1./60.)
			high=maxf(high,f.alt)
			if f.slam_: slam=true
			if not F.blow.is_empty(): seen[F.blow.m]=true
		ok("%d단계 연속기 네 가지 이상"%st,seen.size()>=4)
		ok("%d단계 띄우기"%st,high>.8)
		ok("%d단계 내려찍기"%st,slam)
		ok("%d단계 맞은 만큼 닳는다"%st,f.hp<300.)
		F.clear()
		F.spawn_t=1e9
	F.stage=1
	put(Vector3(2,.2,33),Vector3(0,0,-3.))
	var g=F.wake("box",Vector3(2,0,31.4))
	adv(.7)
	put(Vector3(2,.2,33),Vector3(0,0,-.2))
	g.hp=50.
	g.p=Vector3(2,g.p.y,31.6)
	F.swat_t=0.
	F.upper()
	ok("올려치기로 뜬다",g.alt>0. and g.valt>5.)
	F.wait=9.
	F.blow={}
	adv(.35)
	F.slam_(g)
	for i in 200:
		a.step(1./60.)
		put(Vector3(2,.2,40),Vector3.ZERO)
		if g.alt==0. and not g.slam_: break
	ok("내리꽂힌 뒤 땅에 돌아온다",g.alt==0. and not g.slam_)
	ok("땅이 갈라진다",a.impact.holes.any(func(q): return q[0].visible))
	F.clear()
	F.spawn_t=1e9
	for st in [1,2,3,4]:
		F.stage=st
		F.power=99.
		put(Vector3(2,.2,33),Vector3(0,0,-1.))
		var f=F.wake("box",Vector3(2,0,26))
		adv(.8)
		var hp=f.hp
		F.ult=100.
		F.finisher()
		var cuts={}
		var where=a.rider.pos
		var hidden=false
		for i in int(F.FIN*60.)+30:
			a.step(1./60.)
			if F.staged:
				cuts[F.duo.beat]=true
				hidden=hidden or not a.town.visible
		ok("%d단계 필살기 네 컷"%st,cuts.size()==4 and hidden)
		ok("%d단계 필살기 뒤 동네가 돌아온다"%st,a.town.visible and a.hero.board.visible and not F.staged)
		ok("%d단계 필살기가 맞는다"%st,not f.on or f.dead>0. or f.hp<hp)
		ok("%d단계 필살기 동안 자리를 지킨다"%st,where.distance_to(a.rider.pos)<14.)
		adv(1.5)
		F.clear()
		F.spawn_t=1e9
	print("실패 ",bad)
	quit(bad)
