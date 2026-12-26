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
	var sol=a.hero.doll.body
	check(sol.get_blend_shape_count()==6,"Sol facial mesh + view keys")
	var lib=a.hero.Motion
	var count=lib.IDLE.size()+lib.RUN.size()+lib.BOARD.size()+lib.IMPACT.size()+lib.REVEAL.size()+lib.FACE.size()
	for keys in lib.BOND.values(): count+=keys.size()
	check(count==102,"motion targets")
	for i in range(5):
		var rig=a.hero.doll if not i else f.pals[i]
		var mesh=rig.body
		var key=mesh.get_blend_shape_count()-3
		var good=key==(3 if not i else 5)
		for j in 16:
			var q=TAU*j/16.
			rig.Shapes.direct(mesh,Vector3(sin(q),0.,cos(q)),i)
			var amt=mesh.get_blend_shape_value(key)
			good=good and is_finite(amt) and (j!=4 or amt>.55) and (j!=0 or absf(amt)<.001)
			good=good and mesh.mesh.get_blend_shape_name(key)=="Profile"
		check(good,"16 directions %d"%i)
	for i in [1,2,3,4]:
		var o=f.pals[i]
		o.emote(.7,.8,.4)
		check(absf(o.body.get_blend_shape_value(1)-.8)<.01,"jaw %d"%i)
	frames(115)
	for rig in [a.hero.doll,f.pals[1]]:
		var face=rig.drawing
		check(face!=null and face.mat.get_shader_parameter("sheet").get_width()==1728,"field atlas")
		var keys={}
		var joint=1 if face.cat else 2
		var basis=Basis(rig.sk.get_bone_pose_rotation(joint))
		var pos=rig.sk.get_bone_pose_position(joint)
		for n in 16:
			var theta=n*TAU/16.
			var aim=Vector3(-sin(theta),0.,cos(theta)) if face.cat else Vector3(cos(theta),0.,sin(theta))
			face.update_pose(rig.sk,rig.sk.global_transform*(pos+basis*aim*12.),n%6,.0)
			keys[face.key]=true
		check(keys.size()==16 and face.visible and face.base.get_shader_parameter("use_cel"),"16 acting angles")
		face.update_pose(rig.sk,rig.sk.global_transform*(pos+basis.y*12.),0,.0)
		check(not face.visible and not face.line.get_shader_parameter("use_cel"),"overhead mesh fallback")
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
