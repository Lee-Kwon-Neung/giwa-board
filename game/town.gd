extends Node3D
# 달빛골목. 모든 길과 지붕을 여기서 짓는다. 단위는 미터, 북쪽(-z)으로 갈수록 언덕이다.
const Kit=preload("res://kit.gd")
const GIWA="566079"
const GIWA2="4d6b68"
const GIWA3="6d5468"
const PLASTER="e2cfae"
const WOOD="9a5a3c"
const STONE="b7a58f"
var rails=[]      # 탈 수 있는 선 {pts, kind, box}
var pads=[]       # 장승 도약대 [자리, 솟는 빠르기]
var wisps=[]      # 도깨비불 자리
var body=StaticBody3D.new()
var roofs=StaticBody3D.new()
var k
var thin=Kit.new()   # 전선처럼 가는 것: 그림자를 만들지 않는다

func start(): k=Kit.new()
func finish():
	add_child(k.node())
	for q in [[k.solid,body],[k.tiles,roofs]]:
		if q[0].size()==0: continue
		var s=ConcavePolygonShape3D.new()
		s.set_faces(q[0])
		var o=CollisionShape3D.new()
		o.shape=s
		q[1].add_child(o)

static func climb(z):
	# 언덕길 높이: z 10에서 0, z -40에서 12
	var t=clampf((10.-z)/50.,0.,1.)
	return 12.*t*t*(3.-2.*t)

func rail(pts,kind="난간"):
	var a=PackedVector3Array()
	for q in pts: a.append(k.at*q)
	var lo=a[0]
	var hi=a[0]
	var run=PackedFloat32Array([0.])
	for i in range(1,a.size()):
		lo=lo.min(a[i])
		hi=hi.max(a[i])
		run.append(run[-1]+a[i].distance_to(a[i-1]))
	rails.append({"pts":a,"kind":kind,"run":run,"box":AABB(lo-Vector3.ONE*1.6,hi-lo+Vector3.ONE*3.2)})

func roof(xf,w,d,h,s,lift=.7):
	var keep=k.at
	for side in 2:
		k.at=keep*xf*Transform3D(Basis(Vector3.UP,PI*side),Vector3.ZERO)
		k.begin()
		var pt=func(u,q):
			var x=u*2.-1.
			return Vector3(x*w*.5,h*pow(q,1.5)+lift*pow(absf(x),3.)*(1.-.65*q),(1.-q)*d*.5)
		var span=Vector2(w,sqrt(d*d*.25+h*h))
		k.hard=true
		k.roofing=true
		k.grid(pt,12,7,s,1,func(u,q): return Vector2(u*span.x,(1.-q)*span.y))
		k.hard=false
		k.roofing=false
		k.grid(func(u,q): return pt.call(1.-u,q)-Vector3(0,.26,0),12,3,"6b4436",5,func(u,q): return Vector2(u*span.x,q*span.y))
		for i in 12:
			var a=pt.call(i/12.,0.)
			var b=pt.call((i+1)/12.,0.)
			var x0=i/12.*w
			var x1=(i+1)/12.*w
			var co=k.c(s,13)
			var dn=Vector3(0,-.26,0)
			k.tri(a+dn,b+dn,b,co,Vector2(x0,0),Vector2(x1,0),Vector2(x1,.26))
			k.tri(a+dn,b,a,co,Vector2(x0,0),Vector2(x1,.26),Vector2(x0,.26))
		for i in 7:
			var dn=Vector3(0,-.26,0)
			var a=pt.call(1.,i/7.)
			var b=pt.call(1.,(i+1)/7.)
			k.quad(a+dn,b+dn,b,a,k.c(s,0))
			a=pt.call(0.,i/7.)
			b=pt.call(0.,(i+1)/7.)
			k.quad(b+dn,a+dn,a,b,k.c(s,0))
		k.done()
		var eave=[]
		for i in 13: eave.append(pt.call(i/12.,0.)+Vector3(0,.02,0))
		rail(eave,"처마")
	k.at=keep*xf
	var top=[]
	for i in 11:
		var x=i/5.-1.
		top.append(Vector3(x*(w*.5-.1),h+lift*pow(absf(x),3.)*.35,0))
	for i in 10:
		var a=top[i]
		var b=top[i+1]
		k.hexa([a+Vector3(0,-.1,.17),b+Vector3(0,-.1,.17),b+Vector3(0,-.1,-.17),a+Vector3(0,-.1,-.17),a+Vector3(0,.3,.12),b+Vector3(0,.3,.12),b+Vector3(0,.3,-.12),a+Vector3(0,.3,-.12)],s,0)
	for e in [top[0],top[10]]: k.ball(e+Vector3(0,.3,0),Vector3(.2,.34,.24),s,0,7,5)
	rail(top.map(func(q): return q+Vector3(0,.32,0)),"용마루")
	k.hard=true
	k.at=keep

# 한옥. 앞은 +z.
func hanok(xf,w,d,hw,h,s=GIWA,wall_=PLASTER):
	var keep=k.at
	k.at=keep*xf
	k.box(Vector3.ZERO,Vector3(w+1.,.5,d+1.2),STONE,3,["cbbba4",12])
	k.box(Vector3(0,.5,0),Vector3(w,hw,d),wall_,0)
	k.hard=false
	var n=maxi(3,int(w/2.2))
	for i in n+1:
		var x=(float(i)/n-.5)*w
		for z in [d*.5+.03,-d*.5-.03]: k.box(Vector3(x,.5,z),Vector3(.24,hw,.2),WOOD,5)
	for z in [d*.5+.05,-d*.5-.05]:
		k.box(Vector3(0,.5+hw-.42,z),Vector3(w+.2,.3,.22),WOOD,5)
		k.box(Vector3(0,.5,z),Vector3(w+.1,.2,.22),WOOD,5)
	for i in n:
		var x=((i+.5)/n-.5)*w
		var ww=w/n-.5
		if i%3!=1: k.box(Vector3(x,.75,d*.5+.04),Vector3(ww,hw-1.3,.1),"ffeebc",11)
		else: k.box(Vector3(x,1.3,d*.5+.04),Vector3(ww*.8,hw-2.1,.1),"ffe2a0",11)
		if i%2==0: k.box(Vector3(x,1.4,-d*.5-.04),Vector3(ww*.7,hw-2.2,.1),"ffeebc",11)
	for s_ in [-1,1]:
		# 박공
		k.begin()
		var x=s_*w*.5
		var a=Vector3(x,.5+hw,d*.5*s_)
		var b=Vector3(x,.5+hw,-d*.5*s_)
		k.tri(a,b,Vector3(x,.5+hw+h*.72,0),k.c(wall_,0))
		k.done()
	k.hard=true
	roof(Transform3D(Basis.IDENTITY,Vector3(0,.42+hw,0)),w+2.2,d+2.8,h,s)
	k.at=keep

# 돌담. 경사를 따라 비스듬해도 된다.
func wall(a,b,h=1.5,s=STONE,tile=GIWA):
	var d=(b-a)
	d.y=0
	var o=d.normalized().cross(Vector3.UP)
	var up=Vector3.UP*h
	var dn=Vector3.DOWN*.8
	var v=func(q,r,y): return q+o*r+y
	k.hexa([v.call(a,.22,dn),v.call(b,.22,dn),v.call(b,-.22,dn),v.call(a,-.22,dn),v.call(a,.18,up),v.call(b,.18,up),v.call(b,-.18,up),v.call(a,-.18,up)],s,3)
	var t=up+Vector3(0,.34,0)
	k.hexa([v.call(a,.42,up),v.call(b,.42,up),v.call(b,-.42,up),v.call(a,-.42,up),v.call(a,.07,t),v.call(b,.07,t),v.call(b,-.07,t),v.call(a,-.07,t)],tile,1)
	rail([a+t,b+t],"담장")

# 둥근 비탈. a에서 b로 갈 때 오른쪽을 본다.
func bank(a,b,r=2.6,s="c9b79d",kind=12):
	var d=(b-a).normalized()
	var f=d.cross(Vector3.UP).normalized()
	var l=a.distance_to(b)
	k.begin()
	k.grid(func(u,w):
		var t=w*PI*.5
		return a.lerp(b,u)+f*(r-r*sin(t))+Vector3.UP*(r-r*cos(t)),maxi(1,int(l/4.)),9,s,kind,func(u,w): return Vector2(u*l,w*r*1.57))
	k.done()
	var top=Vector3.UP*(r+.04)+f*.02
	k.hard=false
	k.tube(a+top,b+top,.09,.09,"8a6f6a",0,6)
	k.hard=true
	rail([a+top+Vector3(0,.08,0),b+top+Vector3(0,.08,0)],"턱")

func stairs(x0,x1,a,b):
	# a, b: (z, y). 보이는 것은 계단, 부딪히는 것은 비탈.
	var n=maxi(2,int(absf(b.y-a.y)/.3))
	k.hard=false
	for i in n:
		var z0=lerpf(a.x,b.x,float(i)/n)
		var z1=lerpf(a.x,b.x,float(i+1)/n)
		var y=lerpf(a.y,b.y,float(i+1)/n)
		k.ink=.6
		k.box(Vector3((x0+x1)*.5,minf(a.y,b.y)-1.,(z0+z1)*.5),Vector3(x1-x0,y-minf(a.y,b.y)+1.,absf(z1-z0)),"d2c2a8" if i%2 else "c5b398",0)
	k.ink=1.
	k.hard=true
	var p=[Vector3(x0,a.y+.08,a.x),Vector3(x1,a.y+.08,a.x),Vector3(x1,b.y+.08,b.x),Vector3(x0,b.y+.08,b.x)]
	k.solid.append_array([p[0],p[2],p[1],p[0],p[3],p[2]])

func handrail(pts,h=.95):
	k.hard=false
	var top=pts.map(func(q): return q+Vector3(0,h,0))
	for i in pts.size()-1:
		k.tube(top[i],top[i+1],.055,.055,"c8503f",0,6)
		var m=maxi(1,int(pts[i].distance_to(pts[i+1])/2.6))
		for j in m+1:
			var q=pts[i].lerp(pts[i+1],float(j)/m)
			k.tube(q-Vector3(0,.3,0),q+Vector3(0,h,0),.045,.045,"8d4538",0,5,false)
	k.hard=true
	rail(top.map(func(q): return q+Vector3(0,.07,0)))

func say(text,pos,size,face,ink_="2b1b2c",rot=0.,bg=null):
	var l=Label3D.new()
	l.text=text
	l.font=load("res://fonts/BlackHanSans.ttf")
	l.font_size=96
	l.pixel_size=size/96.
	l.modulate=Color(face)
	l.outline_modulate=Color(ink_)
	l.outline_size=18
	l.position=k.at*pos
	l.basis=k.at.basis*Basis(Vector3.UP,rot)
	l.double_sided=false
	l.shaded=false
	add_child(l)

# 네모난 옛 상가. 앞은 +z.
func shop(xf,w,d,h,s,kind,name_,sign_="c8433a",awn="e8b04a",face="fff3d6"):
	var keep=k.at
	k.at=keep*xf
	k.box(Vector3.ZERO,Vector3(w,h,d),s,kind,["8f8794",12])
	k.box(Vector3(0,h,d*.5-.15),Vector3(w,.45,.3),"d9c9ae",0)
	k.box(Vector3(0,h,-d*.5+.15),Vector3(w,.45,.3),"d9c9ae",0)
	rail([Vector3(-w*.5,h+.48,d*.5-.15),Vector3(w*.5,h+.48,d*.5-.15)],"옥상 난간")
	k.hard=false
	k.box(Vector3(0,.1,d*.5+.02),Vector3(w-1.,2.3,.12),"ffdf9a",7)
	for i in 3: k.box(Vector3((i-1)*(w-1.)/2.98,.1,d*.5+.09),Vector3(.12,2.3,.08),"5a3a34",0)
	var y=3.7
	while y<h-1.2:
		var m=int(w/2.4)
		for i in m:
			var on=(i*7+int(y*3.))%3!=0
			k.box(Vector3(((i+.5)/m-.5)*w,y,d*.5+.02),Vector3(1.4,1.25,.12),"ffd98a" if on else "7f9bb0",7 if on else 0)
			k.box(Vector3(((i+.5)/m-.5)*w,y-.14,d*.5+.1),Vector3(1.65,.14,.3),"d9c9ae",0)
		y+=2.7
	k.hard=true
	k.hexa([Vector3(-w*.48,2.42,d*.5+1.3),Vector3(w*.48,2.42,d*.5+1.3),Vector3(w*.48,2.95,d*.5),Vector3(-w*.48,2.95,d*.5),Vector3(-w*.48,2.54,d*.5+1.3),Vector3(w*.48,2.54,d*.5+1.3),Vector3(w*.48,3.07,d*.5),Vector3(-w*.48,3.07,d*.5)],awn,5)
	k.hard=false
	k.box(Vector3(0,3.1,d*.5+.12),Vector3(w*.8,1.05,.22),sign_,0)
	k.hard=true
	say(name_,Vector3(0,3.62,d*.5+.26),.86,face)
	k.at=keep

func tree(o,h=4.6,s="d98a3a",seed_=0):
	k.hard=false
	k.tube(o,o+Vector3(.1,h*.6,0),.24,.15,"7a4a3a",5,7)
	for i in 5:
		var a=TAU*i/5.+seed_
		k.ball(o+Vector3(cos(a)*1.05,h*.72+sin(i*2.1)*.35,sin(a)*1.05),Vector3(1.15,.95,1.15),s,8,8,6,.1,i+seed_)
	k.ball(o+Vector3(0,h*.98,0),Vector3(1.25,1.05,1.25),Color(s).lightened(.12),8,8,6,.1,seed_)
	k.hard=true

func pole(o,h=7.4):
	k.hard=false
	k.tube(o,o+Vector3(0,h,0),.15,.11,"8d8378",12,7)
	k.box(o+Vector3(0,h-.7,0),Vector3(1.9,.14,.14),"6b5148",5)
	k.tube(o+Vector3(.3,h-2.3,0),o+Vector3(.3,h-1.4,0),.26,.26,"7d8890",0,8)
	k.hard=true

func wire(a,b,sag=.8):
	var keep=k
	k=thin
	k.hard=false
	for off in [-.8,0.,.8]:
		var side=(b-a).normalized().cross(Vector3.UP)*off
		var pts=[]
		for i in 9:
			var t=i/8.
			pts.append(a.lerp(b,t)+side-Vector3(0,sin(t*PI)*sag,0))
		k.ink=0.
		for i in 8: k.tube(pts[i],pts[i+1],.035,.035,"2a2030",0,3,false)
		k.ink=1.
		if off==0.: rail(pts,"전깃줄")
	k.hard=true
	k=keep

func lanterns(a,b,n=5):
	k.hard=false
	var last=a
	for i in range(1,n+2):
		var t=float(i)/(n+1)
		var q=a.lerp(b,t)-Vector3(0,sin(t*PI)*.7,0)
		k.ink=0.
		k.tube(last,q,.02,.02,"3a2a30",0,3,false)
		k.ink=.7
		last=q
		if i<=n:
			k.tube(q+Vector3(0,-.42,0),q+Vector3(0,-.12,0),.2,.17,"f0604a",9,8)
			k.tube(q+Vector3(0,-.7,0),q+Vector3(0,-.42,0),.15,.2,"5f8fe0",9,8)
	k.ink=1.
	k.hard=true

func jangseung(o,face,v=17.,s="b06a3e"):
	k.hard=false
	var keep=k.at
	k.at=keep*Transform3D(Basis(Vector3.UP,face),o)
	var b=Vector3(0,0,-1.3)
	k.tube(b,b+Vector3(0,2.9,0),.36,.42,s,5,9)
	k.tube(b+Vector3(0,2.85,0),b+Vector3(0,3.05,0),.62,.62,"3a2c38",0,10)
	k.tube(b+Vector3(0,3.05,0),b+Vector3(0,3.6,0),.34,.3,"3a2c38",0,8)
	for x in [-.17,.17]:
		k.ball(b+Vector3(x,2.35,.36),.15,"fffbe8",0,8,6)
		k.ball(b+Vector3(x*.9,2.35,.49),.065,"2b1b2c",0,6,4)
		k.box(b+Vector3(x,2.52,.4),Vector3(.3,.08,.12),"3a2c38",0)
	k.ball(b+Vector3(0,2.08,.46),Vector3(.13,.17,.14),"c98050",0,7,5)
	k.box(b+Vector3(0,1.62,.34),Vector3(.5,.24,.16),"8a2f2c",0)
	for i in 4: k.box(b+Vector3((i-1.5)*.115,1.72,.4),Vector3(.09,.12,.12),"fffbe8",0)
	k.ink=.8
	k.tube(Vector3(0,.0,0),Vector3(0,.06,0),1.15,1.1,"6fe6ff",9,18)
	k.tube(Vector3(0,.05,0),Vector3(0,.1,0),.7,.66,"ffffff",9,14)
	k.ink=1.
	pads.append([k.at*Vector3.ZERO,v])
	k.at=keep
	k.hard=true

func light_road(pts,name_="달빛길"):
	# 매끈한 곡선 빛줄기. 하늘을 가로지르는 길.
	var out=[]
	for i in pts.size()-1:
		for j in 8: out.append(pts[i].cubic_interpolate(pts[i+1],pts[maxi(i-1,0)],pts[mini(i+2,pts.size()-1)],j/8.))
	out.append(pts[-1])
	k.hard=false
	k.ink=0.
	for i in out.size()-1: k.tube(out[i],out[i+1],.085,.085,"9ff2ff" if i%4<3 else "ffffff",9,5,false)
	k.ink=1.
	k.hard=true
	rail(out,name_)
	return out

func island(o,r,s):
	k.hard=false
	k.ball(o-Vector3(0,r*.62,0),Vector3(r,r*.8,r),"8f7a70",3,9,6,.12,r)
	k.hard=true
	k.tube(o-Vector3(0,.5,0),o,r*.94,r,"8fae5a",8,12)
	hanok(Transform3D(Basis(Vector3.UP,s),o),r*.95,r*.6,2.1,1.9,GIWA2)

func q3(x,y,z): return Vector3(x,y,z)
func turn(a,o): return Transform3D(Basis(Vector3.UP,a),o)

func _init():
	add_child(body)
	add_child(roofs)
	plaza()
	hill()
	west_side()
	east_side()
	upper()
	sky_road()
	var m=thin.node()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	far()

func ground(x0,x1,z0,z1,y,s,kind):
	k.ink=0.
	k.begin()
	k.quad(q3(x0,y,z1),q3(x1,y,z1),q3(x1,y,z0),q3(x0,y,z0),k.c(s,kind))
	k.ink=1.

func plaza():
	start()
	ground(-46,46,10,44.6,0,"9c93a3",4)
	ground(-46,46,53.4,70,0,"c3b09a",12)
	# 차선과 광장 무늬
	k.hard=false
	for i in 7: ground(-.14,.14,12+i*4.6,14.6+i*4.6,.02,"f3e6c8",0)
	for i in 9: ground(-20+i*1.5,-19.2+i*1.5,38,43,.02,"f3e6c8",0)
	for r in [[5.2,"d9604a"],[3.6,"f3e6c8"],[2.2,"4a78b8"]]:
		k.ink=0.
		k.tube(q3(16,.005,26),q3(16,.02+.004*(6.-r[0]),26),r[0],r[0],r[1],0,24)
		k.ink=1.
	k.hard=true
	# 마른 개울: 커다란 반원 길
	var r=2.8
	k.begin()
	k.grid(func(u,w):
		var x=lerpf(-46,46,u)
		var a=PI*.44
		var y=0.
		var z=0.
		if w<.36:
			var t=(1.-w/.36)*a
			z=53.4-(r*sin(a)-r*sin(t))
			y=-r*cos(t)
		elif w>.64:
			var t=((w-.64)/.36)*a
			z=44.6+(r*sin(a)-r*sin(t))
			y=-r*cos(t)
		else:
			z=lerpf(53.4-r*sin(a),44.6+r*sin(a),(w-.36)/.28)
			y=-r
		return q3(x,y+r*cos(a)*(0. if w>0. and w<1. else 1.)*0.,z),23,22,"cdbba0",12,func(u,w): return Vector2(u*92,w*11))
	k.done()
	k.hard=false
	ground(-46,46,48.4,49.6,-2.78,"7fc4d8",9)
	k.hard=true
	for z in [44.6,53.4]:
		for s in [[-46,-4],[4,46]]: rail([q3(s[0],.06-r*cos(PI*.44)*0.,z),q3(s[1],.06,z)],"개울 턱")
	k.box(q3(0,-3,70.6),Vector3(94,8.4,1.),"b98d74",2)
	rail([q3(-46,5.45,70.6),q3(46,5.45,70.6)],"담장")
	# 다리
	k.hexa([q3(-4,-.35,53.8),q3(4,-.35,53.8),q3(4,-.35,44.2),q3(-4,-.35,44.2),q3(-4,.03,53.8),q3(4,.03,53.8),q3(4,.03,44.2),q3(-4,.03,44.2)],"a5694a",5)
	for x in [-3.9,3.9]: handrail([q3(x,0,54),q3(x,0,44)],.8)
	# 양 끝 둥근 비탈과 담
	bank(q3(-46,0,44.6),q3(-46,0,10),3.)
	bank(q3(46,0,10),q3(46,0,44.6),3.)
	k.box(q3(-46.5,-3,38),Vector3(1.,9.,64),"b98d74",2)
	k.box(q3(46.5,-3,38),Vector3(1.,9.,64),"b98d74",2)
	rail([q3(-46.5,6.05,70),q3(-46.5,6.05,6)],"담장")
	rail([q3(46.5,6.05,70),q3(46.5,6.05,6)],"담장")
	finish()
	start()
	# 개울 남쪽 상가
	shop(turn(PI,q3(-34,0,65)),13,8,7.2,"c98d6f",2,"기와슈퍼","3f7f6a","e8b04a")
	shop(turn(PI,q3(-19,0,65.5)),11,8,9.8,"d8c4a0",0,"달빛문방구","4a5fa8","d9604a")
	shop(turn(PI,q3(15,0,65.5)),12,8,8.4,"b9756a",2,"번개떡볶이","c8433a","f0d9a0")
	shop(turn(PI,q3(31,0,65)),14,8,6.4,"cdb89a",0,"도사 만화방","7a4a8a","6fae9a")
	hanok(turn(PI,q3(-3,0,66)),9,6,3.1,2.6,GIWA3)
	# 나무 점프대, 평상, 긴 의자
	for a in [[-9,33,0.],[8,16,PI],[28,34,PI*.5],[-30,18,-PI*.5]]:
		k.at=turn(a[2],q3(a[0],0,a[1]))
		k.hexa([q3(-1.5,-.2,1.9),q3(1.5,-.2,1.9),q3(1.5,-.2,-1.7),q3(-1.5,-.2,-1.7),q3(-1.5,.02,1.9),q3(1.5,.02,1.9),q3(1.5,1.25,-1.7),q3(-1.5,1.25,-1.7)],"c98a55",5)
		k.at=Transform3D.IDENTITY
	for a in [[-24,28],[33,20]]:
		k.box(q3(a[0],.42,a[1]),Vector3(4.6,.16,2.4),"b87a4a",5)
		k.hard=false
		for x in [-2,2]:
			for z in [-1,1]: k.box(q3(a[0]+x,0,a[1]+z),Vector3(.18,.42,.18),"7a4a34",0)
		k.hard=true
		for z in [-1.2,1.2]: rail([q3(a[0]-2.3,.6,a[1]+z),q3(a[0]+2.3,.6,a[1]+z)],"평상")
	for a in [[-14,22,0.],[9.5,29,PI*.5],[24,41,0.]]:
		k.at=turn(a[2],q3(a[0],0,a[1]))
		k.box(q3(0,0,0),Vector3(5.4,.5,.7),"c9b79d",12)
		for z in [-.34,.34]: rail([q3(-2.7,.54,z),q3(2.7,.54,z)],"긴 의자")
		k.at=Transform3D.IDENTITY
	handrail([q3(6,0,38),q3(18,0,38)],.6)
	handrail([q3(-40,0,34),q3(-30,0,40)],.6)
	jangseung(q3(-38,0,15),PI*.75,16.5)
	jangseung(q3(20,0,14.5),0.,17.5,"a85a48")
	# 파란 트럭
	k.at=turn(.5,q3(-7,0,16))
	k.box(q3(0,.55,.6),Vector3(2.1,.25,3.6),"5f86b8",0)
	k.box(q3(0,.5,-1.9),Vector3(2.1,1.7,1.4),"6f9ad0",0)
	k.hard=false
	k.box(q3(0,1.35,-2.62),Vector3(1.8,.7,.1),"cfe6ee",0)
	for x in [-1,1]:
		k.box(q3(x*1.02,.8,.6),Vector3(.08,.4,3.6),"4d74a4",0)
		for z in [-1.8,1.5]: k.tube(q3(x*1.1-.13,.42,z),q3(x*1.1+.13,.42,z),.42,.42,"3a3038",0,12)
	k.hard=true
	k.hexa([q3(-.8,-.1,5.),q3(.8,-.1,5.),q3(.8,.5,2.4),q3(-.8,.5,2.4),q3(-.8,.03,5.),q3(.8,.03,5.),q3(.8,.82,2.4),q3(-.8,.82,2.4)],"c98a55",5)
	k.at=Transform3D.IDENTITY
	for a in [[-41,41,1],[38,40,2],[41,14,3],[-42,57,4],[42,57,5],[5.6,57,6]]: tree(q3(a[0],0,a[1]),4.8+a[2]%3*.5,["d9803a","e8b43c","c8553a"][a[2]%3],a[2])
	finish()
	for x in 7: wisps.append(q3(-30+x*4.,-1.9,49))
	for x in 5: wisps.append(q3(7+x*2.6,1.7,38))
	wisps.append(q3(-9,3.6,29))
	wisps.append(q3(8,3.6,20))

func hill():
	start()
	# 언덕길
	k.begin()
	k.ink=0.
	var top=func(u,w): return q3(lerpf(-5,5,u),climb(lerpf(10,-40,w)),lerpf(10,-40,w))
	k.grid(top,2,30,"948b9e",4,func(u,w): return Vector2(u*10,w*52))
	k.hard=false
	k.grid(func(u,w): return q3(lerpf(-.12,.12,u),climb(lerpf(9,-39,w))+.03,lerpf(9,-39,w)),1,30,"f0c04f",0)
	for s in [-1,1]: k.grid(func(u,w): return q3(lerpf(s*4.4-.15,s*4.4+.15,u),climb(lerpf(10,-40,w))+.03,lerpf(10,-40,w)),1,30,"f3e6c8",0)
	k.hard=true
	k.ink=1.
	for s in [-1,1]:
		# 길 옆면
		k.begin()
		k.grid(func(u,w):
			var z=lerpf(10,-40,u if s>0 else 1.-u)
			return q3(s*5.,lerpf(-2.,climb(z),w),z),30,1,STONE,3,func(u,w): return Vector2(u*52,w*8))
		k.done()
	for i in 4:
		var z=2.-i*11.
		lanterns(q3(-6.6,climb(z)+5.2,z),q3(6.6,climb(z)+5.6,z),6)
	# 언덕을 따라 선 전봇대
	var ps=[]
	for z in [40,22,4,-14,-32,-52]:
		var q=q3(-6.2 if z<11 else -5.2,(terrace(z) if z<11 else 0.),z)
		pole(q)
		ps.append(q+Vector3(0,6.95,0))
	for i in ps.size()-1: wire(ps[i],ps[i+1])
	finish()
	for i in 6:
		var z=5.-i*7.
		wisps.append(q3(sin(i*1.3)*2.6,climb(z)+1.,z))
	for i in 4: wisps.append(ps[1].lerp(ps[2],.2+i*.2)+Vector3(0,.7-sin((.2+i*.2)*PI)*.8,0))

static func terrace(z): return 1.6 if z>-8 else (6. if z>-24 else (10.6 if z>-40 else 12.))

func plot(x0,x1):
	for a in [[10,-8,1.6],[-8,-24,6.],[-24,-40,10.6]]:
		k.box(q3((x0+x1)*.5,-2,(a[0]+a[1])*.5),Vector3(x1-x0,a[2]+2.,a[0]-a[1]),"b09a84",3,["d8c3a0",0])

func west_side():
	start()
	plot(-46,-5)
	bank(q3(-46,1.6,-8),q3(-30,1.6,-8),2.6)
	bank(q3(-24,0,10),q3(-8,0,10),1.6)
	bank(q3(-22,6,-24),q3(-8,6,-24),2.6)
	hanok(turn(0,q3(-14,1.6,-1)),11,6,3.,2.8)
	hanok(turn(PI*.5,q3(-37,1.6,2)),9,5.5,2.9,2.5,GIWA3)
	wall(q3(-28,1.6,9.6),q3(-46,1.6,9.6),1.3)
	hanok(turn(PI*.5,q3(-13,6,-16)),10,6,3.1,2.8,GIWA2)
	hanok(turn(0,q3(-34,6,-17)),13,6.5,3.2,3.,GIWA)
	wall(q3(-24,6,-9),q3(-40,6,-9),1.2)
	finish()
	start()
	hanok(turn(0,q3(-15,10.6,-32)),12,6,3.,2.8,GIWA3)
	hanok(turn(-PI*.5,q3(-36,10.6,-32)),10,6,3.,2.7)
	wall(q3(-5.4,1.6,1.),q3(-5.4,1.6,-7.6),1.3)
	wall(q3(-5.6,10.6,-24.6),q3(-5.6,10.6,-39.6),1.4)
	wall(q3(-24,10.6,-25),q3(-46,10.6,-25),1.2)
	# 장독대
	k.box(q3(-25,1.6,2),Vector3(5,.4,4),STONE,3)
	for i in 9:
		var q=q3(-26.6+i%3*1.6,2.,.8+int(i/3)*1.3)
		var s=.42+.1*(i*5%3)
		k.hard=false
		k.ball(q+Vector3(0,s*1.1,0),Vector3(s,s*1.15,s),"7d4a34",0,10,7)
		k.tube(q+Vector3(0,s*2.05,0),q+Vector3(0,s*2.25,0),s*.72,s*.5,"5f3628",0,10)
		k.hard=true
	jangseung(q3(-26,6,-19),PI*.5,16.,"9a6a3e")
	tree(q3(-24,1.6,-5),5.2,"e8b43c",2)
	tree(q3(-22.5,6,-13),5.,"d9803a",4)
	tree(q3(-25,10.6,-36),5.4,"c8553a",7)
	tree(q3(-43,6,-12),5.,"8fae5a",1)
	finish()
	for i in 5: wisps.append(q3(-18.4+i*2.2,8.7+absf(i-2)*.12,-1))
	for i in 4: wisps.append(q3(-39.5+i*3.6,13.6,-17))

func east_side():
	start()
	plot(5,34)
	k.box(q3(43.7,-2,-15),Vector3(5.4,11.,50),"c98d6f",2,["8f8794",12])
	rail([q3(41.1,9.04,10),q3(41.1,9.04,-40)],"옥상 난간")
	bank(q3(8,0,10),q3(17,0,10),1.6)
	bank(q3(23.5,0,10),q3(33,0,10),1.6)
	bank(q3(18,1.6,-8),q3(33,1.6,-8),2.6)
	hanok(turn(0,q3(13.5,1.6,-2)),10,6,3.,2.7,GIWA2)
	hanok(turn(-PI*.5,q3(27,1.6,2)),9,6,3.,2.6)
	hanok(turn(-PI*.5,q3(12.5,6,-16)),11,6,3.1,2.8)
	hanok(turn(PI,q3(26,6,-17)),10,6,3.,2.7,GIWA3)
	wall(q3(5.4,6,-9),q3(5.4,6,-15),1.2)
	finish()
	start()
	hanok(turn(0,q3(14,10.6,-32)),11,6.5,3.1,2.9,GIWA2)
	hanok(turn(0,q3(28,10.6,-33)),8.5,6,2.9,2.5)
	wall(q3(5.6,10.6,-39.6),q3(5.6,10.6,-24.6),1.4)
	wall(q3(34,10.6,-24.6),q3(22,10.6,-24.6),1.2)
	# 긴 계단: 세 번 쉬어 올라간다.
	var st=[Vector2(10,0),Vector2(-4,4),Vector2(-8,4),Vector2(-21,8.4),Vector2(-25,8.4),Vector2(-38,12),Vector2(-40,12)]
	for i in 6:
		if i%2==0: stairs(34,41,st[i],st[i+1])
		else: k.box(q3(37.5,-2,(st[i].x+st[i+1].x)*.5),Vector3(7,st[i].y+2.,absf(st[i].x-st[i+1].x)),"cbb99e",0,["d2c2a8",12])
	for x in [34.3,37.5,40.7]: handrail(st.slice(0,6).map(func(q): return q3(x,q.y,q.x)))
	jangseung(q3(20.5,6,-12),0.,16.)
	tree(q3(20,1.6,4),5.,"e8b43c",3)
	tree(q3(31.5,6,-11),4.8,"c8553a",5)
	tree(q3(21,10.6,-28),5.2,"d9803a",6)
	finish()
	for i in 6: wisps.append(q3(37.5,1.9+i*1.85+(.0),5.-i*7.5))
	for i in 4: wisps.append(q3(10.5+i*2.4,18.5,-32))

func upper():
	start()
	k.box(q3(0,6,-60),Vector3(92,6,40),"b09a84",3,["cdb596",0])
	k.hard=false
	ground(-5,5,-58,-40,12.03,"948b9e",4)
	for r in [[9.,"d8c8a8"],[8.2,"b7a58f"],[4.2,"d9604a"],[2.6,"4a78b8"]]:
		k.ink=0.
		k.tube(q3(0,12,-64),q3(0,12.05+.01*(9.-r[0]),-64),r[0],r[0],r[1],0,28)
	k.ink=1.
	# 정자: 큰 기와지붕과 여덟 기둥
	for i in 4:
		for s in [-1,1]: k.tube(q3(-24+i*3.4,12.6,-66+s*2.8),q3(-24+i*3.4,16.2,-66+s*2.8),.2,.2,"b8443a",0,8)
	k.hard=true
	k.box(q3(-18.9,12,-66),Vector3(13,.6,7.6),STONE,3,["b87a4a",5])
	roof(turn(0,q3(-18.9,16.,-66)),15,10,3.4,GIWA2,1.)
	k.hexa([q3(-20.5,11.8,-59.),q3(-17.3,11.8,-59.),q3(-17.3,11.8,-62.2),q3(-20.5,11.8,-62.2),q3(-20.5,12.03,-59.),q3(-17.3,12.03,-59.),q3(-17.3,12.6,-62.2),q3(-20.5,12.6,-62.2)],"c98a55",5)
	# 솟을대문
	for s in [-1,1]: k.box(q3(s*3.4,12,-42.5),Vector3(.9,4.2,1.),"b8443a",0)
	k.hard=false
	k.box(q3(0,15.4,-42.5),Vector3(7.7,.6,.7),"4a8a78",0)
	k.box(q3(0,16.,-42.4),Vector3(3.2,.95,.3),"33425e",0)
	k.hard=true
	say("달빛골목",q3(0,16.46,-42.22),.8,"ffe08a")
	roof(turn(0,q3(0,16.9,-42.5)),10.5,4.2,1.9,GIWA,.8)
	wall(q3(4.2,12,-42.5),q3(33,12,-42.5),1.5)
	wall(q3(-33,12,-42.5),q3(-4.2,12,-42.5),1.5)
	finish()
	start()
	hanok(turn(-.5,q3(25,12,-66)),13,7,3.4,3.2,GIWA3)
	hanok(turn(.9,q3(-39,12,-55)),9,6,3.,2.6)
	jangseung(q3(8.5,12,-54),PI,18.5)
	jangseung(q3(-8,12,-73),0.,17.5,"a85a48")
	bank(q3(46,12,-48),q3(46,12,-79),3.)
	bank(q3(-28,12,-79.6),q3(-46,12,-79.6),2.6)
	for i in 6: tree(q3(-40+i*15.6,12,-77),5.8,["e8b43c","c8553a","d9803a"][i%3],i*3)
	k.box(q3(0,8,-80.3),Vector3(94,8.,1.),"b98d74",3)
	k.box(q3(46.6,8,-60),Vector3(1.,8.,41),"b98d74",3)
	k.box(q3(-46.6,8,-60),Vector3(1.,8.,41),"b98d74",3)
	k.box(q3(-46.5,-3,-17),Vector3(1.,16.,56),"b98d74",2)
	k.box(q3(46.8,-3,-17),Vector3(1.,16.,56),"b98d74",2)
	finish()
	for i in 5: wisps.append(q3(-23.6+i*2.4,20.6,-66))

func sky_road():
	start()
	island(q3(27,24,-40),5.5,.4)
	island(q3(30,27,2),6.,-.6)
	island(q3(-24,22,24),5.,.9)
	# 윗마을 장승에서 솟아 빛줄기를 타고 섬을 지나 광장으로 내려온다.
	var a=light_road([q3(8.5,14.8,-55.),q3(8.7,17.9,-58.6),q3(12,19.6,-62.),q3(20,22,-61),q3(30,26,-52),q3(27.5,29.6,-40),q3(20,29,-26),q3(25,31.4,-10),q3(30,33.6,2),q3(24,29.5,16),q3(4,26,28),q3(-14,26.5,30),q3(-24,28,24),q3(-34,22,12),q3(-38,15,22),q3(-30,8,36),q3(-14,3.2,40),q3(0,1.5,38)])
	for i in range(6,a.size()-4,5): wisps.append(a[i]+Vector3(0,.9,0))
	finish()

func far():
	# 멀리 산과 아랫마을 불빛
	start()
	k.hard=false
	k.ink=1.6
	for q in [[-95,-130,60,46],[-30,-160,80,64],[55,-150,70,54],[120,-90,60,44],[-130,-40,60,40],[-120,60,50,26],[130,30,56,30]]:
		k.ball(q3(q[0],-8,q[1]),Vector3(q[2],q[3],q[2]*.8),"66769a",0,14,9,.09,q[0])
	k.ink=1.
	ground(-260,260,70,240,-4,"6f7f6a",8)
	ground(-260,-47,-200,70,-4,"6f7f6a",8)
	ground(47,260,-200,70,-4,"6f7f6a",8)
	for i in 34:
		var x=-150.+fposmod(i*61.7,300.)
		var z=88.+fposmod(i*37.3,90.)
		var h=5.+i*7%9
		k.box(q3(x,-4,z),Vector3(7+i%4*2,h,7),["b9a08c","a88a80","c4b094"][i%3],0)
		for j in 3: k.box(q3(x-2+j*2,-2+j%2*2.4,z-3.55),Vector3(1.1,1.2,.1),"ffd98a",9)
	k.hard=true
	finish()
