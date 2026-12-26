extends SceneTree
# Uses only the headless save path. Never contacts the leaderboard.
var a
var fails=0
func _initialize(): run.call_deferred()
func check(cond,label):
	print("OK " if cond else "FAIL ",label)
	if not cond: fails+=1
var quiet=0
func check_quiet(cond,label):
	quiet+=1
	if not cond: check(false,label)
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
	var D=a.hero.doll
	var names=D.keys
	for n in ["Blink","EyeJoy","EyeAngry","EyeWide","BrowAngry","BrowUp","A","Joy","Growl","Grin","LookX","LookY","FistL","FistR"]: check(names.has(n),"sol "+n)
	check(D.body.mesh.get_surface_count()==1 and D.body.get_surface_override_material(0).next_pass!=null,"sol paint and ink")
	# 표정 번호마다 실제로 움직이는 얼굴이 있어야 한다.
	for i in 11:
		for m in 10:
			for k in 12: D.face(Vector3.ZERO,i,m,Vector2(.4,-.3))
			for k in D.EYES[i]: check_quiet(names.has(k) and D.act.get(k,0.)>0.,"eyes %d %s"%[i,k])
			for k in D.LIPS[m]: check_quiet(names.has(k) and D.act.get(k,0.)>0.,"lips %d %s"%[m,k])
	for i in [1,2,3,4]:
		var o=f.pals[i]
		for n in ["Lid","Wide","Angry","Shut","Smile","Mouth","Open","Growl","LookX","LookY"]: check_quiet(o.keys.has(n),"pal%d %s"%[i,n])
		check(o.rest.size()==o.sk.get_bone_count(),"pal%d bones"%i)
		# 눈과 입은 언제나 하나씩만 보인다.
		for s in [[0.,0.,0.,false,0],[1.,0.,0.,false,1],[1.,.5,0.,true,1],[0.,.9,.8,false,2],[0.,.9,0.,true,0],[0.,.1,0.,false,3]]:
			o.joy=s[3]
			o.shade("cell",float(s[4]))
			o.emote(s[0],s[1],s[2])
			var lids=1.-o.act.get("Lid",0.)
			for n in ["Wide","Angry","Shut","Smile"]: lids+=o.act.get(n,0.)
			var lips=1.-o.act.get("Mouth",0.)
			for n in ["Open","Growl"]: lips+=o.act.get(n,0.)
			check_quiet(lids==1. and lips==1.,"pal%d face %s"%[i,s])
		# 팔꿈치와 무릎은 윗마디에서 떨어지지 않는다.
		for j in o.JOINT.get("pal%d"%i,[]):
			o.held=false
			o.put(j[1],Vector3(.1,.2,0),Vector3(-1.1,.2,.3))
			o.direct()
			var p=o.sk.get_bone_pose_position(j[1])+o.sk.get_bone_pose_rotation(j[1])*(o.rest[j[0]]-o.rest[j[1]])
			check_quiet(o.sk.get_bone_pose_position(j[0]).distance_to(p)<.001,"joint")
	print("quiet checks ",quiet)
	frames(115)
	var lib=a.hero.Motion
	check(lib.IDLE.size()>0 and lib.IMPACT.size()==20,"motion tables")
	# 달리는 동안 발이 땅 밑으로 꺼지거나 너무 뜨지 않는다.
	for st in [1,2]:
		f.stage=st
		f.power=99.
		r.v=r.ahead*9.
		var worst=0.
		for i in 60:
			r.v=r.ahead*9.
			f.pal(1./60.)
			var o=f.pals[st]
			for q in 4: worst=maxf(worst,absf(o.sk.get_bone_pose_position(2+q).y-o.rest[2+q].y))
		check(worst<.30,"legs stay on body %d %.2f"%[st,worst])
	f.stage=1
	var origin=r.pos
	var old_v=r.v
	r.state="ground"
	for speed in [0.,3.,11.]:
		r.v=r.ahead*speed
		check(is_equal_approx(a.acting_period(),1./(12. if speed==0. else (16. if speed==3. else 24.))),"cadence "+str(speed))
	r.v=r.ahead*6.
	f.outing=2.7
	for j in 40: f.companion_goal(.016,origin+Vector3.LEFT,Vector3.RIGHT)
	check(f.look_back,"look back while leading")
	f.outing=9.1
	for j in 35: f.companion_goal(.016,origin+Vector3.LEFT,Vector3.RIGHT)
	check(f.perch>.98,"hop onto deck")
	r.v=old_v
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
		check(not c.on and calls.has("e_call") and calls.has("oath") and calls.has("e_pose") and f.pals[stage].visible,"evolution %d"%stage)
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
