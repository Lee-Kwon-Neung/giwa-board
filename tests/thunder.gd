extends SceneTree
# Uses only the headless save path. Never contacts the leaderboard.
var a
var fails=0
func _initialize(): run.call_deferred()
func check(cond,label):
	print("OK " if cond else "FAIL ",label)
	if not cond: fails+=1
func frames(n):
	for i in n: a.step(1./60.)
func run():
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	for i in 4: await physics_frame
	frames(45)
	var f=a.fight
	var c=a.cinema
	c.instant=false
	var r=a.rider
	a.story.seen["open"]=true
	a.start()
	f.spawn_t=1e8
	check(a.hero.doll.body.get_blend_shape_count()==3,"Sol facial mesh")
	for i in [1,2]:
		var o=f.pals[i]
		o.emote(.7,.8,.4)
		check(absf(o.body.get_blend_shape_value(1)-.8)<.01,"jaw %d"%i)
	frames(115)
	for kind in ["snack","pet","hug","five"]:
		a.hero.off=1.
		a.hero.rest_t=1.1
		f.fun=kind
		f.fun_t=f.FUN[kind]
		if kind=="five": f.high_five()
		frames(35)
		if kind=="snack": check(f.bun.visible,"snack")
		frames(166)
		check(f.fun=="" and not f.bun.visible and a.hero.touch==null,"release "+kind)
	for stage in [2,3,4]:
		a.story.seen[str(stage)]=true
		f.stage=stage
		f.power=40.
		c.evolve(stage,stage-1)
		var calls={}
		for i in 380:
			if not c.on: break
			calls[c.list[c.no][1]]=true
			a.step(1./60.)
		check(not c.on and calls.has("oath") and calls.has("e_pose") and f.pals[stage].visible,"evolution %d"%stage)
		frames(45)
		if stage==2:
			r.boost=1.
			r.state="ground"
			for i in 22:
				f.pal(.016)
				a.place(.016)
			check(f.saddle>.9 and not a.hero.board.visible,"mount")
			r.boost=0.
			frames(36)
			check(a.hero.board.visible and a.hero.mount==0.,"dismount")
	f.finisher()
	frames(280)
	check(f.fin<=0.,"finale")
	quit(fails)
