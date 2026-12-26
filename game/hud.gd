extends Control
const Art=preload("res://art.gd")
# 화면 위 글자와 단추. 먹선 두른 만화 느낌으로 그린다.
const BIG=preload("res://fonts/BlackHanSans.ttf")
const BRUSH=preload("res://fonts/EastSeaDokdo.ttf")
const INK=Color("1d1222")
const PAPER=Color("fff3d6")
const RED=Color("ff4a7a")
const OATH=preload("res://art/oath.png")
const CUT=preload("res://art/cut.png")
const CYAN=Color("7ff4ff")
const GOLD=Color("ffe14a")
var game
var u=1.
var joy=-1
var from=Vector2.ZERO
var look=-1
var look_at_=Vector2.ZERO
var hold={}      # 손가락 -> 단추
var seen_touch=false
var touched_at=-10.

func _ready():
	var f_=BIG
	var spare_: Array[Font]=[BRUSH]
	f_.fallbacks=spare_   # 없는 글자는 붓글씨에서 빌려 네모가 나오지 않게 한다
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	seen_touch=DisplayServer.is_touchscreen_available()

func txt(f,p,s,size_,col,edge=0.,mid=true,ink_=INK):
	var n=maxi(8,int(size_*u))
	var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	var q=Vector2(p.x-(w*.5 if mid else 0.),p.y)
	if edge>0.: draw_string_outline(f,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,int(edge*u),ink_)
	draw_string(f,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,col)
	return w

func spots():
	# 단추 자리: 뛰기, 묘기
	var m=minf(size.x,size.y)
	var r=clampf(m*.095,34.*u,64.*u)
	return {"jump":[Vector2(size.x-r*1.6,size.y-r*1.7),r*1.12],"trick":[Vector2(size.x-r*3.8,size.y-r*1.35),r*.88],"pal":[Vector2(size.x-r*1.45,size.y-r*4.05),r*.92],"sound":[Vector2(size.x-30*u,34*u),22*u],"home":[Vector2(size.x-82*u,34*u),22*u],"bag":[Vector2(size.x-34*u,88*u),27*u]}

func doors():
	# 첫 화면의 단추: 이야기, 한 판, 이름
	var wide=size.x>size.y
	var x=size.x*(.3 if wide else .5)
	var y=size.y*(.59 if wide else .76)
	return {"story":Rect2(x-125*u,y-26*u,250*u,50*u),"race":Rect2(x-125*u,y+34*u,250*u,46*u),"name":Rect2(x-125*u,y+90*u,158*u,34*u),"open":Rect2(x+41*u,y+90*u,84*u,34*u)}

static func paint(ci,r_,round_,col):
	var b=StyleBoxFlat.new()
	b.bg_color=col
	b.set_corner_radius_all(int(round_))
	ci.draw_style_box(b,r_)

func brush_bar(a,b,h,col):
	# 붓으로 그은 띠
	var p=PackedVector2Array()
	for i in 9: p.append(a.lerp(b,i/8.)+Vector2(0,-h*(.5+.09*sin(i*2.7))))
	p.append(b+Vector2(h*.35,-h*.1))
	p.append(b+Vector2(h*.12,h*.12))
	for i in 9: p.append(b.lerp(a,i/8.)+Vector2(0,h*(.5+.09*sin(i*1.9+1.))))
	p.append(a+Vector2(-h*.3,h*.1))
	draw_colored_polygon(p,col)

func _draw():
	set_deferred("size",get_viewport_rect().size)
	u=clampf(minf(size.x/760.,size.y/620.) if size.x>size.y else size.x/430.,.75,2.4)
	if game.cinema.on: film_()
	elif game.mode=="title": title()
	else: play()

func title():
	var wide=size.x>size.y
	var c=Vector2(size.x*(.3 if wide else .5),size.y*(.36 if wide else .19))
	brush_bar(c+Vector2(-150*u,14*u),c+Vector2(150*u,4*u),96*u,Color(INK,.92))
	brush_bar(c+Vector2(-120*u,58*u),c+Vector2(135*u,54*u),12*u,RED)
	txt(BIG,c+Vector2(4*u,34*u),"기와보드",84,RED)
	txt(BIG,c+Vector2(0,30*u),"기와보드",84,PAPER,10)
	txt(BRUSH,c+Vector2(0,-52*u),"번개동을 가르는 두 바퀴",34,PAPER,9)
	var D=doors()
	var k=1.+sin(game.t*3.5)*.02
	for q in [["story","이야기 달리기",RED,25],["race","3분 한 판",Color("2f8fe8"),22]]:
		var R=D[q[0]]
		var o=R.get_center()
		brush_bar(o-Vector2(R.size.x*.46*k,0),o+Vector2(R.size.x*.46*k,0),R.size.y,q[2])
		txt(BIG,o+Vector2(0,8*u),q[1],q[3],PAPER,6)
	var N=D["name"]
	plate(N,17*u,Color(INK,.85))
	txt(BIG,N.get_center()+Vector2(0,6*u),"이름: %s (바꾸기)"%game.story.NAMES[game.story.who],13,PAPER)
	plate(D["open"],17*u,Color(INK,.85))
	txt(BIG,D["open"].get_center()+Vector2(0,6*u),"오프닝",13,GOLD)
	var top=game.ghost_run.board()
	if top.size(): txt(BIG,Vector2(c.x,N.end.y+20*u),"한 판 1등  %s  %d점"%[game.story.NAMES[top[0][0]],top[0][1]],13,GOLD,6)
	if wide and not seen_touch and N.end.y+72*u<size.y:
		var y=N.end.y+44*u
		txt(BIG,Vector2(c.x,y),"방향키 달리기,  스페이스 뛰기,  Shift 묘기와 질주,  K 파트너",13,PAPER,6)
		txt(BIG,Vector2(c.x,y+20*u),"부딪히기 직전, 내리기 직전에 Shift를 누르면 딱!",13,PAPER,6)
	txt(BIG,Vector2(size.x-34*u,size.y-14*u),game.VERSION,13,PAPER,5)

func play():
	var r=game.rider
	var sp=r.v.length()
	# 집중선
	var f=maxf(clampf((sp-13.)/14.,0.,1.),clampf((game.fight.fin)*2.,0.,1.))
	pops()
	var fx=game.fight
	if fx.ink_hit>0. and not game.cam.is_position_behind(fx.ink_at):
		var impact=game.cam.unproject_position(fx.ink_at)
		var pct=clampf(1.-fx.ink_hit/.175,0.,1.)
		for i in 13:
			var angle=i*TAU/13.+.31
			var ray=Vector2.from_angle(angle)
			var edge=ray.orthogonal()*u*(1.-pct)*8.
			var p=impact+ray*(14.+51.*pct)*u
			var q=p+ray*u*(34.+float((i*31)%59))*(1.-pct*.65)
			draw_colored_polygon(PackedVector2Array([p-edge,p+edge,q]),Color(GOLD if i%2 else PAPER,1.-pct))
	if f>.02:
		var c=size*.5
		var seed_=int(game.t*18.)
		for i in 40:
			var a=TAU*(i+fposmod(sin(i*91.7+seed_*13.1)*437.5,1.))/40.
			var d=Vector2(cos(a),sin(a))
			var far_=size.length()*.56
			var near=lerpf(far_*.98,far_*(.62+.16*fposmod(sin(i*17.3+seed_)*91.3,1.)),f)
			var side=d.orthogonal()*far_*.011
			draw_colored_polygon(PackedVector2Array([c+d*near,c+d*far_+side,c+d*far_-side]),Color(1,1,1,.6*f))
	cutin()
	device()
	if game.timed: clock()
	elif game.score>0: txt(BIG,Vector2(size.x*.5,115*u if size.y>size.x else 40*u),"%d"%game.score,22 if size.y>size.x else 30,PAPER,8)
	if game.fight.fin<=0.: guide()
	partner()
	# 이어지는 묘기
	if game.fight.fin>0.: pass
	elif game.combo.size()+game.base>0:
		var y=size.y*(.8 if size.x>size.y else .66)
		var s=" + ".join(game.combo.slice(-3))
		txt(BIG,Vector2(size.x*.5,y),s,20,PAPER,8)
		txt(BIG,Vector2(size.x*.5,y+30*u),"%d × %d"%[game.base,game.many()],26,GOLD,9)
	elif game.last[2]<1.6 and game.last[0]>0:
		txt(BIG,Vector2(size.x*.5,size.y*(.8 if size.x>size.y else .66)-game.last[2]*24*u),"+%d"%game.last[0],36,Color(1.,.88,.3,clampf(1.6-game.last[2],0,1)),9)
	# 만화 의성어
	for i in game.words.size():
		var w=game.words[i]
		var k=w[1]
		var big=(1.+.7*exp(-k*16.))*w[3]*minf(1.,(.85-k)*7.)
		draw_set_transform(Vector2(size.x*(.5+(.17 if i%2 else -.17)),size.y*(.38-i*.03)),w[4]-.08,Vector2.ONE*big)
		txt(BRUSH,Vector2(4*u,5*u),w[0],72,INK,16)
		txt(BRUSH,Vector2.ZERO,w[0],72,Color(w[2]),12)
	draw_set_transform(Vector2.ZERO)
	card_pop()
	if game.note_t>0.:
		var a=clampf(game.note_t*3.,0.,1.)
		var ny=size.y*.275 if size.y>size.x else (size.y*.2+44*u if game.fight.boss!=null or game.fight.chief!=null else 122*u)
		if game.fight.fin<=0.: sms(ny if game.fight.boss!=null or game.fight.chief!=null else (size.y*.188 if size.y>size.x else (83. if game.timed else 65.)*u),a)
	buttons(r)

func plate(r_,round_,col):
	var b=StyleBoxFlat.new()
	b.bg_color=col
	b.set_corner_radius_all(int(round_))
	draw_style_box(b,r_)

func sms(ny,a):
	# 알림은 그 시절 접는 전화에 온 문자처럼
	var w=maxf(150*u,BIG.get_string_size(game.note,0,-1,int(17*u)).x)
	var drop=(1.-minf(1.,(2.6-game.note_t)*7.))*-26*u+sin(game.t*60.)*2.5*u*float(game.note_t>2.25)
	var o=Vector2(size.x*.5-w*.5-16*u,ny-32*u+drop)
	plate(Rect2(o-Vector2(4,4)*u,Vector2(w+40*u,66*u)),14*u,Color(INK,a))
	plate(Rect2(o,Vector2(w+32*u,58*u)),11*u,Color(Color("e8e6f0"),a))
	plate(Rect2(o+Vector2(6,6)*u,Vector2(w+20*u,46*u)),4*u,Color(Color("b9dc9a"),a))
	var ink=Color(Color("24402c"),a)
	# 안테나, 편지, 건전지
	for i in 4: draw_rect(Rect2(o+Vector2(12+i*4,18-i*2.5)*u,Vector2(2.6,2.+i*2.5)*u),ink)
	draw_rect(Rect2(o+Vector2(33,11)*u,Vector2(13,9)*u),ink,false,1.4*u)
	draw_polyline(PackedVector2Array([o+Vector2(33,11)*u,o+Vector2(39.5,16)*u,o+Vector2(46,11)*u]),ink,1.4*u)
	txt(BIG,o+Vector2(52,20)*u,("새 문자: "+game.from_) if game.from_!="" else "새 문자 1통",10,ink,0,false)
	draw_rect(Rect2(o+Vector2(w/u+4,11)*u,Vector2(15,8)*u),ink,false,1.4*u)
	for i in 3: draw_rect(Rect2(o+Vector2(w/u+6+i*4.2,13)*u,Vector2(3,4)*u),ink)
	txt(BIG,Vector2(size.x*.5,o.y+43*u),game.note,17,ink)

func clock():
	# 남은 시간과 상대와의 차이
	var l=maxf(0.,game.left)
	var hot=l<10.
	var cx=size.x*(.5 if size.x>size.y else .575)
	txt(BIG,Vector2(cx,42*u),"%d:%02d"%[int(l)/60,int(ceil(l))%60 if ceil(l)<60*(int(l)/60+1) else 59],(34 if not hot else 40),PAPER if not hot or fmod(l,1.)>.5 else RED,10)
	txt(BIG,Vector2(cx,66*u),"%d점"%game.ghost_run.now_score(),17,GOLD,7)
	var G=game.ghost_run
	if G.rival!=null:
		var name_="지난번의 나" if G.rival.me else game.story.NAMES[G.rival.who]
		txt(BIG,Vector2(size.x*.5,86*u if size.x>size.y else size.y*.2),"%s보다 %d점 %s"%[name_,absi(G.ahead_by),"앞섬" if G.ahead_by>=0 else "뒤짐"],13,CYAN if G.ahead_by>=0 else Color("ff9ab0"),6)
		if G.body.visible and not game.cam.is_position_behind(G.body.position):
			txt(BIG,game.cam.unproject_position(G.body.position+Vector3(0,2.1,0)),name_,13,CYAN,6)

func guide():
	# 지금 할 일과 갈 곳
	var S=game.story
	var y=64*u
	var h=S.headline()
	if h!="" and game.note_t<=0.:
		var n=15
		var w=BIG.get_string_size(h,0,-1,int(n*u)).x
		var yy=y if size.x>size.y else size.y*.195
		plate(Rect2(size.x*.5-w*.5-12*u,yy-17*u,w+24*u,25*u),12*u,Color(INK,.78))
		txt(BIG,Vector2(size.x*.5,yy+1*u),h,n,GOLD if S.call!=null else PAPER)
	for g in S.goals().slice(0,3):
		var at=g[0]+Vector3(0,3.4,0)
		var d=at.distance_to(game.rider.pos)
		var behind=game.cam.is_position_behind(at)
		var p=game.cam.unproject_position(at)
		if behind: p=size-p
		var box=Rect2(Vector2(46,size.y/u*.27)*u,size-Vector2(92*u,size.y*.27+190*u)).abs()
		var c=Color(g[1])
		if behind or not box.has_point(p):
			var mid=box.get_center()
			var v=p-mid
			if behind and v.y<0.: v.y=-v.y
			if v.length()<1.: v=Vector2(0,1)
			var k=minf(box.size.x*.5/maxf(1.,absf(v.x)),box.size.y*.5/maxf(1.,absf(v.y)))
			p=mid+v*k
			v=v.normalized()
			var s_=v.orthogonal()
			for e in [[19.,INK],[14.,c]]: draw_colored_polygon(PackedVector2Array([p+v*e[0]*u,p-v*e[0]*.7*u+s_*e[0]*.8*u,p-v*e[0]*.7*u-s_*e[0]*.8*u]),e[1])
			txt(BIG,p+Vector2(0,30*u if v.y<.7 else -20*u),"%s %dm"%[g[2],int(d)],12,PAPER,6)
		else: txt(BIG,p,"%s %dm"%[g[2],int(d)],14,c,7)

func card_pop():
	# 새로 얻은 딱지가 크게 뒤집히며 나온다.
	var q=game.story.show_card
	if q==null: return
	var t=2.6-q[1]
	var k=minf(1.,t*5.)*minf(1.,q[1]*5.)
	var p=Vector2(size.x*.5,size.y*.47)
	var C=game.story.CARDS[q[0]]
	draw_set_transform(p,(1.-minf(1.,t*3.))*1.2,Vector2(k*absf(cos(maxf(0.,.5-t)*TAU*2.))+.02,k+.02))
	for i in 12:
		var a=TAU*i/12.+t*.8
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(cos(a-.09),sin(a-.09))*104*u,Vector2(cos(a+.09),sin(a+.09))*104*u]),Color(1.,.92,.5,.55))
	card_draw(Vector2.ZERO,54*u,q[0])
	draw_set_transform(Vector2.ZERO)
	if t>.2 and q[1]>.2:
		txt(BIG,p+Vector2(0,92*u),("새 딱지! " if q[2] else "별 하나 더! ")+C[0],22,Color(C[2]),9)
		txt(BIG,p+Vector2(0,114*u),C[1],14,PAPER,7)

func card_draw(p,r_,i):
	# 가방과 같은 그림을 쓴다.
	var a=PackedVector2Array()
	for j in 40: a.append(p+Vector2(cos(TAU*j/40.),sin(TAU*j/40.))*r_*(1.08 if j%2 else 1.))
	draw_colored_polygon(a,INK)
	draw_circle(p,r_*.92,Color(game.story.CARDS[i][2]))
	draw_circle(p,r_*.74,Color("fffaf0"))
	Art.icon(self,p,r_*.56,game.story.CARDS[i][3],Color(game.story.CARDS[i][2]).darkened(.22))

# Keep the eyes together on narrow phones by cropping vertically.
func oath_frame(area,k):
	var source=OATH.get_size()
	var zoom=1.+.094*k
	var visible_=source/zoom
	if visible_.aspect()>area.size.aspect(): visible_.x=visible_.y*area.size.aspect()
	else: visible_.y=visible_.x/area.size.aspect()
	var offset=(source-visible_)*Vector2(.5,.46+.14*k)
	draw_texture_rect_region(OATH,area,Rect2(offset,visible_))
	for i in 2:
		var y=area.position.y if i==0 else area.end.y
		draw_line(Vector2(0,y),Vector2(size.x,y),GOLD,3.*u)

func film_():
	# 연출 화면: 위아래 띠, 자막, 이름판
	var C=game.cinema
	var tall=size.y>size.x
	if C.no<C.list.size() and C.list[C.no][1]=="oath":
		draw_rect(Rect2(Vector2.ZERO,size),INK)
		var q=clampf(C.at/C.list[C.no][0],0.,1.)
		var height=minf(size.y*.8,size.x*.69)
		oath_frame(Rect2(0,(size.y-height)*.5,size.x,height),q)
		if C.white>0.: draw_rect(Rect2(Vector2.ZERO,size),Color(1,1,1,C.white))
		return
	var h=size.y*(.10 if not tall else .13)
	if C.no<C.list.size() and C.list[C.no][1]=="e_eyes":
		var burst=smoothstep(.30,.48,C.at)*(1.-smoothstep(.58,.69,C.at))
		if burst>0.:
			var tall_=minf(size.y*.47,size.x*.82)*burst
			portrait(Rect2(0,(size.y-tall_)*.5,size.x,tall_),C.stage_n,1.1+.14*burst)
	draw_rect(Rect2(0,0,size.x,h),INK)
	draw_rect(Rect2(0,size.y-h,size.x,h+1),INK)
	if C.line!=null:
		var a=clampf(C.line_t*5.,0.,1.)
		var y=size.y-h-26*u
		var who=C.line[0]
		var partner_id=game.fight.NAMES.find(who)
		if partner_id>0:
			var d=66*u
			portrait(Rect2(16*u,y-d-43*u,d,d),partner_id,1.05+absf(sin(C.line_t*8.))*.056)
		var n=23
		while n>11 and BIG.get_string_size(C.line[1],0,-1,int(n*u)).x>size.x-30*u: n-=1
		if who!="":
			txt(BIG,Vector2(size.x*.5,y-n*u-8*u),who,14,Color({"솔이":"c8a8ff","찌릿":"7ff4e0","번개깨비":"7ff4ff","천둥깨비":"9ac0ff"}.get(who,"ffe9a0"),a),7)
			txt(BIG,Vector2(size.x*.5,y),C.line[1],n,Color(PAPER,a),8)
		else: txt(BIG,Vector2(size.x*.5,y),C.line[1],n+1,Color(1,1,1,a),8)
	if C.card.size():
		var k=1.-pow(1.-minf(1.,C.card[2]*3.),3.)
		var o=Vector2(size.x*(.5 if tall else .30),size.y*.70)
		brush_bar(o+Vector2(-190*u*k,0),o+Vector2(190*u*k,-8*u),74*u,Color(INK,.92))
		if k>.4:
			txt(BIG,o+Vector2(0,-14*u),C.card[0],15,RED)
			txt(BIG,o+Vector2((1.-k)*60*u,20*u),C.card[1],34,PAPER,6)
	if C.slam.size():
		var t=C.slam[1]
		var z=1.+.9*exp(-t*11.)
		var n=52
		while n>20 and BIG.get_string_size(C.slam[0],0,-1,int(n*u)).x>size.x-40*u: n-=2
		draw_set_transform(Vector2(size.x*.5,size.y*(.80 if tall else .82)),-.05,Vector2.ONE*z)
		txt(BIG,Vector2(4*u,5*u),C.slam[0],n,RED,16)
		txt(BIG,Vector2.ZERO,C.slam[0],n,Color.WHITE,11)
		draw_set_transform(Vector2.ZERO)
	if C.logo>0.:
		var z=1.+1.6*exp(-C.logo*10.)
		draw_set_transform(Vector2(size.x*.5,size.y*.30),-.03,Vector2.ONE*z)
		brush_bar(Vector2(-170*u,0),Vector2(170*u,-8*u),108*u,INK)
		txt(BIG,Vector2(5*u,32*u),"기와보드",92,RED)
		txt(BIG,Vector2(0,27*u),"기와보드",92,PAPER,10)
		draw_set_transform(Vector2.ZERO)
	if C.white>0.: draw_rect(Rect2(Vector2.ZERO,size),Color(1,1,1,minf(1.,C.white)))
	if C.black>0.: draw_rect(Rect2(Vector2.ZERO,size),Color(INK,minf(1.,C.black)))
	if C.T>1.5: txt(BIG,Vector2(size.x-62*u,26*u),"눌러서 넘기기",12,Color(1,1,1,.55))

const PORTRAITS=preload("res://art/roster.png")
func portrait(rect,id,zoom=1.):
	var cell=PORTRAITS.get_size()*.5
	var tile=Vector2((id-1)%2,floori((id-1)/2.))
	var v=cell/zoom
	var start=tile*cell+(cell-v)*.5
	var cut=v
	if rect.size.aspect()>1.: cut.y=v.x/rect.size.aspect()
	else: cut.x=v.y*rect.size.aspect()
	var at=start+(v-cut)*.5
	# 납작하게 자를 때는 눈이 가운데 오게 한다.
	if rect.size.aspect()>1.4: at.y=tile.y*cell.y+clampf(cell.y*[.43,.44,.27,.31][id-1]-cut.y*.5,0.,cell.y-cut.y)
	draw_texture_rect_region(PORTRAITS,rect,Rect2(at,cut))

func meter(x,y,w,h,pct,tone):
	var v=Vector2(x,y)*u
	draw_rect(Rect2(v,Vector2(w,h)*u),Color("11132c"))
	if pct>.001:
		draw_rect(Rect2(v,Vector2(w*clampf(pct,0.,1.),h)*u),tone)
		draw_rect(Rect2(v,Vector2(w*clampf(pct,0.,1.),1.5)*u),Color(1,1,1,.55))

func device():
	var f=game.fight
	var low=game.rider.spirit<24.
	var ready=f.gauge>=100.
	if f.stage==1 and not low and not ready and f.danger<.05 and f.ult<100.:
		var chip=Rect2(14*u,14*u,142*u,54*u)
		plate(Rect2(chip.position+Vector2(0,2*u),chip.size),23*u,Color(INK,.28))
		plate(chip,23*u,Color(Color("fff5da"),.94))
		portrait(Rect2(18*u,18*u,46*u,46*u),1,1.02+.05*float(f.glad>0.))
		txt(BIG,Vector2(68,35)*u,f.title(),15,INK,0,false)
		txt(BIG,Vector2(105,35)*u,"Lv.%d"%game.story.lv,12,Color("835335"),0,false)
		meter(68,41,76,5,game.rider.spirit/100.,Color("52b9bf"))
		meter(68,49,76,4,f.gauge/100.,Color("ffa63d"))
		if f.ult>0.: meter(68,56,76,3,f.ult/100.,RED)
		if game.got.size()>0:
			flame(Vector2(30,83)*u,7*u)
			txt(BIG,Vector2(42,88)*u,str(game.got.size()),14,PAPER,4,false)
		return
	var pale=Color("ffe398") if ready else Color("9bdfed")
	var panel=Rect2(12*u,13*u,168*u,90*u)
	plate(Rect2(panel.position+Vector2(0,3*u),panel.size),13*u,Color("0e1025"))
	plate(panel,13*u,Color("f46448") if low else Color("ffc14d"))
	plate(panel.grow(-3*u),10*u,Color("222543"))
	var beat=sin(game.t*4.)
	portrait(Rect2(21*u,22*u,53*u,53*u),f.stage,1.045+.028*beat+.13*f.swing)
	draw_rect(Rect2(21*u,22*u,53*u,53*u),pale,false,1.35*u)
	if low: draw_rect(Rect2(21*u,22*u,53*u,53*u),Color(1,.1,.15,.22+.12*beat))
	txt(BIG,Vector2(82,38)*u,f.title(),12 if f.title().length()>5 else 16,PAPER,0,false)
	var tip="Lv.%d"%game.story.lv if f.stage==1 else "%d초"%ceili(f.power)
	txt(BIG,Vector2(82,55)*u,tip,12,pale,0,false)
	flame(Vector2(126,50)*u,6*u)
	txt(BIG,Vector2(136,55)*u,"%d"%game.got.size(),13,GOLD,0,false)
	meter(82,60,86,6,game.rider.spirit/100.,RED if low else CYAN)
	meter(82,70,86,6,f.gauge/100.,Color.WHITE if ready and beat>.1 else GOLD)
	for i in 5: meter(22+i*30,85,26,7,f.ult/20.-i,Color("ff5572"))
	if f.stage==3:
		for i in f.HINT: draw_circle(Vector2(85+10*i,73)*u,3*u,GOLD if i<f.ding else INK)

func partner():
	# 파트너 이름과 진화 게이지, 대왕 체력
	var F=game.fight
	var hot=F.ult>=100.
	var full=F.gauge>=100. and F.stage<3
	var todo=F.duty()
	if not seen_touch: txt(BIG,Vector2(19*u,126*u),"K  "+todo,15,GOLD if todo in ["필살!","진화!"] else PAPER,6,false)
	elif hot or full: txt(BIG,Vector2(20*u,123*u),"필살기 준비!" if hot else "진화 가능!",14,GOLD,6,false)
	if F.hits>1: txt(BIG,Vector2(size.x-70*u,size.y*.34),"%d연타!"%F.hits,24+minf(F.hits,12),GOLD,9)
	# 지금 누르면 딱!
	if F.danger>.05:
		var o=game.cam.unproject_position(game.rider.pos+Vector3(0,1.,0))
		var rr=(62.+18.*sin(game.t*30.))*u
		draw_arc(o,rr,0,TAU,40,Color(INK,F.danger),9*u)
		draw_arc(o,rr,0,TAU,40,Color(CYAN,F.danger),5*u)
		if not game.hud.seen_touch: txt(BIG,o-Vector2(0,rr+8*u),"Shift!",18,CYAN,8)
	var B=F.boss if F.boss!=null else F.chief
	if B!=null and B.on:
		var w=minf(size.x*.62,420*u)
		var yy=(size.y*.235 if size.y>size.x else 106*u)
		var a=Vector2(size.x*.5-w*.5,yy)
		brush_bar(a,a+Vector2(w,0),22*u,INK)
		brush_bar(a+Vector2(3*u,0),a+Vector2(3*u+(w-6*u)*clampf(B.hp/B.max,0.,1.)+1.,0),13*u,RED)
		txt(BIG,a+Vector2(w*.5,-12*u),("먹통대왕" if B.k=="boss" else game.story.ZONES[maxi(0,game.story.chief_zone)].title)+("  지금이야!" if B.open>0. else ""),18,PAPER if B.open<=0. else GOLD,8)
	# 진화 장면
	if F.fin>0.:
		var k=clampf(minf(F.fin*4.,(F.FIN-F.fin)*6.),0.,1.)
		draw_rect(Rect2(0,0,size.x,size.y*.12*k),INK)
		draw_rect(Rect2(0,size.y*(1.-.12*k),size.x,size.y*.12*k+1),INK)
		var q=1.-F.fin/F.FIN
		if q>.68:
			draw_set_transform(Vector2(size.x*.5,size.y*.76),-.06,Vector2.ONE*(1.+maxf(0.,.78-q)*9.))
			var word=F.SAY_FIN[F.stage]
			var big_=minf(44.,size.x*.90/maxf(1.,BIG.get_string_size(word,0,-1,int(44*u)).x)*44.)
			txt(BIG,Vector2(3*u,4*u),word,big_,RED,14)
			txt(BIG,Vector2.ZERO,word,big_,Color.WHITE,10)
			draw_set_transform(Vector2.ZERO)

func cutin():
	var F=game.fight
	if F.cut<=0.: return
	var full=1.0 if F.cut_who==0 and F.fin>0. else .55
	var k=1.-F.cut/full
	var open_=smoothstep(0.,.14,k)*(1.-smoothstep(.84,1.,k))
	var small=F.cut_who>0
	var h=minf(size.x*.25,size.y*(.18 if small else .30))*open_
	if F.fin>0. and not small and open_>.01:
		var height=minf(size.x*.48,size.y*.52)*maxf(.02,open_)
		oath_frame(Rect2(0,size.y*.4-height*.5,size.x,height),k)
		return
	var y=size.y*(.22 if small else (.36 if size.y>size.x else .40))
	var sl=h*.22
	var slide=(1.-pow(minf(1.,k*4.),.5))*size.x*(.6 if F.cut_who==0 else -.6)-(k-.5)*30.*u
	var P=PackedVector2Array([Vector2(-9,y-h*.5+sl),Vector2(size.x+9,y-h*.5-sl),Vector2(size.x+9,y+h*.5-sl),Vector2(-9,y+h*.5+sl)])
	var B=PackedVector2Array()
	for q in 4: B.append(P[q]+Vector2(0,(-6. if q<2 else 6.)*u))
	draw_colored_polygon(B,Color.WHITE)
	# 그림이 옆으로 미끄러져 들어온다.
	var hw=maxf(size.x,h*4.)
	var th=h*1.9 if hw>h*4.2 else h
	var a=(size.x*.5-hw*.5-slide)
	var U=PackedVector2Array()
	for q in P: U.append(Vector2(clampf((q.x-a)/hw,0.,1.),(F.cut_who+(3 if F.cut_who>1 and game.story.kin==2 else 0)+clampf(.5+(q.y-y-(sl*(1.-2.*q.x/size.x)))/maxf(1.,maxf(th,hw*.25)),.01,.99))/8.))
	draw_colored_polygon(P,Color.WHITE,U,CUT)
	for i in 9:
		var yy=y-h*.5+h*fposmod(i*.618+k*2.,1.)
		var x0=fposmod(i*.37-k*5.,1.4)*size.x-size.x*.2
		draw_line(Vector2(x0,yy),Vector2(x0+size.x*.22,yy-sl*.44),Color(1,1,1,.55),2.*u)

func pops():
	# 맞은 숫자와 동네 사람 말풍선
	var cam=game.cam
	# 잘 듣는 공격을 머리 위에 알려 준다.
	var shown=0
	for f in game.fight.foes:
		if not f.on or f.dead>0. or f.t<.8 or shown>3: continue
		var o=game.fight.center(f)+Vector3(0,game.fight.wide(f)*1.1+.35,0)
		if o.distance_to(game.rider.pos)>15. or cam.is_position_behind(o): continue
		shown+=1
		var p=cam.unproject_position(o)
		if not heavy_(f):
			var w=game.fight.WEAK[f.k][3]
			txt(BIG,p,w,13,{"밟기":Color("9af07a"),"박치기":Color("ff9a7a"),"번개":CYAN,"벽으로":Color("ffd257")}[w],6)
			if f.hp<f.max:
				draw_rect(Rect2(p+Vector2(-20,5)*u,Vector2(40,5)*u),INK)
				draw_rect(Rect2(p+Vector2(-19,6)*u,Vector2(38*clampf(f.hp/f.max,0.,1.),3)*u),RED)
		elif f.open>0.: txt(BIG,p,"지금!",24+4*sin(game.t*18.),GOLD,9)
	for p in game.pops:
		var at=p[0].call() if p[0] is Callable else p[0]   # 말풍선은 말하는 이를 따라간다
		if cam.is_position_behind(at): continue
		var o=cam.unproject_position(at)*size/Vector2(get_viewport_rect().size)
		if p[5]:
			var n=int(16*u)
			var w=BIG.get_string_size(p[1],0,-1,n).x
			var k=minf(1.,p[2]*10.)*minf(1.,(p[6]-p[2])*8.)
			o.x=clampf(o.x,w*.5+16*u,size.x-w*.5-16*u)
			o.y=clampf(o.y,(size.y*.188+60*u if size.y>size.x else 147*u) if game.note_t>0. else 113*u,size.y-20*u)
			draw_set_transform(o,0.,Vector2.ONE*k)
			for e in [[3.*u,INK],[0.,Color(p[3])]]:
				var b=StyleBoxFlat.new()
				b.bg_color=e[1]
				b.set_corner_radius_all(int(13*u))
				draw_style_box(b,Rect2(-w*.5-11*u-e[0],-32*u-e[0],w+22*u+e[0]*2.,28*u+e[0]*2.))
				draw_colored_polygon(PackedVector2Array([Vector2(-7*u-e[0],-5*u),Vector2(7*u+e[0],-5*u),Vector2(0,6*u+e[0]*1.6)]),e[1])
			txt(BIG,Vector2(0,-12*u),p[1],16,INK)
		else:
			var k=(1.+.9*exp(-p[2]*18.))*minf(1.6,p[4])*minf(1.,(.7-p[2])*6.)
			draw_set_transform(o-Vector2(0,40*u*sqrt(p[2])),0.,Vector2.ONE*k)
			txt(BIG,Vector2.ZERO,p[1],24,Color(p[3]),9)
	draw_set_transform(Vector2.ZERO)

func heavy_(f): return game.fight.heavy(f)

func flame(p,r):
	var a=PackedVector2Array()
	for i in 20:
		var q=TAU*i/20.
		var up=maxf(0.,-sin(q))
		a.append(p+Vector2(cos(q)*r*(1.-.5*up*up),sin(q)*r*(1.+.8*up*up*up)))
	draw_colored_polygon(a,Color("7fe8ff"))
	draw_circle(p+Vector2(0,r*.2),r*.55,Color("eaffff"))

func buttons(r):
	var s=spots()
	# 가방: 동전과 딱지
	var bp=s.bag[0]
	draw_circle(bp,s.bag[1],INK)
	draw_circle(bp,s.bag[1]-3*u,Color("ffb02a"))
	plate(Rect2(bp+Vector2(-11,-7)*u,Vector2(22,18)*u),5*u,Color("8a4a2a"))
	draw_arc(bp+Vector2(0,-7)*u,6*u,PI,TAU,10,Color("8a4a2a"),3*u)
	draw_rect(Rect2(bp+Vector2(-11,0)*u,Vector2(22,2.5)*u),PAPER)
	draw_circle(bp+Vector2(-20,34)*u,6.5*u,INK)
	draw_circle(bp+Vector2(-20,34)*u,5*u,GOLD)
	txt(BIG,bp+Vector2(-10,39)*u,"%d"%game.story.coins,15,PAPER,7,false)
	for k in ["sound","home"]:
		draw_circle(s[k][0],s[k][1],Color(INK,.8))
		if k=="sound":
			var p=s[k][0]
			var q=s[k][1]
			draw_colored_polygon(PackedVector2Array([p+Vector2(-.5,-.18)*q,p+Vector2(-.22,-.18)*q,p+Vector2(.08,-.46)*q,p+Vector2(.08,.46)*q,p+Vector2(-.22,.18)*q,p+Vector2(-.5,.18)*q]),PAPER)
			if game.audio.on: draw_arc(p+Vector2(.1,0)*q,q*.38,-.9,.9,10,PAPER,2.4*u,true)
			else: draw_line(p+Vector2(.2,-.25)*q,p+Vector2(.6,.25)*q,PAPER,2.4*u,true)
		else:
			draw_arc(s[k][0],s[k][1]*.42,.4,TAU-.6,18,PAPER,2.6*u,true)
			draw_colored_polygon(PackedVector2Array([s[k][0]+Vector2(.62,-.05)*s[k][1],s[k][0]+Vector2(.18,-.1)*s[k][1],s[k][0]+Vector2(.5,-.5)*s[k][1]]),PAPER)
	if not seen_touch: return
	var opacity=1.-.52*smoothstep(1.4,2.7,game.t-touched_at)*float(joy<0 and hold.is_empty() and game.fight.danger<.05)
	for k in ["jump","trick","pal"]:
		var on=k in hold.values()
		var q=s[k][1]*(.92 if on else 1.)
		draw_circle(s[k][0]+Vector2(0,3*u),q+3*u,Color(INK,.38*opacity))
		draw_circle(s[k][0],q+2*u,Color(INK,opacity))
		draw_circle(s[k][0],q,Color({"jump":RED,"trick":Color("2f8fe8"),"pal":Color("ffb02a") if game.fight.duty() in ["진화!","필살!","온누리!"] else Color("8a5fe8")}[k],opacity))
		var word="뛰기"
		if k=="trick": word="묘기" if r.state!="ground" else "질주"
		elif k=="pal":
			word=game.fight.duty()
			if game.fight.call_t>0. and word=="공격": draw_circle(s[k][0],q,Color(INK,.45))
			if word in ["진화!","필살!","온누리!"]: draw_arc(s[k][0],q*(1.18+.08*sin(game.t*9.)),0,TAU,36,GOLD,4*u,true)
		elif r.state=="air" and r.twice: word="도약"
		txt(BIG,s[k][0]+Vector2(0,q*.2),word,q*(.56 if word.length()<3 else .46)/u,PAPER,5)
	var c=from if joy>=0 else Vector2(82*u,size.y-88*u)
	draw_circle(c,50*u,Color(INK,.32*opacity))
	draw_arc(c,50*u,0,TAU,40,Color(PAPER,.75*opacity),3*u,true)
	draw_circle(c+game.stick*34*u,24*u,Color(INK,opacity))
	draw_circle(c+game.stick*34*u,21*u,Color(PAPER,opacity))

func down(p,id):
	touched_at=game.t
	var s=spots()
	if game.cinema.on: return game.cinema.skip()
	if game.menu.open!="": return game.menu.press(p)
	if game.mode=="title":
		var D=doors()
		if p.distance_to(s.sound[0])<s.sound[1]*1.3: return game.audio.toggle()
		if D["name"].has_point(p):
			game.story.who=(game.story.who+1)%8
			game.story.save()
			game.ghost_run.send()
			return
		if D["open"].has_point(p): return game.show_opening()
		return game.start_timed() if D.race.has_point(p) else game.start()
	if p.distance_to(s.bag[0])<s.bag[1]*1.2: return game.menu.show_("bag")
	for k in ["sound","home"]:
		if p.distance_to(s[k][0])<s[k][1]*1.25:
			if k=="sound": game.audio.toggle()
			else: game.reset()
			return
	if seen_touch:
		for k in ["jump","trick","pal"]:
			if p.distance_to(s[k][0])<s[k][1]*1.3:
				hold[id]=k
				if k=="jump": game.press_jump()
				elif k=="pal": game.press_pal()
				else: game.press_trick()
				return
		if p.x<size.x*.5 and joy<0:
			joy=id
			from=p
			game.stick=Vector2.ZERO
			return
	# 서 있을 때 파트너를 직접 만지면 논다.
	if game.fight.can_play():
		var o_=game.cam.unproject_position(game.fight.pal_at+Vector3(0,.7,0))*size/Vector2(get_viewport_rect().size)
		if p.distance_to(o_)<80*u: return game.fight.play_with()
	if look<0:
		look=id
		look_at_=p

func up(id):
	if hold.has(id):
		if hold[id]=="jump": game.rider.hold=false
		hold.erase(id)
	if id==joy:
		joy=-1
		game.stick=Vector2.ZERO
	if id==look: look=-1

func drag(p,id):
	touched_at=game.t
	if game.menu.open!="": return
	if id==joy:
		var d=(p-from)/(50*u)
		if d.length()>1.6: from=p-d.normalized()*1.6*50*u
		game.stick=d.limit_length()
	elif id==look:
		var d=p-look_at_
		look_at_=p
		game.yaw-=d.x*.0052/sqrt(u)
		game.pitch=clampf(game.pitch+d.y*.004/sqrt(u),-.25,1.2)
		game.free_look=1.3

func _input(e):
	if e is InputEventScreenTouch:
		seen_touch=true
		if e.pressed: down(e.position,e.index)
		else: up(e.index)
	elif e is InputEventScreenDrag: drag(e.position,e.index)
	elif e is InputEventMouseButton and e.device!=-1 and e.button_index==1:
		if e.pressed: down(e.position,99)
		else: up(99)
	elif e is InputEventMouseMotion and e.device!=-1 and look==99: drag(e.position,99)
