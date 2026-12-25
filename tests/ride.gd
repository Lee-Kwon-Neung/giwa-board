extends SceneTree
# 시험: 언덕, 벽, 지붕, 계단, 개울, 도약대, 빛길을 정해진 입력으로 타 보고, 3분 동안 아무렇게나 눌러 본다.
var a
var bad=0
func _initialize(): run.call_deferred()
func ok(n,c):
	print("OK   " if c else "FAIL ",n)
	if not c: bad+=1
func adv(s,f=null):
	for i in int(s*60.):
		a.step(1./60.)
		var p=a.rider.pos
		if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)):
			ok("숫자가 깨짐",false)
			quit(1)
		if f!=null and f.call(): return true
	return false
func put(p,v,yaw,dir=Vector2(0,-1)):
	var r=a.rider
	r.pos=p; r.v=v; r.state="air"; r.n=Vector3.UP; r.up=Vector3.UP; r.free=0.; r.cool=0.; r.wall=0.; r.spirit=100.; r.boost=0.; r.twice=true
	a.yaw=yaw; a.auto=dir; a.free_look=0.; a.pad_t=0.
	if v.length()>.1: r.ahead=v.normalized()
func run():
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	for i in 4: await physics_frame
	adv(1.)
	ok("처음에 땅에 선다",a.rider.state=="ground")
	a.start()
	var r=a.rider
	var seen={}
	var tricks={}
	r.did.connect(func(w,d):
		seen[w]=1
		if w=="trick": tricks[d[0]]=1)
	a.auto=Vector2(0,-1)
	ok("언덕을 올라 윗마을까지",adv(9.,func(): return r.pos.y>11.5 and r.pos.z<-44.))
	put(Vector3(-12,.3,20),Vector3(0,0,-12),0.)
	ok("비탈과 벽을 타고 지붕에 오른다",adv(6.,func(): return r.state=="ground" and r.on_roof))
	put(Vector3(-46+3.5,.3,30),Vector3(-12,0,-3),PI*.5)
	ok("벽돌담을 수직으로 탄다",adv(2.,func(): return r.on_wall() and r.pos.y>3.4))
	put(Vector3(36,12.5,-37),Vector3(0,0,6),PI)
	ok("긴 계단을 내려온다",adv(9.,func(): return r.pos.y<.3 and r.pos.z>8.))
	put(Vector3(20,1,49),Vector3(-6,0,4),PI*.5,Vector2(-.6,-.7))
	var lo=0.
	var hi=-9.
	for i in 300:
		a.step(1./60.)
		lo=minf(lo,r.pos.y)
	ok("개울 바닥을 달린다",lo<-2.6)
	for i in a.town.pads.size():
		var q=a.town.pads[i][0]
		put(q+Vector3(0,.4,0),Vector3(0,0,-.1),0.,Vector2.ZERO)
		var top=[q.y]
		adv(1.6,func():
			top[0]=maxf(top[0],r.pos.y)
			return false)
		ok("장승 %d이 띄워 준다 (%.1fm)"%[i,top[0]-q.y],top[0]-q.y>4.5)
	put(Vector3(8.5,12.3,-44.5),Vector3(0,0,-9),0.)
	ok("윗마을 장승에서 달빛길에 오른다",adv(3.,func():
		if r.state=="air" and r.v.y<0. and r.twice: r.want=.1
		return r.state=="rail" and r.line.kind=="달빛길"))
	ok("달빛길을 끝까지 타고 광장에 내린다",adv(40.,func(): return r.state=="ground" and r.pos.y<3. and r.pos.z>20.))
	put(Vector3(-6.2,7.8,38),Vector3(0,-1,-9),0.)
	ok("전깃줄을 탄다",adv(2.,func(): return r.state=="rail" and r.line.kind=="전깃줄"))
	put(Vector3(0,.2,30),Vector3(0,0,-8),0.)
	adv(.3)
	a.press_jump()
	adv(.35)
	a.press_trick()
	a.press_jump()
	adv(1.6)
	a.press_trick()
	adv(.3)
	ok("뛰기, 도약, 묘기, 질주",seen.has("jump") and seen.has("twice") and seen.has("flip") and seen.has("boost"))
	# 도깨비불이 벽 속에 있지 않고, 땅이나 탈 것에서 닿는 높이인지
	var far=[]
	for i in a.town.wisps.size():
		var o=a.town.wisps[i]
		var near=false
		for l in a.town.rails:
			if l.box.grow(2.).has_point(o) and r.nearest(l,o)[0]<2.4: near=true
		var h=r.ray(o,o-Vector3(0,4.4,0))
		if not near and h==null: far.append([i,o])
	ok("도깨비불 %d개가 모두 닿는 자리 %s"%[a.town.wisps.size(),far],far.is_empty())
	# 아무렇게나 3분
	var g=RandomNumberGenerator.new()
	g.seed=5
	seen.clear()
	var falls=[0]
	r.did.connect(func(w,_d): if w=="back": falls[0]+=1)
	var still=0.
	var worst=0.
	put(Vector3(0,.2,30),Vector3.ZERO,0.)
	for i in 180*6:
		if i%5==0: a.auto=Vector2(g.randf_range(-1,1),g.randf_range(-1,.5)).normalized()
		if g.randf()<.25: a.press_jump()
		if g.randf()<.16: a.press_trick()
		if g.randf()<.2: a.yaw+=g.randf_range(-1.5,1.5)
		var p=r.pos
		adv(1./6.)
		still=still+1./6. if r.pos.distance_to(p)<.05 else 0.
		worst=maxf(worst,still)
	print("     3분: 모은 불 %d, 떨어짐 %d, 가장 오래 멈춤 %.1f초, 점수 %d, 묘기 %s"%[a.got.size(),falls[0],worst,a.score,tricks.keys()])
	ok("끼이거나 자주 떨어지지 않는다",worst<2.5 and falls[0]<4)
	print("결과 ","실패 %d"%bad if bad else "모두 통과")
	a.queue_free()
	await process_frame
	quit(1 if bad else 0)
