extends SceneTree
# 시험: 언덕, 벽, 옥상, 계단, 반원 스케이트장, 환풍구, 네온 노선을 정해진 입력으로 타 보고, 전투와 진화, 동네 사람을 확인한 뒤 3분 동안 아무렇게나 눌러 본다.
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
	a.fight.spawn_t=1e9
	var r=a.rider
	var seen={}
	var tricks={}
	r.did.connect(func(w,d):
		seen[w]=1
		if w=="trick": tricks[d[0]]=1)
	a.auto=Vector2(0,-1)
	ok("언덕을 올라 윗마을까지",adv(9.,func(): return r.pos.y>11.5 and r.pos.z<-44.))
	put(Vector3(-13,.3,20),Vector3(0,0,-16),0.)
	ok("비탈과 벽을 타고 옥상에 오른다",adv(6.,func(): return r.state=="ground" and r.on_roof))
	put(Vector3(-46+3.5,.3,30),Vector3(-12,0,-3),PI*.5)
	ok("벽돌담을 수직으로 탄다",adv(2.,func(): return r.on_wall() and r.pos.y>3.4))
	put(Vector3(36,12.5,-37),Vector3(0,0,6),PI)
	ok("긴 계단을 내려온다",adv(9.,func(): return r.pos.y<.3 and r.pos.z>8.))
	put(Vector3(20,-1.5,49),Vector3(-6,0,4),PI*.5,Vector2(-.6,-.7))
	var lo=0.
	var hi=-9.
	for i in 300:
		a.step(1./60.)
		lo=minf(lo,r.pos.y)
	ok("반원 스케이트장 바닥을 달린다",lo<-2.6)
	for i in a.town.pads.size():
		var q=a.town.pads[i][0]
		put(q+Vector3(0,.4,0),Vector3(0,0,-.1),0.,Vector2.ZERO)
		var top=[q.y]
		adv(1.6,func():
			top[0]=maxf(top[0],r.pos.y)
			return false)
		ok("환풍구 %d이 띄워 준다 (%.1fm)"%[i,top[0]-q.y],top[0]-q.y>4.5)
	put(Vector3(8.5,12.3,-44.5),Vector3(0,0,-9),0.)
	ok("윗마을 환풍구에서 네온 노선에 오른다",adv(3.,func():
		if r.state=="air" and r.v.y<0. and r.twice: r.want=.1
		return r.state=="rail" and r.line.kind=="네온 노선"))
	ok("네온 노선을 끝까지 타고 광장에 내린다",adv(40.,func(): return r.state=="ground" and r.pos.y<3. and r.pos.z>20.))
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
	# 전투: 파트너가 알아서 때리고, 질주로 들이받고, 위에서 밟는다
	var F=a.fight
	put(Vector3(12,.1,30),Vector3.ZERO,0.,Vector2.ZERO)
	F.clear()
	F.spawn_t=1e9
	var k=F.kills
	F.wake("blob",Vector3(12,0,20))
	ok("파트너가 알아서 몬스터를 물리친다",adv(12.,func(): return F.kills>k))
	F.wake("crab",Vector3(0,0,22))
	put(Vector3(0,.1,34),Vector3(0,0,-9),0.)
	F.wait=99.
	adv(.7)
	r.spirit=100.
	r.flip()
	k=F.HP.crab
	ok("질주로 들이받는다",adv(2.,func(): return F.foes.any(func(f): return f.k=="crab" and f.on and (f.hp<k or f.dead>0.))))
	F.clear()
	F.spawn_t=1e9
	F.wait=99.
	var b=F.wake("crab",Vector3(3,0,28))
	adv(.8)
	put(b.p+Vector3(0,3.4,0),Vector3(0,-2,0),0.,Vector2.ZERO)
	ok("위에서 밟고 튀어 오른다",adv(1.2,func(): return b.hp<7. and r.v.y>6.))
	F.clear()
	F.spawn_t=1e9
	put(Vector3(12,.1,30),Vector3.ZERO,0.,Vector2.ZERO)
	seen.erase("hurt")
	b=F.wake("crab",Vector3(12,0,24))
	F.wait=99.
	F.gauge=100.
	ok("가만히 있으면 부딪혀 튕겨 난다",adv(9.,func():
		F.wait=99.
		return seen.has("hurt")))
	F.clear()
	F.spawn_t=1e9
	for n in [2,3]:
		F.gauge=100.
		a.auto=Vector2(0,-1)
		a.press_pal()
		adv(2.5)
		ok("%s로 진화한다"%F.NAMES[n],F.stage==n and F.pals[n].visible)
	put(Vector3(4,.1,36),Vector3.ZERO,0.,Vector2.ZERO)
	F.kills=F.boss_due
	F.spawn_t=.5
	ok("먹통대왕이 나온다",adv(3.,func(): return F.boss!=null))
	F.spawn_t=1e9
	F.power=60.
	F.wait=0.
	var won=false
	for q in 20:
		put(Vector3(4,.1,38),Vector3.ZERO,0.,Vector2.ZERO)
		won=won or adv(3.,func(): return F.boss==null)
	ok("천둥깨비와 함께 먹통대왕을 이긴다",won)
	F.power=.2
	adv(4.)
	ok("시간이 지나면 찌릿으로 돌아온다",F.stage==1)
	# 사람들: 땅 위에 서 있고 벽 속에 없다
	var lost=[]
	for d in a.crowd.all:
		var o=d.pos
		if d.mode=="walk":
			for q in 24:
				var z=d.run[-1]*q/24.
				var i=0
				while d.run[i+1]<z: i+=1
				o=d.path[i].lerp(d.path[(i+1)%d.path.size()],(z-d.run[i])/(d.run[i+1]-d.run[i]))
				var h=r.ray(o+Vector3(0,1.5,0),o-Vector3(0,.5,0))
				if h==null or absf(h.position.y-o.y)>.12: lost.append(o)
		else:
			var h=r.ray(o+Vector3(0,2.,0),o-Vector3(0,.5,0))
			if h==null or absf(h.position.y-o.y)>.12 and not d.clip in ["sit","sittalk"]: lost.append(o)
	ok("동네 사람 %d명이 땅 위를 다닌다 %s"%[a.crowd.all.size(),lost],lost.is_empty())
	var buried=[]
	for q in a.town.dens:
		var h=r.ray(q+Vector3(0,3,0),q-Vector3(0,1,0))
		if h==null or absf(h.position.y-q.y)>.3: buried.append(q)
	ok("몬스터 자리가 모두 땅 위 %s"%[buried],buried.is_empty())
	F.spawn_t=1.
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
	print("     물리친 몬스터 %d"%F.kills)
	print("     3분: 모은 불 %d, 떨어짐 %d, 가장 오래 멈춤 %.1f초, 점수 %d, 묘기 %s"%[a.got.size(),falls[0],worst,a.score,tricks.keys()])
	ok("끼이거나 자주 떨어지지 않는다",worst<2.5 and falls[0]<4)
	print("결과 ","실패 %d"%bad if bad else "모두 통과")
	a.queue_free()
	await process_frame
	quit(1 if bad else 0)
