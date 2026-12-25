extends Control
const Art=preload("res://art.gd")
# 가방과 결과 화면. 여는 동안 놀이는 멈춘다.
var game
var open=""          # "", bag, result
var tab=0
var hits=[]          # [네모, 할 일]
var res={}
var u=1.
const TABS=["딱지","보드","파트너","동네"]
var H

func _ready():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	H=game.hud

func show_(what):
	open=what
	game.stick=Vector2.ZERO
	game.rider.hold=false
	game.audio.hit("flap",-12.,1.3)
	queue_redraw()

func close():
	open=""
	game.audio.hit("flap",-14.,.9)
	queue_redraw()

func press(p):
	for q in hits:
		if q[0].has_point(p):
			q[1].call()
			queue_redraw()
			return

func put(r_,round_,col,edge=H.INK,w=3.):
	H.paint.call(self,Rect2(r_.position-Vector2(w,w)*u,r_.size+Vector2(w,w)*2.*u),round_+w*u,edge)
	H.paint.call(self,r_,round_,col)

func say(p,s,size_,col,edge=0.,mid=true):
	var n=maxi(8,int(size_*u))
	var w=H.BIG.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	var q=Vector2(p.x-(w*.5 if mid else 0.),p.y)
	if edge>0.: draw_string_outline(H.BIG,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,int(edge*u),H.INK)
	draw_string(H.BIG,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,col)

func fit(p,s,size_,w,col,mid=true):
	# 칸보다 길면 줄인다.
	while size_>8 and H.BIG.get_string_size(s,0,-1,int(size_*u)).x>w: size_-=1
	say(p,s,size_,col,0.,mid)

func button(r_,s,col,do):
	put(r_,12*u,col)
	fit(r_.get_center()+Vector2(0,6*u),s,17,r_.size.x-10*u,H.PAPER)
	hits.append([r_,do])

func _draw():
	hits=[]
	if open=="": return
	size=get_viewport_rect().size
	u=H.u
	draw_rect(Rect2(Vector2.ZERO,size),Color(.10,.06,.16,.62))
	if open=="result": return result()
	var tall=size.y>size.x
	var w=minf(size.x-20*u,620*u)
	var h=minf(size.y-(110*u if tall else 24*u),620*u)
	var B=Rect2(Vector2((size.x-w)*.5,(size.y-h)*.5),Vector2(w,h))
	put(B,20*u,Color("fdf3dc"),H.INK,5.)
	var tw=(w-64*u)/4.
	for i in 4:
		var r_=Rect2(B.position+Vector2(10*u+i*tw,10*u),Vector2(tw-6*u,36*u))
		put(r_,10*u,H.RED if tab==i else Color("8a7fa8"),H.INK,2.)
		fit(r_.get_center()+Vector2(0,6*u),TABS[i],16,tw-14*u,H.PAPER)
		hits.append([r_,func(): tab=i])
	var x=Rect2(B.end.x-46*u,B.position.y+10*u,36*u,36*u)
	put(x,18*u,H.INK,H.INK,1.)
	say(x.get_center()+Vector2(0,6*u),"X",17,H.PAPER)
	hits.append([x,close])
	var C=Rect2(B.position+Vector2(14,60)*u,B.size-Vector2(28,72)*u)
	match tab:
		0: cards(C)
		1: boards(C)
		2: partner(C)
		3: town(C)

func card(p,r_,i,on=true,bare=false):
	var S=game.story
	var q=S.CARDS[i]
	# 둥근 딱지: 톱니 테두리
	var a=PackedVector2Array()
	var b=PackedVector2Array()
	for j in 40:
		var d=Vector2(cos(TAU*j/40.),sin(TAU*j/40.))
		a.append(p+d*r_*(1.10 if j%2 else 1.02))
		b.append(p+d*r_*(1.02 if j%2 else .95))
	draw_colored_polygon(a,H.INK)
	draw_colored_polygon(b,Color(q[2]) if on else Color("b8b0c4"))
	draw_circle(p,r_*.76,Color("fffaf0") if on else Color("d0cad8"))
	if on: Art.icon(self,p,r_*.58,q[3],Color(q[2]).darkened(.22))
	else: say(p+Vector2(0,r_*.22),"?",r_*.8/u,Color("9a92a8"))
	if on and not bare:
		for j in S.cards.get(i,1): star(p+Vector2((j-(S.cards.get(i,1)-1)*.5)*r_*.42,r_*.92),r_*.25)

func star(p,r_):
	for e in [[1.35,H.INK],[1.,H.GOLD]]:
		var a=PackedVector2Array()
		for j in 10:
			var d=(-PI*.5+TAU*j/10.)
			a.append(p+Vector2(cos(d),sin(d))*r_*(e[0] if j%2==0 else e[0]*.5))
		draw_colored_polygon(a,e[1])

var pick=0
func cards(C):
	var S=game.story
	# 끼운 세 장
	var r_=minf(27*u,C.size.y*.075)
	for j in 3:
		var p=C.position+Vector2(r_*1.3+j*r_*2.7,r_*1.25)
		if j<S.worn.size():
			card(p,r_,S.worn[j])
			hits.append([Rect2(p-Vector2.ONE*r_,Vector2.ONE*r_*2.),func(): pick=S.worn[j] if j<S.worn.size() else pick])
		else: draw_arc(p,r_,0,TAU,30,Color("c8bca8"),3*u)
	var bw=C.size.x-r_*8.6
	button(Rect2(C.end.x-bw,C.position.y+2*u,bw,r_*2.1),"뽑기  동전 %d/10"%S.coins,H.RED if S.coins>=10 else Color("a89cb0"),func():
		if S.coins>=10: S.draw_card()
		else: game.audio.hit("no",-10.))
	var y=C.position.y+r_*2.75
	var pair=""
	for q in S.PAIRS: if q[0] in S.worn and q[1] in S.worn: pair=q[2]
	if pair!="": fit(Vector2(C.position.x+4*u,y+8*u),"짝이 맞았다! %s: 둘 다 1.5배"%pair,14,C.size.x-8*u,H.RED,false)
	else: fit(Vector2(C.position.x+4*u,y+8*u),"딱지는 세 장까지. 어울리는 두 장을 끼우면 더 세진다",13,C.size.x-8*u,Color("6a5a7a"),false)
	y+=18*u
	var foot=66*u
	var cols=4 if C.size.x<C.size.y*1.25 else 6
	var rows=12/cols
	var cw=C.size.x/cols
	var ch=(C.end.y-foot-y)/rows
	var rr=minf(cw,ch*.98)*.36
	for i in 12:
		var p=Vector2(C.position.x+cw*(i%cols+.5),y+ch*(i/cols+.46))
		if i==pick: draw_circle(p,rr*1.22,Color("ffd8a0"))
		card(p,rr,i,S.cards.has(i))
		if i in S.worn:
			put(Rect2(p+Vector2(rr*.35,-rr*1.12),Vector2(30,17)*u),6*u,H.RED,H.INK,1.5)
			say(p+Vector2(rr*.35+15*u,-rr*1.12+13*u),"끼움",10,H.PAPER)
		hits.append([Rect2(p-Vector2(cw,ch)*.48,Vector2(cw,ch)*.96),func(): pick=i])
	var F=Rect2(C.position.x,C.end.y-foot+4*u,C.size.x,foot-4*u)
	put(F,12*u,Color("fffaf0"),Color("d8c8a8"),2.)
	var q=S.CARDS[pick]
	var got=S.cards.has(pick)
	fit(F.position+Vector2(12,25)*u,q[0] if got else "아직 못 얻은 딱지",18,F.size.x*.6,H.INK,false)
	fit(F.position+Vector2(12,48)*u,q[1] if got else "뽑기나 의뢰로 얻을 수 있다",14,F.size.x-124*u,Color("6a5a7a"),false)
	if got: button(Rect2(F.end.x-100*u,F.position.y+10*u,90*u,42*u),"빼기" if pick in S.worn else "끼우기",Color("8a7fa8") if pick in S.worn else Color("2f8fe8"),func(): S.wear(pick))

func boards(C):
	var S=game.story
	var h=C.size.y/4.
	for i in 4:
		var b=S.BOARDS[i]
		var on=i in S.owned
		var r_=Rect2(C.position+Vector2(0,h*i),Vector2(C.size.x,h-8*u))
		put(r_,12*u,Color("ffe9b8") if S.board==i else Color("fffaf0"),H.INK if S.board==i else Color("d8c8a8"),2.)
		var o=r_.position+Vector2(52*u,r_.size.y*.5)
		# 보드 그림
		for e in [[3.,H.INK],[0.,Color(b.col[0]) if on else Color("b8b0c4")]]: H.paint.call(self,Rect2(o-Vector2(36,11)*u-Vector2.ONE*e[0]*u,Vector2(72,22)*u+Vector2.ONE*e[0]*2.*u),12*u,e[1])
		if on:
			draw_line(o+Vector2(-22,0)*u,o+Vector2(22,0)*u,Color(b.col[1]),5*u)
			for s in [-1,1]: draw_circle(o+Vector2(s*24,0)*u,3.5*u,Color(b.col[2]))
		var x=r_.position.x+104*u
		var wide=r_.size.x-104*u-98*u
		fit(Vector2(x,r_.position.y+r_.size.y*.5-6*u),b.name if on else "???",18,wide,H.INK,false)
		var where=["","별별시장","고가 밑","윗마을"][i]
		fit(Vector2(x,r_.position.y+r_.size.y*.5+16*u),b.say if on else where+"을 되찾으면 얻는다",13,wide,Color("6a5a7a"),false)
		if on: button(Rect2(r_.end.x-92*u,r_.get_center().y-20*u,82*u,40*u),"타는 중" if S.board==i else "타기",Color("8a7fa8") if S.board==i else Color("2f8fe8"),func(): S.ride(i))

func bar(r_,k,col):
	put(r_,r_.size.y*.5,H.INK,H.INK,1.)
	if k>.02: H.paint.call(self,Rect2(r_.position+Vector2(2,2)*u,Vector2(maxf(r_.size.y,(r_.size.x-4*u)*clampf(k,0.,1.)),r_.size.y-4*u)),r_.size.y*.5,col)

func partner(C):
	var S=game.story
	var y=C.position.y+26*u
	say(Vector2(C.position.x+4*u,y),"파트너 레벨 %d"%S.lv,24,H.INK,0.,false)
	y+=12*u
	bar(Rect2(C.position.x+4*u,y,C.size.x-8*u,18*u),S.xp/S.need(),H.GOLD)
	y+=42*u
	fit(Vector2(C.position.x+4*u,y),"공격력 +%d%%   진화 시간 +%d%%"%[(S.lv-1)*6,(S.lv-1)*3],15,C.size.x-8*u,Color("6a5a7a"),false)
	y+=22*u
	fit(Vector2(C.position.x+4*u,y),"찌릿과는 %s. 멈춰 서서 쓰다듬고 간식을 주면 더 친해진다"%S.BOND[S.close()],14,C.size.x-8*u,H.RED,false)
	y+=32*u
	say(Vector2(C.position.x+4*u,y),"진화는 타는 방식에 따라 갈린다",17,H.INK,0.,false)
	y+=14*u
	var t=S.tricks/2.2
	var k=(t+.5)/(t+S.fights+1.)
	var fast=S.tricks>S.fights*2.2
	bar(Rect2(C.position.x+4*u,y,C.size.x-8*u,20*u),1.,Color("ff7a4a"))
	H.paint.call(self,Rect2(C.position.x+6*u,y+2*u,(C.size.x-12*u)*clampf(k,.05,.95),16*u),8*u,Color("4ac8f0"))
	y+=36*u
	var half=(C.size.x-10*u)*.5
	for i in 2:
		var r_=Rect2(C.position.x+i*(half+10*u),y,half,minf(150*u,C.end.y-y))
		var on=(i==0)==fast
		put(r_,12*u,Color("d8f4ff") if i==0 else Color("ffe0cc"),H.INK if on else Color("d8c8a8"),3. if on else 1.5)
		fit(r_.position+Vector2(half*.5,28*u),["묘기 많이","많이 싸우기"][i],14,half-12*u,Color("6a5a7a"))
		fit(r_.position+Vector2(half*.5,56*u),["날쌘 진화","힘센 진화"][i],21,half-12*u,H.INK)
		fit(r_.position+Vector2(half*.5,82*u),["번개가 쉴 새 없이","한 방에 땅이 흔들"][i],14,half-12*u,Color("6a5a7a"))
		if on: fit(r_.position+Vector2(half*.5,110*u),"지금은 이쪽!",15,half-12*u,H.RED)

func town(C):
	var S=game.story
	var y=C.position.y
	var h=minf(74*u,(C.size.y-150*u)/3.)
	for i in 3:
		var z=S.zones[i]
		var r_=Rect2(C.position.x,y,C.size.x,h-8*u)
		put(r_,12*u,Color("e4f8d8") if z.free else Color("e0d4f4"),Color("d8c8a8"),2.)
		fit(r_.position+Vector2(12*u,r_.size.y*.5-4*u),S.ZONES[i].name,18,C.size.x*.5,H.INK,false)
		fit(r_.position+Vector2(12*u,r_.size.y*.5+18*u),"되찾았다!" if z.free else ("대장이 기다린다" if z.left<=0 else "남은 몬스터 %d"%z.left),14,C.size.x*.6,Color("6a5a7a"),false)
		if z.free: star(Vector2(r_.end.x-34*u,r_.get_center().y),15*u)
		y+=h
	fit(Vector2(C.position.x+4*u,y+16*u),"세 곳을 되찾으면 먹통대왕이 나온다.  지금 %d번째 도전"%S.round_,14,C.size.x-8*u,H.INK,false)
	fit(Vector2(C.position.x+4*u,y+38*u),"들어준 부탁 %d개   친구가 된 이웃 %d명"%[S.done,game.crowd.friends.size()],14,C.size.x-8*u,Color("6a5a7a"),false)
	var w=(C.size.x-10*u)*.5
	if game.timed: button(Rect2(C.position.x,C.end.y-50*u,w,44*u),"그만두기",Color("8a7fa8"),func():
		close()
		game.home())
	else: button(Rect2(C.position.x,C.end.y-50*u,w,44*u),"3분 한 판",H.RED,func():
		close()
		game.start_timed())
	button(Rect2(C.position.x+w+10*u,C.end.y-50*u,w,44*u),"처음 화면",Color("8a7fa8"),func():
		close()
		game.home())

func result():
	var G=game.ghost_run
	var w=minf(size.x-24*u,430*u)
	var h=minf(size.y-20*u,470*u)
	var B=Rect2(Vector2((size.x-w)*.5,(size.y-h)*.5),Vector2(w,h))
	put(B,20*u,Color("fdf3dc"),H.INK,5.)
	var c=B.position.x+w*.5
	var k=h/(470*u)
	say(Vector2(c,B.position.y+44*u*k),"3분 끝!",28,H.INK)
	say(Vector2(c,B.position.y+96*u*k),"%d"%res.score,44,H.GOLD,10.)
	fit(Vector2(c,B.position.y+124*u*k),"내 최고 기록!" if res.best else "내 최고 %d"%game.story.record.score,16,w-30*u,H.RED if res.best else Color("6a5a7a"))
	if G.rival!=null:
		var name_=("지난번의 나" if G.rival.me else game.story.NAMES[G.rival.who])
		fit(Vector2(c,B.position.y+148*u*k),"%s와의 대결: %s"%[name_,"이겼다!" if res.score>G.rival.score else "아깝다, 한 판 더!"],16,w-30*u,H.INK)
	var list=G.board()
	for i in mini(5,list.size()):
		var y=B.position.y+(180+i*32)*u*k
		if list[i][2]: H.paint.call(self,Rect2(B.position.x+16*u,y-20*u*k,w-32*u,28*u*k),8*u,Color("ffe0a0"))
		say(Vector2(B.position.x+34*u,y),"%d"%(i+1),17,H.RED)
		say(Vector2(B.position.x+58*u,y),game.story.NAMES[list[i][0]]+(" (나)" if list[i][2] else ""),16,H.INK,0.,false)
		var s="%d"%list[i][1]
		say(Vector2(B.end.x-28*u-H.BIG.get_string_size(s,0,-1,int(16*u)).x,y),s,16,H.INK,0.,false)
	if G.state=="fail": fit(Vector2(c,B.position.y+346*u*k),"기록 보관함에 닿지 않아 이 기기 기록만 보여요",12,w-30*u,Color("8a7a8a"))
	button(Rect2(B.position.x+18*u,B.end.y-(108)*u*k,w-36*u,44*u*k),"한 판 더",H.RED,func():
		close()
		game.start_timed())
	button(Rect2(B.position.x+18*u,B.end.y-54*u*k,w-36*u,40*u*k),"처음 화면",Color("8a7fa8"),func():
		close()
		game.home())
