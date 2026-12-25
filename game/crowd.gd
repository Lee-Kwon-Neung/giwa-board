extends Node3D
# 동네 사람들. 길을 돌고, 서서 놀고, 보드가 휙 지나가면 놀라고, 멋진 묘기에는 응원하고, 몬스터가 오면 피한다.
const Doll=preload("res://doll.gd")
const PEOPLE=[
{"top":"f4f4fa","sleeve":"3a4a8a","bottom":"6a6f8a","skirt":"3a4a8a","hair":"4a3040","style":"tail","face":4,"bag":"ff8ab8","shoe":"5a3a3a"},
{"top":"8fd86a","bottom":"4a4f6a","hair":"2a2438","style":"short","face":6,"shoe":"ffffff","stripe":1,"fat":1.12},
{"top":"ffffff","sleeve":"ffffff","bottom":"2f3350","hair":"2a2a38","style":"short","face":6,"glasses":"2a2438","shoe":"3a2a2a","bag":"6a5040"},
{"top":"ff5fa8","sleeve":"2a2440","bottom":"2a2440","hair":"8fe0ff","style":"long","face":4,"cap":"2a2440","shoe":"ffe14a","short":true},
{"top":"c86ab8","bottom":"6a5a8a","hair":"b8b4c4","style":"perm","face":8,"fat":1.2,"shoe":"8a6ab8","big":1.05,"small":.9},
{"top":"5a6ab0","sleeve":"5a6ab0","bottom":"3a3a50","hair":"d0ccd8","style":"bald","face":8,"fat":1.15,"shoe":"4a3a3a","small":.95},
{"top":"ffb84a","bottom":"3f5fa8","hair":"5a3a2a","style":"bob","face":6,"apron":"ffffff","shoe":"ffffff","short":true},
{"top":"4fc8c0","bottom":"f0e6d0","hair":"6a4030","style":"long","face":4,"skirt":"fff0d8","shoe":"ff8a8a"},
{"top":"ffe14a","bottom":"4a7fd8","hair":"3a2a30","style":"short","face":10,"cap":"ff5a5a","shoe":"ffffff","small":.7,"big":1.35,"shorts":true,"short":true},
{"top":"2fb8a0","sleeve":"2fb8a0","bottom":"2a3040","hair":"2a2438","style":"short","face":6,"helmet":"3fe0c0","shoe":"2a2438","bag":"2fb8a0"},
{"top":"ff9ac8","bottom":"8a6ad8","hair":"8a4a2a","style":"tail","face":10,"shoe":"ffffff","small":.68,"big":1.35,"skirt":"b08aff","short":true}]
const WOW=["우와!","멋지다!","최고!","대박!","나이스!"]
const EEK=["어머!","으악!","깜짝이야!","살살 가!","어이쿠!"]
var game
var all=[]
var tick=0

func setup(g):
	game=g
	Doll.load_moves()
	for w in game.town.walks.size():
		var path=game.town.walks[w]
		var n=3 if w<3 else 2
		for i in n: add(PEOPLE[(w*3+i*2+1)%PEOPLE.size()],{"path":path,"at":float(i)/n,"mode":"walk","speed":1.25+.18*((i*7+w)%3),"clip":["walk","formal","walk","carry"][(i+w)%3]})
	for s in game.town.stands: add(PEOPLE[s[3]%PEOPLE.size()],{"mode":"stand","home":s[0],"yaw":s[1],"clip":s[2]})

func add(look,d):
	var o=Doll.new()
	add_child(o)
	o.dress(look,false)
	o.scale=Vector3.ONE*look.get("small",1.)*1.06
	d.o=o
	d.t=randf()*5.
	d.act=""
	d.act_t=0.
	d.cool=0.
	d.off=Vector3.ZERO
	d.pos=d.get("home",Vector3.ZERO)
	d.dir=Vector3.FORWARD
	if d.mode=="walk":
		d.run=[0.]
		var p=d.path
		for i in p.size(): d.run.append(d.run[-1]+p[i].distance_to(p[(i+1)%p.size()]))
		d.s=d.at*d.run[-1]
	all.append(d)

func say(d,list,col="fff6dc"):
	game.bubble(d.o.global_position+Vector3(0,2.1*d.o.scale.y,0),list[randi()%list.size()],col)

func react(d,n,t0=0.):
	d.act=n
	d.act_t=t0

func cheer():
	for d in all:
		if d.o.visible and d.act=="" and d.o.global_position.distance_to(game.rider.pos)<17. and randf()<.5:
			react(d,"yes")
			if randf()<.35: say(d,WOW,"ffe14a")

func run(dt):
	tick+=1
	var p=game.rider.pos
	var eye=game.cam_at
	var fwd=-game.cam.global_basis.z
	for i in all.size():
		var d=all[i]
		d.t+=dt
		d.cool-=dt
		var base=d.pos
		var scared=false
		if d.mode=="walk":
			var foe=game.fight.near(base+d.off,7.)
			scared=foe!=null
			d.s=fposmod(d.s+dt*d.speed*(2.6 if scared else (0. if d.act!="" else 1.)),d.run[-1])
			var k=0
			while d.run[k+1]<d.s: k+=1
			var a=d.path[k]
			var b=d.path[(k+1)%d.path.size()]
			base=a.lerp(b,(d.s-d.run[k])/maxf(.01,d.run[k+1]-d.run[k]))
			d.dir=d.dir.lerp((b-a).normalized(),1.-exp(-dt*6.)).normalized()
			d.pos=base
		var far=base.distance_to(eye)
		var show=far<58. and ((base-eye).dot(fwd)>-3. or far<6.)
		d.o.visible=show
		if not show: continue
		# 보드가 스치면 옆으로 비킨다.
		var away=base+d.off-p
		away.y*=.4
		var sp=game.rider.v.length()
		if game.mode=="play" and away.length()<2.3 and sp>5. and d.clip not in ["sit","sittalk"]:
			var side=Vector3(-game.rider.v.z,0,game.rider.v.x).normalized()
			d.goal=side*signf(side.dot(away)+.001)*1.5
			if d.cool<=0.:
				d.cool=3.5
				react(d,"hit")
				say(d,EEK)
				game.near_miss()
		elif d.cool<2.3: d.goal=Vector3.ZERO
		d.off=d.off.lerp(d.get("goal",Vector3.ZERO),1.-exp(-dt*(9. if d.get("goal",Vector3.ZERO)!=Vector3.ZERO else 2.)))
		var o=d.o
		o.position=base+d.off
		var yaw=atan2(-d.dir.z,d.dir.x) if d.mode=="walk" else d.yaw
		o.rotation.y=yaw
		# 먼 사람은 드문드문 움직인다.
		if far>24. and (tick+i)%3: continue
		var j
		if d.act!="":
			d.act_t+=dt*(3. if far>24. else 1.)
			if d.act_t>=Doll.span(d.act): d.act=""
		var base_clip="sprint" if scared else d.clip
		j=Doll.clip(base_clip,d.t*(1.25 if d.mode=="walk" and not scared else 1.))
		if d.act!="":
			var q=Doll.clip(d.act,d.act_t)
			var w=minf(1.,minf(d.act_t*8.,(Doll.span(d.act)-d.act_t)*6.))
			if d.clip in ["sit","sittalk"]:
				for m in range(1,10): j[m]=j[m].lerp(j[0]+q[m]-q[0],w)
			else: j=Doll.mix_(j,q,w)
		o.apply(j)
