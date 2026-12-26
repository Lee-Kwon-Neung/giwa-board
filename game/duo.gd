extends RefCounted
# 합체 필살기 장면. 진화 단계마다 네 컷이고, 컷마다 카메라와 두 사람의 자세를 직접 정한다.
# 무대 좌표: +z가 적을 향한 앞, +x가 왼쪽, +y가 위. 배경은 fight.gd의 backstage가 깐다.
const CUTS=[.10,.25,.38,.51,.64]
var game
var O=Vector3.ZERO
var S=Basis.IDENTITY
var beat=-1
var orb=Vector3.ZERO      # 불빛이 모이는 자리
var orb_r=0.

# 솔이 자세: up 몸통 방향, tw 어깨 비틀기, h 왼손 오른손(어깨에서), f 왼발 오른발(골반에서), e 눈 m 입
const POSE={
	"ready":{"up":Vector3(.30,1,0),"tw":.35,"h":[Vector3(.30,-.10,-.22),Vector3(-.12,-.30,.20)],"f":[Vector3(.24,-.56,-.20),Vector3(-.26,-.52,.20)],"e":8,"m":7},
	"cock":{"up":Vector3(-.22,1,.10),"tw":-.7,"h":[Vector3(.34,.12,-.22),Vector3(-.30,.05,.26)],"f":[Vector3(.04,-.70,-.06),Vector3(-.52,-.34,.10)],"e":4,"m":4},
	"kick":{"up":Vector3(-.50,1,-.10),"tw":.6,"h":[Vector3(-.22,.10,-.36),Vector3(-.10,-.22,.36)],"f":[Vector3(-.10,-.68,-.06),Vector3(.70,-.04,.04)],"e":2,"m":2},
	"ride":{"up":Vector3(.42,1,0),"tw":.15,"h":[Vector3(.30,-.22,-.16),Vector3(-.24,.34,.18)],"f":[Vector3(.04,-.42,-.34),Vector3(-.04,-.42,.34)],"e":2,"m":2},
	"smash":{"up":Vector3(.10,1,0),"tw":0.,"h":[Vector3(-.10,.44,-.10),Vector3(-.10,.44,.10)],"f":[Vector3(.22,-.36,-.16),Vector3(-.34,-.44,.16)],"e":2,"m":2},
	"tuck":{"up":Vector3(.72,1,0),"tw":.2,"h":[Vector3(.26,-.32,-.18),Vector3(-.30,-.06,.24)],"f":[Vector3(.12,-.34,-.14),Vector3(-.16,-.36,.14)],"e":8,"m":4},
	"fly":{"up":Vector3(-1.0,.42,0),"tw":.4,"h":[Vector3(-.30,.14,-.30),Vector3(-.16,.02,.36)],"f":[Vector3(.72,-.08,-.03),Vector3(.12,-.38,.16)],"e":2,"m":2},
	"back":{"up":Vector3(-.10,1,0),"tw":-.3,"h":[Vector3(.10,-.34,-.24),Vector3(.24,-.16,.05)],"f":[Vector3(.12,-.68,-.14),Vector3(-.14,-.68,.14)],"e":7,"m":7},
	"raise":{"up":Vector3(-.12,1,0),"tw":0.,"h":[Vector3(.10,.46,-.14),Vector3(.10,.46,.14)],"f":[Vector3(.14,-.68,-.15),Vector3(-.16,-.66,.15)],"e":9,"m":2},
	"push":{"up":Vector3(.34,1,0),"tw":0.,"h":[Vector3(.50,.06,-.06),Vector3(.50,.06,.06)],"f":[Vector3(.32,-.56,-.12),Vector3(-.44,-.50,.14)],"e":2,"m":2}}

func start(g):
	game=g
	beat=-1
	var f=g.rider.ahead
	var foe=g.fight.near(g.rider.pos,30.)
	if foe!=null: f=foe.p-g.rider.pos
	f.y=0.
	f=f.normalized() if f.length()>.1 else Vector3.FORWARD
	S=Basis(Vector3.UP.cross(f),Vector3.UP,f)
	O=g.rider.pos+Vector3.UP*2.

static func ease_(k): return 1.-pow(1.-clampf(k,0.,1.),3.)

func sol(at,name_,to="",k=0.,turn=Vector3.ZERO,shake=0.):
	var a=POSE[name_]
	var b=POSE[to] if to!="" else a
	var p={"up":a.up.lerp(b.up,k),"tw":lerpf(a.tw,b.tw,k),"h":[a.h[0].lerp(b.h[0],k),a.h[1].lerp(b.h[1],k)],"f":[a.f[0].lerp(b.f[0],k),a.f[1].lerp(b.f[1],k)],"e":(b if k>.5 else a).e,"m":(b if k>.5 else a).m}
	var H=game.hero
	# 몸은 +x를 본다. 무대의 앞(+z)으로 돌린다.
	var B=S*Basis.from_euler(turn)*Basis(Vector3(0,0,1),Vector3.UP,Vector3(-1,0,0))
	H.transform=Transform3D(B,O+S*(at-Vector3(0,.72,0)+Vector3(randf_range(-1,1),randf_range(-1,1),0)*shake))
	H.staged(p)

func board(x):
	var B=game.hero.board
	B.visible=x!=null
	if x!=null: B.transform=x

func pal(at,turn=Vector3.ZERO,size=Vector3.ONE):
	var o=game.fight.pals[game.fight.stage]
	o.held=false
	o.transform=Transform3D(S*Basis.from_euler(turn)*Basis.from_scale(size),O+S*at)
	game.fight.pal_at=o.position
	for i in o.rest.size():
		if i!=o.rest.size(): o.put(i)
	o.bend=[-.25,-.25,.15,.15]
	return o

func look(from,to,fov,roll=0.):
	var c=game.cam
	var port=game.hud.size.y>game.hud.size.x
	var a=O+S*from
	var b=O+S*to
	if port: a=b+(a-b)*1.28
	c.look_at_from_position(a,b)
	c.rotate_object_local(Vector3.BACK,roll)
	c.fov=fov
	c.h_offset=0.
	c.v_offset=0.
	if game.shake>0.: c.h_offset=randf_range(-.05,.05)*game.shake; c.v_offset=randf_range(-.05,.05)*game.shake
	game.cam_at=a
	game.dome.position=a
	game.cinema.backdrop.position=a

func ring(at,n,r,col): game.fight.rings.append([O+S*at,S*n,0.,.4,r,col,.4])
func bolt(a,b,w,col): game.fight.bolts.append([game.fight.jag(O+S*a,O+S*b,.35),0.,.13,w*.55,col])
func hit(at,size,col,sound="smack"):
	game.burst(O+S*at,size,Color(col))
	game.audio.hit(sound,-2.)
	game.audio.hit("thud",-3.)
	game.shake=maxf(game.shake,.9)

func run(q):
	var i=0
	while i<3 and q>CUTS[i+1]: i+=1
	var k=clampf((q-CUTS[i])/(CUTS[i+1]-CUTS[i]),0.,1.)
	var fresh=i!=beat
	beat=i
	orb_r=0.
	if fresh:
		for r in game.hero.ribbons: r.fresh=true
		game.audio.hit("swing%d"%(i%2),-5.)
	call("act%d"%game.fight.stage,i,k,fresh)
	var F=game.fight
	F.pals[F.stage].direct(game.cam_at)
	F.pals[F.stage].emote(0.,1. if i>0 else 0.,1.)
	game.hero.flutter(.016,game.cam_at,S*Vector3(0,.5,9.))

var once=0.
func at(k,x,fresh):
	# 컷 안에서 k가 x를 지나는 순간 한 번만 참.
	if fresh: once=0.
	if k>=x and once<x:
		once=x
		return true
	return false

# 1단계: 찌릿이 공처럼 돌고, 솔이가 힘껏 찬다.
func act1(i,k,fresh):
	var t=game.fight.t*4.
	board(null)
	match i:
		0:
			sol(Vector3(.45,0,0),"ready","cock",ease_(k*1.6)*.35)
			var o=pal(Vector3(-.55,-.66+.42*sin(ease_(k)*1.9),.35),Vector3(-.5*k,.5-.4*k,0),Vector3(1.-.1*k,1.+.2*k,1.-.1*k)*1.05)
			o.put(2,Vector3.ZERO,Vector3(-1.4*k,0,0)); o.put(3,Vector3.ZERO,Vector3(-1.4*k,0,0))
			look(Vector3(-.5+.5*k,-.35,3.0-.5*k),Vector3(0,.12,0),44.,-.10)
			if at(k,.1,fresh): ring(Vector3(-.55,-.6,.35),Vector3.UP,2.,"7ff4ff")
		1:
			var spin=k*k*40.
			sol(Vector3(0,0,-.35),"ready","cock",ease_(k*2.))
			var s=1.-.18*k
			ball(Vector3(0,.10+.95*(1.-k)*(1.-k)+.02*sin(t*9.),.55),spin,s)
			look(Vector3(-2.7,.05,.3),Vector3(0,.15,.1),42.,.08)
			for j in 2: if randf()<.5: bolt(Vector3(randf_range(-1,1),randf_range(-1,1.2),.55+randf_range(-1,1)),Vector3(0,.35,.55),.05,"7ff4ff")
		2:
			# 차는 순간은 딱 멈춘다.
			var g=clampf(k/.22,0.,1.)
			var stop=k<.62
			var fly=maxf(0.,k-.62)*13.
			sol(Vector3(0,0,-.35+.12*g),"cock","kick",g*g,Vector3.ZERO,.02 if k>.2 and stop else 0.)
			var sq=1.-.42*float(k>.2 and stop)
			ball(Vector3(0,.12,.62+fly),40.+k*8.,1.,sq)
			look(Vector3(-2.0,-.15,1.2-.3*k),Vector3(0,.2,.25+fly*.12),46.,-.16)
			if at(k,.2,fresh):
				hit(Vector3(.5,.15,.7),0.63,"7ff4ff","final")
				game.audio.voice("hero_go0",-2.)
				for j in 6: bolt(Vector3(0,.2,.7),Vector3(randf_range(-2,2),randf_range(-1.5,2),.7+randf_range(-1,2)),.09,["ffffff","7ff4ff"][j%2])
		3:
			# 카메라로 날아오는 번개 공
			sol(Vector3(.75,.25,-1.9),"kick")
			ball(Vector3(-.1*sin(k*9.),.08*cos(k*11.),-.9+3.2*k*k),60.+k*60.,1.)
			look(Vector3(0,.0,3.4),Vector3(0,.12,0),46.+8.*k,.2*k)
			for j in 3: if randf()<.7:
				var z=-.9+3.2*k*k
				bolt(Vector3(0,.2,z),Vector3(randf_range(-1.6,1.6),randf_range(-1.2,1.6),z-1.5),.07,["ffffff","7ff4ff","ffe14a"][j])

func ball(at_,spin,size=1.,sq=1.):
	var o=pal(at_,Vector3(spin,0,0),Vector3.ONE*size)
	# 가운데를 축으로 돌고, 닿은 쪽으로 눌린다.
	var B=S*Basis.from_scale(Vector3(1./sqrt(sq),1./sqrt(sq),sq))*Basis.from_euler(Vector3(spin,0,0))*Basis.from_scale(Vector3.ONE*size*1.1)
	o.transform=Transform3D(B,O+S*at_-B*Vector3(0,.48,0))
	for j in 4: o.put(2+j,Vector3(0,.10,0),Vector3(-1.5 if j<2 else 1.5,0,0))
	o.put(6,Vector3.ZERO,Vector3(1.6,0,0))
	o.put(1,Vector3(0,-.12,.0),Vector3(.7,0,0))

# 2단계: 솔이가 등에 올라타고 판을 치켜든 채 돌진해 내려친다.
func act2(i,k,fresh):
	var t=game.fight.t*4.
	var up_board=Transform3D(Basis.from_euler(Vector3(PI*.5-.45,0,.55)),Vector3(-.36,1.56,.30))
	match i:
		0:
			var y=lerpf(1.35,.78,ease_(k*1.5))
			gallop(Vector3(0,-.9,0),t,.5)
			sol(Vector3(0,y,-.05-.9*(1.-ease_(k*1.5))),"tuck","ride",ease_(k*1.4))
			board(up_board)
			look(Vector3(3.2,.1,1.9),Vector3(0,.62,.05),48.,.10)
			if at(k,.55,fresh): ring(Vector3(0,-.7,0),Vector3.UP,3.,"ffe14a"); game.audio.hit("land",-6.)
		1:
			var b=gallop(Vector3(0,-.9,0),t,1.)
			sol(Vector3(0,.78+b,.02),"ride")
			board(up_board)
			look(Vector3(-3.7,.0-.3*k,.8+.9*k),Vector3(0,.60,.2),48.,-.12)
			if at(k,.05,fresh): game.audio.hit("wall",-6.)
		2:
			var b=gallop(Vector3(0,-.9,-2.6+2.2*k),t,1.2)
			sol(Vector3(0,.78+b,-2.55+2.2*k),"ride")
			board(up_board)
			look(Vector3(.4,-.35,2.2),Vector3(0,.42,-.6),50.,.16)
			if at(k,.05,fresh): game.audio.voice("pal2",0.); ring(Vector3(0,0,-2),Vector3(0,0,1),4.,"ffe14a")
		3:
			var g=clampf((k-.35)/.2,0.,1.)
			var o=gallop(Vector3(-.75,-1.2,-.6+.9*k),t,.8)
			sol(Vector3(.42,.55+.25*sin(k*2.6),.1+.6*g),"smash","push",g,Vector3(.3*g,0,0),.02*float(g>=1.))
			# 두 손에 쥔 판을 머리 위에서 앞으로 휘두른다.
			board(Transform3D(Basis(Vector3.BACK,-1.9*g)*Basis.from_euler(Vector3(PI*.5,0,0))*Basis(Vector3.BACK,.0),Vector3(lerpf(-.12,.72,g),lerpf(1.95,1.15,g),0)))
			look(Vector3(-2.1+.4*k,-.35,2.7),Vector3(.0,.55,.2),54.,-.2)
			if at(k,.52,fresh):
				hit(Vector3(.7,.45,1.1),0.67,"ffe14a","final")
				for j in 5: bolt(Vector3(.3,.8,1.2),Vector3(randf_range(-2,2),randf_range(-1.5,2),1.2+randf_range(-1,1)),.10,["ffffff","ffe14a"][j%2])

func gallop(at_,t,w):
	var o=pal(at_+Vector3(0,.10*w*absf(sin(t*3.)),0),Vector3(.10*w*sin(t*6.),0,0))
	for j in 4:
		var s=sin(t*6.+[0.,.7,2.6,3.3][j])
		o.put(2+j,Vector3.ZERO,Vector3(-.95*s*w,0,0))
		o.bend[j]=(.9 if j<2 else -.7)*w*maxf(0.,cos(t*6.+[0.,.7,2.6,3.3][j]))
	o.put(1,Vector3.ZERO,Vector3(-.12*w*sin(t*6.+.8),0,0))
	o.put(6,Vector3.ZERO,Vector3(.4*w*sin(t*6.),0,0))
	return .10*w*absf(sin(t*3.))

# 3단계: 북을 세 번 울린 거인이 주먹에 탄 솔이를 던진다.
func act3(i,k,fresh):
	board(null)
	match i:
		0:
			var o=pal(Vector3(0,-1.6,0),Vector3(0,.35,0))
			for j in 3:
				if at(k,.18+.27*j,fresh):
					ring(Vector3(0,.3,-.5),S.inverse()*(game.cam_at-O).normalized(),4.+j,["7ff4ff","ffffff","ff9ad0"][j])
					game.audio.hit("beat",-1.,.9+.1*j); game.audio.hit("thud",-4.); game.shake=.7
					for m in 2: bolt(Vector3(randf_range(-2,2),4,-1),Vector3(randf_range(-1.5,1.5),-.5,-1),.12,"ffffff")
			var s=sin(clampf(fposmod(k/.27-.67+.33,1.),0.,1.)*PI)
			for j in 2:
				var on=1. if (int(k/.27)+j)%2==0 else .35
				o.put(2+j,Vector3.ZERO,Vector3(-2.4*on+1.1*s*on,0,(1. if j else -1.)*-.35)); o.bend[j]=-1.1
			sol(Vector3(1.25,-.62,.9),"back")
			look(Vector3(.9,-1.05,4.6-.6*k),Vector3(.25,.0,0),50.,-.08)
		1:
			var o=pal(Vector3(0,-1.6,0),Vector3(0,-.25*k,0))
			o.put(1,Vector3.ZERO,Vector3(0,.5*k,0))
			o.put(3,Vector3(0,-.05,-.1),Vector3(-.55+.9*k,0,-.45)); o.bend[1]=-1.35
			o.put(2,Vector3.ZERO,Vector3(-1.5,0,.3)); o.bend[0]=-.2
			o.direct()
			sol(fist(o,14)+Vector3(0,.62,.05),"tuck","",0.,Vector3.ZERO,.012*k)
			look(Vector3(-.4,.35,3.1),fist(o,14)*.7+Vector3(0,.35,0),46.,.10)
			if at(k,.1,fresh): game.audio.hit("suck",-3.)
		2:
			var g=ease_(k/.30)
			var o=pal(Vector3(0,-1.6,.2*g),Vector3(.25*g,.5*g,0))
			o.put(1,Vector3.ZERO,Vector3(.1*g,.55*g,0))
			o.put(3,Vector3(0,0,.35*g),Vector3(lerpf(.35,-1.62,g),0,-.2),Vector3.ONE*(1.+.7*g)); o.bend[1]=lerpf(-1.35,-.02,g)
			o.put(2,Vector3.ZERO,Vector3(.8*g,0,.3)); o.bend[0]=-1.3
			o.put(4,Vector3.ZERO,Vector3(-.5*g,0,0)); o.put(5,Vector3.ZERO,Vector3(.6*g,0,0))
			o.direct()
			var p=fist(o,14)
			sol(p+Vector3(0,.35,.45+maxf(0.,k-.55)*9.),"tuck","fly",clampf((k-.28)/.2,0.,1.),Vector3.ZERO,.02*float(k>.3 and k<.55))
			look(Vector3(-4.2,.1,1.5),Vector3(0,.35,1.1+maxf(0.,k-.5)*2.),50.,-.16)
			if at(k,.30,fresh):
				hit(p+Vector3(0,.1,.3),0.84,"ff9ad0","final")
				game.audio.voice("pal3",0.)
		3:
			pal(Vector3(.55,-1.75,-2.6),Vector3(.2,0,0)).put(3,Vector3.ZERO,Vector3(-1.6,0,0),Vector3.ONE*1.2)
			sol(Vector3(-.25,.05,-.9+3.3*k*k),"fly","",0.,Vector3(0,0,.5*k),.01)
			look(Vector3(.45,-.25,3.1),Vector3(0,.25,0),52.+8.*k,-.15-.15*k)
			if at(k,.05,fresh): game.audio.voice("hero_go1",0.)
			if randf()<.8: bolt(Vector3(0,.2,-.9+3.3*k*k),Vector3(randf_range(-2,2),randf_range(-1.5,2),-4.),.08,["ffffff","ff9ad0","7ff4ff"][randi()%3])

func fist(o,b): return S.inverse()*(o.transform*o.sk.get_bone_pose_position(b)+o.basis*Basis(o.sk.get_bone_pose_rotation(b))*Vector3(0,-.55,0)-O)

# 4단계: 등을 맞댄 둘이 온 동네 불빛을 모아 함께 민다.
func act4(i,k,fresh):
	board(null)
	match i:
		0:
			var o=pal(Vector3(.36,-1.0,0),Vector3(0,1.25,0))
			arms(o,-.15,-.15,.35,-.35)
			sol(Vector3(-.30,-.28,0),"back","",0.,Vector3(0,-1.25,0))
			var a=-.5+k*.9
			look(Vector3(sin(a)*3.9,-.45+.4*k,cos(a)*3.9),Vector3(0,.30,0),46.,.06)
			if at(k,.1,fresh): game.audio.hit("beat",-3.)
		1:
			var g=ease_(k*2.)
			var o=pal(Vector3(.45,-1.0,0),Vector3(0,.15,0))
			arms(o,-3.0*g,-3.0*g,.25,-.15)
			sol(Vector3(-.45,-.28,0),"back","raise",g)
			orb=O+S*Vector3(0,1.55+.25*k,.1)
			orb_r=.15+.6*k
			look(Vector3(.5-1.*k,-.8,3.6),Vector3(0,.65,0),52.,-.06)
			if at(k,.1,fresh): game.audio.hit("charge",-3.)
		2:
			var g=ease_((k-.35)/.2)
			var o=pal(Vector3(.45,-1.0,.25*g),Vector3(.18*g,-.1,0))
			arms(o,lerpf(-3.0,-1.5,g),lerpf(-3.0,-1.5,g),.12,-.1)
			o.put(4,Vector3.ZERO,Vector3(-.5*g,0,0)); o.put(5,Vector3.ZERO,Vector3(.5*g,0,0))
			sol(Vector3(-.40,-.28,.25*g),"raise","push",g,Vector3.ZERO,.02*float(g>=1.))
			orb=O+S*Vector3(0,1.8,.1).lerp(Vector3(0,.35,1.25),g)
			orb_r=.75+.15*sin(k*50.)
			look(Vector3(-3.1,.0,1.3),Vector3(0,.35,.45),50.,-.14)
			if at(k,.52,fresh):
				hit(Vector3(0,.35,1.3),0.92,"fff0a0","final")
				game.audio.voice("hero_evo",-2.)
		3:
			var o=pal(Vector3(.45,-1.0,-1.6),Vector3(.18,0,0))
			arms(o,-1.5,-1.5,.12,-.1)
			sol(Vector3(-.40,-.28,-1.6),"push","",0.,Vector3.ZERO,.015)
			orb=O+S*Vector3(0,.35+.1*k,-.5+2.*k*k)
			orb_r=.30+.9*k*k
			look(Vector3(0,-.15,3.),Vector3(0,.25,0),50.+12.*k,.1)
			for j in 2: if randf()<.6: bolt(S.inverse()*(orb-O),Vector3(randf_range(-2.5,2.5),randf_range(-1.5,2.),-1.5),.06,["fff0a0","7ff4ff"][j])

func arms(o,l,r,out,elbow):
	o.put(2,Vector3.ZERO,Vector3(l,0,-out)); o.put(3,Vector3.ZERO,Vector3(r,0,out))
	o.bend[0]=elbow; o.bend[1]=elbow
