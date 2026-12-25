extends Node3D
# 3분 한 판의 기록: 내 길을 적고, 상대의 최고 기록을 유령으로 달리게 한다.
const Doll=preload("res://doll.gd")
const Kit=preload("res://kit.gd")
const STEP=.25
const SIZE=11
const TIME=180.
var game
var book=StreamPeerBuffer.new()
var next=0.
var others=[]        # 다른 사람 기록 [{id who score ghost}]
var rival=null       # 지금 함께 달리는 기록 {who, score, data, n}
var body
var beat=0.
var post
var get_
var base=""
var state="off"      # off, wait, ok, fail

func setup(g):
	game=g
	body=Doll.new()
	add_child(body)
	body.dress({"wear":"jacket","top":"bfe8ff","hood":"8fd0ff","hem":"8fd0ff","tee":"e8fbff","legs":"pants","bottom":"7fb8f0","hair":"6aa8f0","style":"short","skin":"d8f4ff","shoe":"ffffff","face":6},true)
	body.scale=Vector3.ONE*1.05
	body.shade("tint",Color(.55,.88,1.,.45))
	var k=Kit.new()
	k.hard=false
	k.box(Vector3(0,.10,0),Vector3(1.25,.04,.32),"8fd0ff",0)
	for x in [-.36,.36]: k.tube(Vector3(x,.06,-.15),Vector3(x,.06,.15),.06,.06,"ffffff",0,8)
	body.add_child(k.node())
	body.visible=false
	if OS.has_feature("web"):
		base=str(JavaScriptBridge.eval("location.origin+location.pathname.replace(/[^/]*$/,'')",true))
		get_=HTTPRequest.new()
		post=HTTPRequest.new()
		for q in [get_,post]:
			q.timeout=8.
			add_child(q)
			q.request_completed.connect(heard)
		ask()

func ask():
	if get_==null or get_.get_http_client_status()!=HTTPClient.STATUS_DISCONNECTED: return
	state="wait" if state=="off" else state
	if get_.request(base+"record.jsp")!=OK: state="fail"

func heard(_r,code,_h,raw):
	if code!=200:
		state="fail"
		return
	var d=JSON.parse_string(raw.get_string_from_utf8())
	if not d is Array:
		state="fail"
		return
	state="ok"
	others=[]
	for q in d:
		if q is Dictionary and q.has("score") and str(q.get("id",""))!=game.story.id: others.append({"who":clampi(int(q.get("who",0)),0,7),"score":int(q.score),"ghost":str(q.get("ghost",""))})

func board():
	# 순위표: [이름 번호, 점수, 나인지]
	var a=others.map(func(q): return [q.who,q.score,false])
	if game.story.record.score>0: a.append([game.story.who,game.story.record.score,true])
	a.sort_custom(func(x,y): return x[1]>y[1])
	return a

func open_(q,me):
	var raw=Marshalls.base64_to_raw(q.ghost) if q.ghost!="" else PackedByteArray()
	if raw.size()<SIZE*8 or raw.size()%SIZE!=0: return null
	return {"who":q.who if not me else game.story.who,"score":q.score,"data":raw,"n":raw.size()/SIZE,"me":me}

func begin():
	book=StreamPeerBuffer.new()
	next=0.
	rival=null
	# 내 기록 바로 위의 상대, 없으면 가장 잘한 상대, 그것도 없으면 내 최고 기록
	var mine=game.story.record.score
	var up=others.filter(func(q): return q.score>mine)
	up.sort_custom(func(a,b): return a.score<b.score)
	var list=up+others.filter(func(q): return q.score<=mine)
	for q in list:
		rival=open_(q,false)
		if rival!=null: break
	if rival==null and mine>0: rival=open_(game.story.record,true)

func spot(at):
	var i=clampf(at/STEP,0.,rival.n-1.001)
	var o=[]
	for j in [int(i),mini(rival.n-1,int(i)+1)]:
		var b=j*SIZE
		var d=rival.data
		o.append([Vector3(d.decode_s16(b),d.decode_s16(b+2),d.decode_s16(b+4))*.01,d.decode_u8(b+6)/255.*TAU,d.decode_u32(b+7)])
	var f=i-int(i)
	var act=o[0][2]>>30
	return [o[0][0].lerp(o[1][0],f),lerp_angle(o[0][1],o[1][1],f),int(lerpf(o[0][2]&0x3fffffff,o[1][2]&0x3fffffff,f)),act]

func now_score(): return game.score+game.base*game.many()
var ahead_by=0

func run(dt):
	body.visible=false
	if not game.timed or game.mode!="play": return
	var at=TIME-game.left
	if at>=next and next<=TIME:
		next+=STEP
		var R=game.rider
		var p=(R.pos*100.).round()
		book.put_16(clampi(int(p.x),-32000,32000))
		book.put_16(clampi(int(p.y),-32000,32000))
		book.put_16(clampi(int(p.z),-32000,32000))
		book.put_u8(int(fposmod(atan2(R.ahead.x,R.ahead.z),TAU)/TAU*255.))
		book.put_u32(mini(now_score(),0x3fffffff)|((1 if R.state=="air" else (2 if R.state=="rail" else 0))<<30))
	if rival==null: return
	var q=spot(at)
	ahead_by=now_score()-q[2]
	var far=q[0].distance_to(game.cam_at)
	body.visible=far>2.2 and far<70.
	body.position=q[0]
	body.rotation.y=q[1]-PI*.5+PI*.5
	beat+=dt
	if beat>.05:
		beat=0.
		body.apply(Doll.fit(Doll.clip(["crouch","air","slide"][clampi(q[3],0,2)],game.t),false))

func finish(score):
	# 최고 기록이면 간직하고 보관함에 보낸다.
	var S=game.story
	if score<=S.record.score: return false
	S.record={"score":mini(score,999999999),"ghost":Marshalls.raw_to_base64(book.data_array)}
	S.save()
	send()
	return true

func send():
	var r=game.story.record
	if post==null or r.score<=0 or r.ghost=="": return
	post.request(base+"record.jsp",["Content-Type: text/plain"],HTTPClient.METHOD_POST,"%s %d %d %s"%[game.story.id,game.story.who,r.score,r.ghost])
