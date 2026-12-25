extends Node3D
# 동네 사람들. 길을 돌고, 서서 놀고, 보드가 휙 지나가면 놀라고, 멋진 묘기에는 응원하고, 몬스터가 오면 피한다.
const Doll=preload("res://doll.gd")
const PEOPLE=[
{"wear":"shirt","top":"f4f4fa","legs":"skirt","bottom":"3a4a8a","hair":"5a3a4a","style":"tail","face":4,"bag":"ff8ab8","shoe":"6a4a4a","sock":"ffffff"},
{"wear":"shirt","top":"8fd86a","hood":"6fbe50","legs":"pants","bottom":"4a4f7a","hair":"3a3450","style":"short","face":6,"shoe":"ffffff"},
{"wear":"coat","top":"3a4270","legs":"slacks","bottom":"2f3350","hair":"3a3a4c","style":"short","face":6,"glasses":"2a2438","shoe":"4a3434"},
{"wear":"tshirt","top":"ff5fa8","legs":"pants","bottom":"3a3060","hair":"7fd8f4","style":"long","face":4,"cap":"3a3060","shoe":"ffe14a"},
{"wear":"shirt","top":"c86ab8","legs":"slacks","bottom":"7a6a9a","hair":"c4c0d0","style":"perm","face":8,"shoe":"8a6ab8","small":.92},
{"wear":"coat","top":"6a7ac0","tee":"f0e6d0","legs":"slacks","bottom":"4a4a64","hair":"dcd8e4","style":"bald","face":8,"shoe":"5a4a4a","small":.97},
{"wear":"tshirt","top":"ffb84a","legs":"slacks","bottom":"3f5fa8","hair":"6a4636","style":"bob","face":6,"apron":"ffffff","shoe":"ffffff"},
{"wear":"shirt","top":"4fc8c0","legs":"skirt","bottom":"fff0d8","hair":"7a4c38","style":"long","face":4,"shoe":"ff8a8a"},
{"wear":"tshirt","top":"ffe14a","legs":"shorts","bottom":"4a7fd8","hair":"4a363c","style":"short","face":10,"cap":"ff5a5a","shoe":"ffffff","small":.74},
{"wear":"jacket","top":"2fb8a0","hem":"1f7a6c","legs":"pants","bottom":"333a4c","hair":"3a3450","style":"short","face":6,"helmet":"3fe0c0","shoe":"3a3450","bag":"2fb8a0"},
{"wear":"tshirt","top":"ff9ac8","legs":"skirt","bottom":"b08aff","hair":"9a5a34","style":"tail","face":10,"shoe":"ffffff","small":.72}]
const WOW=["우와!","멋지다!","최고!","대박!","나이스!"]
const EEK=["어머!","으악!","깜짝이야!","살살 가!","어이쿠!"]
var game
var all=[]
var tick=0
var friends={}       # 구해 준 이웃. 다음에 켜도 기억한다
const SNACK=["쫀득이","별사탕","컵볶이","꽈배기","얼음 쭈쭈","달고나"]
const THANK=["구해 줘서 고마워!","살았다! 고마워!","너 진짜 멋있다!"]
const HELLO=["어, 너구나! 이거 먹어!","저번에 고마웠어! 받아!","우리 동네 영웅 왔다!","또 왔네! 간식 줄게!"]

func setup(g):
	game=g
	Doll.load_moves()
	for w in game.town.walks.size():
		var path=game.town.walks[w]
		var n=3 if w<3 else 2
		for i in n: add(PEOPLE[(w*3+i*2+1)%PEOPLE.size()],{"path":path,"at":float(i)/n,"mode":"walk","speed":1.25+.18*((i*7+w)%3),"clip":["walk","formal","walk","carry"][(i+w)%3]})
	if FileAccess.file_exists("user://friends.json"):
		var q=JSON.parse_string(FileAccess.get_file_as_string("user://friends.json"))
		if q is Array: for i in q: friends[int(i)]=true
	for s in game.town.stands: add(PEOPLE[s[3]%PEOPLE.size()],{"mode":"stand","home":s[0],"yaw":s[1],"clip":s[2]})

func add(look,d):
	var o=Doll.new()
	add_child(o)
	o.dress(look,false)
	o.scale=Vector3.ONE*look.get("small",1.)*1.10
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

# 가까운 이웃이 고마워하고, 그 뒤로 나를 기억한다.
func thank(o):
	var best=-1
	var d=15.
	for i in all.size():
		var q=(all[i].pos+all[i].off).distance_to(o)
		if q<d and not friends.has(i):
			d=q
			best=i
	if best<0: return
	befriend(best)
	react(all[best],"yes")
	say(all[best],THANK,"b8f0a0")
	if friends.size() in [5,10,20,all.size()]: game.tell("친구가 된 이웃 %d명!"%friends.size())

func befriend(i):
	if friends.has(i): return
	friends[i]=true
	all[i].hello=30.
	if DisplayServer.get_name()=="headless": return
	var f=FileAccess.open("user://friends.json",FileAccess.WRITE)
	if f!=null: f.store_string(JSON.stringify(friends.keys()))

func cheer():
	if all.any(func(d): return d.o.visible and d.o.global_position.distance_to(game.rider.pos)<17.): game.audio.voice("cheer",-9.)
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
		# 물든 구역의 이웃은 숨어 있다가 색이 돌아오면 나온다.
		var show=far<44. and not game.story.stained(base) and ((base-eye).dot(fwd)>-3. or far<6.)
		d.o.visible=show
		if not show: continue
		d.o.body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if far<16. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 나를 기억하는 이웃은 손을 흔들고 간식을 던져 준다.
		if friends.has(i):
			d.hello=d.get("hello",4.)-dt
			if d.hello<=0. and game.mode=="play" and base.distance_to(p)<10. and d.act=="":
				d.hello=38.
				react(d,"throw")
				say(d,HELLO,"ffe9a0")
				game.props.snack(d.o.global_position+Vector3(0,1.4,0),SNACK[(i+tick)%SNACK.size()])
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
		d.hold=d.get("hold",randf()*.08)+dt
		if d.hold<(1./24. if far<14. else (1./14. if far<26. else 1./7.)): continue
		var dt2=d.hold
		d.hold=0.
		var j
		if d.act!="":
			d.act_t+=dt2
			if d.act_t>=Doll.span(d.act): d.act=""
		var base_clip="sprint" if scared else d.clip
		j=Doll.clip(base_clip,d.t*(1.25 if d.mode=="walk" and not scared else 1.))
		if d.act!="":
			var q=Doll.clip(d.act,d.act_t)
			var w=minf(1.,minf(d.act_t*8.,(Doll.span(d.act)-d.act_t)*6.))
			if d.clip in ["sit","sittalk"]:
				for m in range(1,10): j[m]=j[m].lerp(j[0]+q[m]-q[0],w)
			else: j=Doll.mix_(j,q,w)
		o.apply(Doll.fit(j,d.clip in ["sit","sittalk"]))
