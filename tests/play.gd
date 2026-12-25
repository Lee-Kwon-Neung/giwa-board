extends SceneTree
# 시험: 구역 되찾기와 대장, 의뢰 일곱 가지, 딱지 열두 장, 보드, 성장, 딱 맞춰 누르기, 3분 한 판과 유령, 저장.
var a
var S
var F
var r
var bad=0
func _initialize(): run.call_deferred()
func ok(n,c):
	print("OK   " if c else "FAIL ",n)
	if not c: bad+=1
func adv(s,f=null):
	for i in int(s*60.):
		a.step(1./60.)
		if f!=null and f.call(): return true
	return false
func put(p,v=Vector3.ZERO,dir=Vector2.ZERO):
	r.pos=p; r.v=v; r.state="air"; r.n=Vector3.UP; r.up=Vector3.UP; r.free=0.; r.cool=0.; r.wall=0.; r.spirit=100.; r.boost=0.; r.twice=true; r.spin=0.; r.airtime=0.; r.line=null
	a.auto=dir; a.pad_t=0.
	if v.length()>.1: r.ahead=v.normalized()
func calm():
	F.clear()
	F.spawn_t=1e9
	F.wait=1e9
func run():
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.cinema.instant=true
	for i in 4: await physics_frame
	S=a.story
	F=a.fight
	r=a.rider
	adv(1.)
	a.start()
	S.call_t=1e9
	calm()
	# 구역과 대장
	ok("처음에는 세 곳이 물들어 있다",S.wash.all(func(w): return w>.9) and a.crowd.all.any(func(d): return S.stained(d.pos)))
	for i in 3:
		var z=S.ZONES[i]
		calm()
		put(z.lair+Vector3(3,.3,-4))
		adv(.5)
		ok("%s 안에 있다"%z.name,S.here==i)
		F.spawn_t=.1
		ok("물든 구역에 몬스터가 나온다",adv(8.,func(): return F.alive()>0))
		calm()
		for n in S.NEED:
			F.wait=1e9
			var f=F.wake("box",z.lair+Vector3(0,0,2))
			f.t=1.
			F.strike(f,99.,Vector3(0,0,1),false,"fin")
			adv(.1)
			a.stop=0.
			f.on=false
		ok("여섯을 물리치면 대장 차례",S.zones[i].left==0)
		ok("%s이 나온다"%z.title,adv(3.,func(): return F.chief!=null and S.chief_zone==i))
		var c=F.chief
		F.wait=1e9
		F.spawn_t=1e9
		c.t=1.
		var hp=c.hp
		F.strike(c,1.,Vector3(0,0,1))
		ok("틈이 없으면 잘 안 듣는다",hp-c.hp<.4)
		# 저절로 틈이 생기는지
		var opened=adv(40.,func():
			F.wait=1e9
			F.hurt_t=1.
			r.pos=z.lair+Vector3(5,.1,-6)
			r.v=Vector3.ZERO
			return c.open>0.)
		ok("%s에게 틈이 생긴다"%z.title,opened)
		hp=c.hp
		F.strike(c,1.,Vector3(0,0,1))
		ok("틈에는 잘 듣는다",hp-c.hp>.9)
		c.open=2.
		F.strike(c,999.,Vector3(0,0,1),true)
		ok("%s을 되찾는다"%z.name,S.zones[i].free and S.board_news==z.board or z.board in S.owned)
		adv(4.)
		ok("색이 돌아온다",S.wash[i]<.05)
	ok("다 되찾으면 먹통대왕이 온다",S.final and adv(12.,func(): return F.boss!=null))
	F.boss.t=1.
	F.strike(F.boss,9999.,Vector3(0,0,1),true)
	ok("한 바퀴를 마친다",S.round_==2 and S.rest>0. and not S.final)
	calm()
	adv(60.,func():
		F.spawn_t=1e9
		return not S.all_free())
	ok("쉬었다가 더 센 신호가 돌아온다",S.zones.all(func(z): return not z.free) and S.hard()>1.3)
	# 1.0: 글자, 묘기 아홉, 매뉴얼, 넘어졌다 일어나기, 같이 놀기, 비밀기지
	var boxes=[]
	for f in DirAccess.get_files_at("res://"):
		if not f.ends_with(".gd"): continue
		for c in FileAccess.get_file_as_string("res://"+f):
			if c.unicode_at(0)>32 and not a.hud.BIG.has_char(c.unicode_at(0)) and not a.hud.BRUSH.has_char(c.unicode_at(0)) and not c in boxes: boxes.append(c)
	ok("네모로 나오는 글자가 없다 %s"%[boxes],boxes.is_empty())
	calm()
	var kinds={}
	for w in [[Vector2.ZERO,2.],[Vector2(1,0),2.],[Vector2(-1,0),2.],[Vector2(0,1),2.],[Vector2(0,-1),2.],[Vector2.ZERO,9.],[Vector2(1,0),9.],[Vector2(-1,0),9.],[Vector2(0,1),9.],[Vector2(0,-1),9.]]:
		for n in 5:
			put(Vector3(2,3,30),Vector3(0,w[1],-8),w[0])
			a.yaw=0.
			adv(.03)
			a.auto=w[0]
			r.v.y=w[1]
			r.flip()
			kinds[r.trick]=1
			adv(.2)
	ok("묘기 아홉 가지가 다 나온다 %d"%kinds.size(),kinds.size()==9)
	put(Vector3(2,1.2,30),Vector3(0,-1,-10))
	ok("손을 놓고 내리면 매뉴얼",adv(1.,func(): return r.manual>0.))
	for n in 3:
		put(Vector3(2,.2,30),Vector3(0,0,-9))
		adv(.3)
		r.wipe(n)
		ok("넘어졌다가 일어난다 %d"%n,r.bail>0. and adv(3.,func(): return r.bail<=0.))
	S.coins=50
	S.bond=20.
	for n in 4:
		put(Vector3(12,.2,30))
		ok("멈추면 놀 수 있다 %d"%n,adv(5.,func(): return F.can_play()))
		var b0=S.bond
		F.play_with()
		adv(4.)
		ok("같이 놀면 친해진다 %s"%F.fun_last,S.bond>b0 and F.fun=="" and a.hero.touch==null)
	put(a.base_.AT+Vector3(0,.3,2.))
	ok("비밀기지에 들어간다",adv(2.,func(): return a.base_.inside))
	calm()
	# 의뢰
	calm()
	for i in 3: S.zones[i].free=true
	S.rest=1e9
	adv(4.)
	for k in S.ASK:
		put(Vector3(2,.3,28))
		F.clear()
		F.spawn_t=1e9
		a.combo.clear()   # 앞 의뢰에서 이어 온 묘기로 바로 끝나지 않게
		S.new_call(k)
		if S.call==null:
			ok("의뢰 %s"%k,false)
			continue
		put(S.call.spots[0]+Vector3(1.,.3,1.))
		adv(.2)
		var began=S.call!=null and S.call.state==2
		var d0=S.done
		for n in 12:
			if S.call==null: break
			match k:
				"send","find": put(S.call.spots[0]+Vector3(.3,.2,.3))
				"show":
					for q in 5: r.did.emit("trick",["시험%d"%q,10])
				"chase":
					F.clear()
					F.spawn_t=1e9
					var f=F.wake("box",r.pos+Vector3(3,0,3))
					f.t=1.
					F.strike(f,99.,Vector3(0,0,1),false,"fin")
					a.stop=0.
				_:
					var list=a.props.list.filter(func(q): return q.k==k)
					a.props.list[a.props.list.find(list[n%list.size()])].cool=0.
					a.props.hit(list[n%list.size()],Vector3(0,0,-1),5.)
			adv(.15)
		ok("의뢰 %s: %s"%[k,S.ASK[k][0][1]],began and S.call==null and S.done==d0+1)
	S.call=null
	# 의뢰 자리가 모두 갈 수 있는 곳인지
	var lost=[]
	for i in a.crowd.all.size():
		var d=a.crowd.all[i]
		if d.mode!="stand": continue
		var h=r.ray(d.pos+Vector3(0,2.5,0),d.pos-Vector3(0,1.5,0))
		if h==null: lost.append(d.pos)
	ok("의뢰인 자리에 설 수 있다 %s"%[lost],lost.is_empty())
	# 딱지와 보드
	S.coins=500
	for i in 200: if S.cards.size()<12: S.draw_card()
	S.coins=500
	for i in 60: S.draw_card()
	ok("딱지 %d장을 모은다"%S.cards.size(),S.cards.size()==12 and S.worn.size()==3)
	S.worn=[1,10]
	ok("짝이 맞으면 더 세다",S.has(1)>S.has(1)/1.4 and S.has(1)==[0.,1.,1.5,2.][S.cards[1]]*1.5)
	var hits={}
	for i in 12:
		S.worn=[i]
		calm()
		put(Vector3(10,.3,30))
		adv(.4)
		var f=F.wake("vend",Vector3(10,0,33))
		f.t=1.
		f.cool=1e9
		var hp=f.hp
		F.hurt_t=9.
		match i:
			0:
				r.state="ground"; r.n=Vector3(0,0,1); S.sticks(1.)
			1: S.landed(1.)
			2:
				r.state="ground"; r.boost=1.; S.fire=[[f.p,2.,0.]]; S.sticks(.1); r.boost=0.
			3: hp=f.hp+1. if S.reach()>10. else f.hp
			4:
				put(Vector3(10,6,30))
				r.want=.1
				adv(.2)
				r.want=.1
				adv(.1)
				hp=f.hp+1. if S.extra and r.v.y>5. else f.hp
			5: hp=f.hp+1. if S.has(5)>0. else f.hp
			6: hp=f.hp+1. if S.eye()>1.3 else f.hp
			7:
				F.gauge=0.; F.stage=1
				r.state="rail"; S.sticks(1.); r.state="air"
				hp=f.hp+1. if F.gauge>3. else f.hp
			8:
				put(Vector3(10,1,31)); S.flipped()
			9:
				r.spirit=10.; S.sticks(1.)
				hp=f.hp+1. if r.spirit>13. else f.hp
			10: S.stomped(f.p+Vector3(1,0,0))
			11: S.puddle_t=0.; S.splashed()
		if hp<=f.hp: hits[i]=1
	ok("딱지 열두 장이 모두 일한다 %s"%[hits.keys().map(func(i): return S.CARDS[i][0])],hits.is_empty())
	S.worn=[]
	calm()
	var tops=[]
	for i in 4:
		S.ride(i)
		put(Vector3(0,.2,30),Vector3(0,0,-3),Vector2(0,-1))
		a.yaw=0.
		adv(1.)
		r.want=.1
		var y0=r.pos.y
		var top=[0.]
		adv(1.2,func():
			top[0]=maxf(top[0],r.pos.y-y0)
			return false)
		tops.append(snappedf(top[0],.1))
	ok("보드마다 뛰는 높이가 다르다 %s"%[tops],tops[1]>tops[0]+.5 and tops[2]<tops[1])
	S.ride(0)
	# 성장
	S.lv=1
	S.xp=0.
	S.gain(S.need()+1.)
	ok("레벨이 오른다",S.lv==2 and S.pal_power()>1.)
	for q in [[60.,1.,1,"날쌘"],[1.,60.,2,"힘센"]]:
		S.tricks=q[0]
		S.fights=q[1]
		F.stage=1
		F.gauge=100.
		a.press_pal()
		adv(3.5)
		ok("%s 진화: %s"%[q[3],F.title()],S.kin==q[2] and F.stage==2)
		F.stage=1
	# 온누리깨비: 천둥깨비로 딱! 세 번
	S.kin=1
	F.stage=3
	F.power=30.
	F.ding=0
	for i in 3: F.dinged()
	ok("딱! 세 번이면 온누리",F.duty()=="온누리!")
	a.press_pal()
	ok("온누리깨비가 된다: %s"%F.title(),F.stage==4 and F.ult>=100.)
	put(Vector3(2,2,34),Vector3(0,3,-8),Vector2(0,-1))
	r.hold=true
	adv(2.5)
	ok("하늘을 오른다 %.0fm"%r.pos.y,r.pos.y>12. and r.sky)
	r.hold=false
	F.power=.01
	adv(.2)
	ok("힘을 다 쓰면 업혀 잔다",F.stage==1 and F.nap>5. and F.duty()=="쿨쿨" and not r.sky)
	a.press_pal()
	ok("자는 동안은 부탁하지 않는다",F.stage==1 and not a.cinema.on)
	F.nap=0.
	# 연출: 모두 끝까지 틀고, 넘기기도 해 본다
	S.kin=0
	var C=a.cinema
	C.instant=false
	for q in ["open","s2","s3","s4","e4","intro","next0","next3"]:
		calm()
		put(Vector3(2,.3,30),Vector3(0,0,-5))
		adv(.2)
		for skip in [false,true]:
			var p1=r.pos
			var c1=a.clock
			var done_=[false]
			match q:
				"open": C.opening(func(): done_[0]=true)
				"intro":
					var f=F.wake("kick",Vector3(8,0,24))
					F.stage=1
					C.intro(f,"고가 밑 대장","왕쌩쌩이")
				"next0","next3": C.preview(int(q[4]),S.NEXT[int(q[4])])
				_:
					if q[0]=="s": S.seen.erase(q[1])
					F.stage=int(q[1])
					C.evolve(int(q[1]),int(q[1])-1)
			var n=0
			while C.on and n<60*80:
				n+=1
				a.step(1./60.)
				if skip and n%50==0: C.skip()
			ok("장면 %s %s %.1f초"%[q,"넘기기" if skip else "끝까지",n/60.],not C.on and r.pos==p1 and a.clock==c1 and a.hero.visible and F.pals[F.stage].visible and n>20)
			adv(.3)
	F.stage=1
	C.instant=true
	S.kin=0
	# 딱 맞춰 누르기
	calm()
	put(Vector3(12,3.5,34),Vector3(0,-1,-3),Vector2.ZERO)
	r.airtime=.4
	var p0=a.perfects
	for i in 90:
		a.step(1./60.)
		if r.state=="ground": break
		var h=r.pos.y+r.v.y*.13
		if h<.0 and r.v.y<-3.:
			a.press_trick()
			break
	adv(.4)
	ok("딱 착지",a.perfects==p0+1)
	for k in ["phone","kick"]:
		calm()
		put(Vector3(10,.1,30))
		adv(.3)
		var f=F.wake(k,Vector3(10,0 if k=="kick" else 1.5,24))
		f.t=1.
		f.cool=0.
		F.parry_t=0.
		p0=a.perfects
		var hp=f.hp
		var saw=adv(9.,func():
			F.wait=1e9
			F.hurt_t=0.
			if F.danger>.9:
				a.press_trick()
				return true
			return false)
		ok("%s 돌진을 딱 피하고 되갚는다"%F.NAME[k],saw and a.perfects==p0+1 and f.hp<hp)
		adv(1.)
	calm()
	put(Vector3(10,.1,30))
	adv(.3)
	F.parry_t=0.
	F.throw(Vector3(10,3,20),r.pos)
	p0=a.perfects
	adv(3.,func():
		if F.danger>.9:
			a.press_trick()
			return true
		return false)
	ok("날아오는 먹물을 딱 피한다",a.perfects==p0+1)
	# 가방
	var t0=a.t
	a.menu.show_("bag")
	adv(1.)
	ok("가방을 여는 동안 멈춘다",a.t==t0)
	a.menu.close()
	# 3분 한 판 두 번: 두 번째는 첫 번째 기록과 달린다
	var g=RandomNumberGenerator.new()
	g.seed=3
	var sizes=[]
	for n in 2:
		a.start_timed()
		ok("한 판 시작 (%d)"%(n+1),a.timed and a.score==0 and (a.ghost_run.rival!=null)==(n>0))
		var off=0.
		var seen=false
		for i in 200*6:
			if a.mode=="end": break
			if i%5==0: a.auto=Vector2(g.randf_range(-1,1),g.randf_range(-1,-.2)).normalized()
			if g.randf()<.25: a.press_jump()
			if g.randf()<.2: a.press_trick()
			if g.randf()<.1: a.press_pal()
			adv(1./6.)
			if n>0 and a.ghost_run.body.visible: seen=true
		ok("3분 뒤 결과가 나온다 %d점"%a.menu.res.score,a.mode=="end" and a.menu.open=="result" and a.menu.res.score>0)
		if n==0: ok("첫 기록이 남는다 (%d글자)"%S.record.ghost.length(),S.record.score==a.menu.res.score and S.record.ghost.length()<24000)
		else: ok("유령이 함께 달렸다",seen)
		a.menu.close()
	var q=a.ghost_run.open_(S.record,true)
	ok("기록을 다시 읽는다 %d칸"%q.n,q!=null and q.n>700)
	a.home()
	ok("처음 화면으로 돌아온다",a.mode=="title" and not a.timed)
	# 저장
	S.coins=77
	S.worn=[2,5]
	var f=FileAccess.open(S.SAVE,FileAccess.WRITE)
	f.store_string(JSON.stringify({"round":S.round_,"zones":S.zones,"xp":S.xp,"lv":S.lv,"coins":S.coins,"cards":S.cards,"worn":S.worn,"board":0,"owned":S.owned,"done":S.done,"who":3,"id":S.id,"record":S.record}))
	f.close()
	var N=load("res://story.gd").new()
	N.test=true
	N.game=a
	N.load_()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(S.SAVE))
	ok("저장한 것을 되살린다",N.coins==77 and N.worn==[2,5] and N.cards==S.cards and N.owned==S.owned and N.record.score==S.record.score and N.who==3)
	N.free()
	print("결과 ","실패 %d"%bad if bad else "모두 통과")
	a.queue_free()
	await process_frame
	quit(1 if bad else 0)
