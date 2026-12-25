extends Node3D
# 보드 타는 사람의 움직임. 땅, 비탈, 벽, 지붕을 모두 같은 방법으로 탄다: 발밑 면의 방향 n을 따라 붙는다.
const G=24.
var TOP=18.
const FAST=30.
var JUMP=9.6
var sky=false      # 온누리깨비와 함께면 하늘을 달린다
var COST=22.       # 질주에 쓰는 기운
var fall=1.        # 떨어지는 빠르기
var perfect=false  # 내리기 직전에 딱 맞춰 눌렀다
var town
var space
var pos=Vector3(0,0,34)
var v=Vector3.ZERO
var n=Vector3.UP
var up=Vector3.UP          # 부드럽게 따라가는 몸의 위쪽
var ahead=Vector3.FORWARD  # 보드 앞
var state="air"            # ground, air, rail
var wish=Vector3.ZERO
var hold=false             # 뛰기 단추를 누르고 있는지
var want=0.                # 뛰기 단추를 누른 뒤 남은 여유
var coyote=0.
var twice=true             # 공중 도약이 남았는지
var wall=0.
var free=0.                # 벽에서 떨어진 직후에는 다시 붙지 않는다
var cool=0.
var line=null
var where=0.
var dir=1.
var pace=0.
var boost=0.
var spin=0.
var spins=0
var jumps=0
var slide=0.
var spirit=60.
var airtime=0.
var safe=Vector3(0,0,34)
var safe_t=0.
var squash=0.
var lean=0.
var walls_run=0.
var roof_t=0.
var told_wall=false
var told_roof=false
var on_roof=false
var push=0.                # 발로 미는 동작의 어디쯤인지 0~1
var pushing=0.             # 지금 밀고 있는 정도
var kicked=false
var stun=0.
var run_no=0               # 난간을 탈 때마다 자세를 바꾼다
var flow=0.                # 묘기를 이을수록 붙는 속도
var next_flip=false        # 도는 중에 누르면 이어서 돈다
var combo_road=null        # 파트너가 깔아 준 번개 길
const SKY=["네온 노선","번개 길"]
signal did(what,data)
# 보드 묘기 [이름, 점수, 옆으로 도는 수, 납작하게 도는 수, 종류(0 돌리기 1 잡기 2 공중제비 3 몸 돌리기), 빠르기, 잡는 손과 자리]
const TRICKS=[["킥플립",90,1.,0.,0,2.0],["팝 샤빗",80,0.,.5,0,2.2],["힐플립",90,-1.,0.,0,2.0],["360 플립",140,1.,1.,0,1.75],
	["인디 그랩",110,0.,0.,1,1.5],["멜론 그랩",110,0.,0.,1,1.5],["노즈 그랩",120,0.,0.,1,1.5],["번개돌기",150,0.,0.,3,1.45],["백플립",180,0.,0.,2,1.4]]
const GRINDS=["피프티","파이브오","노즈 그라인드","보드슬라이드","크룩드"]
var trick=0
var grind_kind=0
var manual=0.              # 뒷바퀴로만 달리는 남은 시간
var stall=0.               # 벽 끝에서 한 손 짚고 멈춘 시간
var bail=0.                # 넘어진 남은 시간
var bail_kind=0            # 0 구르기 1 엉덩방아 2 달려 나가기
var bail_cool=0.
var push_n=0
var glide=0.
const BAIL=[1.25,1.35,1.05]

func wipe(kind):
	bail_kind=kind
	bail=BAIL[kind]
	bail_cool=9.
	v*=[.62,.35,.75][kind]
	spin=0.
	boost=0.
	manual=0.
	next_flip=false
	end_all()
	did.emit("bail",kind)

func end_all():
	push=0.
	pushing=0.
	kicked=false
	push_n=0

# 누르는 방향과 뜬 높이로 묘기를 고른다.
func choose():
	var right=ahead.cross(up)
	var f=wish.dot(ahead)
	var s=wish.dot(right)
	var high=v.y>4.6 or sky or airtime>.1 and v.y>3.
	if wish.length()<.3: return 0 if not high else [0,4,6][spins%3]
	if absf(s)>absf(f)*1.1: return (2 if s>0. else 1) if not high else (7 if spins%2 else [5,4][int(s>0.)])
	if f<0.: return 3 if not high else 8
	return [0,3,1,2][spins%4] if not high else [4,8,5,7,6][spins%5]

# 몬스터에게 부딪혀 튕겨 난다.
func knock(d):
	v=Vector3(d.x,0,d.z).normalized()*8.5+Vector3.UP*6.
	state="air"
	on_roof=false
	boost=0.
	spin=0.
	stun=.55
	cool=.4
	free=.3
	spirit=maxf(0.,spirit-18.)
	did.emit("hurt",0)

# 밟고 튀어 오른다.
func bounce(up_=11.):
	v.y=up_
	state="air"
	twice=true
	cool=.15
	free=.1
	squash=-.7

func ray(a,b):
	var q=PhysicsRayQueryParameters3D.create(a,b)
	q.hit_back_faces=false
	var r=space.intersect_ray(q)
	return r if r.size() else null

# 방향을 부드럽게 돌린다. 정반대일 때는 바로 돌아선다.
func toward(a,b,k):
	var q=a.lerp(b,k)
	return q.normalized() if q.length()>.05 else b

func on_wall(): return state=="ground" and n.y<.45

func tick(dt):
	want-=dt
	free-=dt
	cool-=dt
	boost-=dt
	coyote-=dt
	stun-=dt
	glide-=dt
	bail_cool-=dt
	if bail>0.:
		bail=maxf(0.,bail-dt)
		wish=Vector3.ZERO
		want=0.
		if state=="ground": v*=exp(-dt*1.1)
		else: bail=maxf(bail,.5)
	slide=maxf(0.,slide-dt*3.)
	if stun>0.: wish*=.15
	squash=move_toward(squash,0.,dt*3.)
	if spin>0.:
		spin=maxf(0.,spin-dt*TRICKS[trick][5])
		if spin<=0. and next_flip:
			next_flip=false
			if state!="ground": flip()
	match state:
		"ground": ground(dt)
		"air": air(dt)
		"rail": grind(dt)
	var flat=v-up*v.dot(up)
	if flat.length()>.6: ahead=toward(ahead,flat.normalized(),1.-exp(-dt*14.))
	var goal=n if state=="ground" else Vector3.UP
	up=toward(up,goal,1.-exp(-dt*(16. if state=="ground" else 5.)))
	ahead=(ahead-up*ahead.dot(up))
	ahead=ahead.normalized() if ahead.length()>.05 else up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.FORWARD).normalized()
	spirit=minf(100.,spirit+dt*2.5)
	# 마을 밖으로 나가려 하면 바람이 안으로 민다.
	var ox=maxf(0.,absf(pos.x)-46.6)
	var oz=maxf(0.,maxf(pos.z-70.6,-80.6-pos.z))
	if ox+oz>0.:
		var push=Vector3(-signf(pos.x) if ox>0. else 0.,0,-signf(pos.z) if oz>0. else 0.)
		if state=="rail" and ox+oz<.8: pass
		else:
			if state!="air":
				leave()
				v.y=maxf(v.y,3.)
			free=.4
			cool=.2
			for i in [0,2]:
				if push[i]!=0.: v[i]=lerpf(v[i],push[i]*9.,1.-exp(-dt*9.))
	if pos.y<-4.6 or ox+oz>7.: rescue()

func rescue():
	pos=safe+Vector3(0,1.5,0)
	v=Vector3.ZERO
	n=Vector3.UP
	up=n
	state="air"
	did.emit("back",0)

func ground(dt):
	coyote=.12
	twice=true
	airtime=0.
	var steep=n.y<.45
	var sp=v.length()
	# 면을 따라 흐르는 중력. 벽에서는 전기 기운으로 덜 미끄러진다.
	var g=Vector3.DOWN*G
	g-=n*g.dot(n)
	v+=g*dt*(.5 if steep else .85)
	sp=v.length()
	var cap=FAST if boost>0. else TOP+flow
	lean=lerpf(lean,0.,1.-exp(-dt*6.))
	if wish.length()>.1:
		var d=(Quaternion(Vector3.UP,n)*wish if n.y>-.95 else wish)
		d=(d-n*d.dot(n)).normalized()
		var f=v/sp if sp>.6 else d
		var c=f.dot(d)
		if c<-.5 and sp>4.:
			v*=exp(-dt*2.8)
			slide=1.
		else:
			var a=f.signed_angle_to(d,n)
			var m=lerpf(7.5,2.9,clampf(sp/TOP,0.,1.))*dt
			var turn=clampf(a,-m,m)
			lean=lerpf(lean,clampf(a,-1.,1.),1.-exp(-dt*8.))
			f=f.rotated(n,turn)
			v=f*sp
			var hard_=boost>0.
			# 굽은 면을 내려올 때 무릎으로 눌러 속도를 얻는다.
			if n.y<.96 and n.y>.25 and v.y<-1. and sp<cap: v+=f*5.*dt
			if sp<cap: v+=f*(34. if hard_ else 8.)*wish.length()*dt*(.75 if steep else 1.)
			# 발로 땅을 찰 때마다 한 번씩 훅 나간다.
			if not hard_ and not steep and sp<TOP*.94 and glide<=0. and manual<=0.:
				pushing=minf(1.,pushing+dt*6.)
				push+=dt*lerpf(1.5,2.1,sp/TOP)
				if push>=1.:
					push-=1.
					kicked=false
					push_n+=1
					if push_n>=3 and sp>TOP*.62:
						# 세 번 차고 나면 한숨 미끄러진다.
						push_n=0
						push=0.
						pushing=0.
						glide=1.1
				if push>.24 and not kicked:
					kicked=true
					v+=f*minf(3.6,TOP-sp)*wish.length()
					did.emit("push",0)
			elif push>0. and pushing>0.: end_push(dt)
		v*=exp(-dt*.1)
	else:
		v*=exp(-dt*.42)
		end_push(dt)
	sp=v.length()
	if sp>cap: v*=exp(-dt*.7)
	if manual>0.:
		manual-=dt
		if wish.length()>.35 or steep or sp<3.5: manual=0.
	if want>0.: return jump()
	move(dt)
	if state!="ground": return
	if n.y<.45:
		wall+=dt
		walls_run+=v.length()*dt
		if wall>.25 and not told_wall:
			told_wall=true
			did.emit("trick",["벽타기",120])
		if n.y<.3 and n.y>-.35 and v.length()<2.6 and wall>.3 and stall<=0.:
			stall=.6
			did.emit("trick",["핸드플랜트",130])
		if wall>2.6 or v.length()<2.6 or n.y<-.35:
			v+=n*3.2
			leave()
			free=.35
	else:
		if n.y>.8:
			wall=0.
			told_wall=false
		safe_t+=dt
		if safe_t>.5 and n.y>.97 and v.length()>.2:
			safe_t=0.
			safe=pos
	if on_roof:
		roof_t+=dt
		if roof_t>.3 and not told_roof:
			told_roof=true
			did.emit("trick",["옥상 질주",100])
	else:
		roof_t=0.
		told_roof=false


func end_push(dt):
	# 하던 발차기는 마치고 선다.
	if pushing<=0.: return
	push+=dt*2.2
	if push>=1.:
		push=0.
		pushing=0.
		kicked=false

func leave():
	pushing=0.
	push=0.
	kicked=false
	manual=0.
	state="air"
	on_roof=false
	coyote=0.

func move(dt):
	var sp=v.length()
	if sp<.05:
		var h=ray(pos+n*.6,pos-n*.4)
		if h==null: leave()
		return
	var f=v/sp
	var step=sp*dt
	var a=pos+n*.42
	var hit=ray(a,a+f*(step+.42))
	if hit!=null and hit.normal.dot(f)<-.05 and hit.normal.dot(n)<.985:
		var m=hit.normal
		# 낮은 턱은 그냥 올라선다.
		var over=pos+f*(step+.55)
		var h=ray(over+n*1.15,over-n*.1)
		var hi=h!=null and (h.position-pos).dot(n)<.62 and h.normal.dot(n)>.75
		if hi and (h.position-pos).dot(n)>.03 and m.dot(n)<.5:
			pos=h.position
			n=h.normal
			v=(v-n*v.dot(n)).normalized()*sp*.97
			squash=.35
			return
		if m.y>-.3 and sp>3. and m.dot(n)>-.9:
			var into=-f.dot(m)
			v=Quaternion(n,m)*v
			v=(v-m*v.dot(m)).normalized()*sp*lerpf(1.,.9,clampf(into,0.,1.))
			pos=hit.position
			n=m
			squash=.3
			if m.y<.45:
				wall=0.
				# 벽을 만나면 기운을 받아 조금 더 솟는다.
				if v.y>0.: v+=Vector3.UP*1.6
			return
		v-=m*minf(0.,v.dot(m))*1.25
		pos+=m*.05
		if n.y<.45:
			v+=n*4.
			leave()
			free=.3
		return
	pos+=v*dt
	var h=ray(pos+n*.7,pos-n*(.34+sp*.008))
	if h!=null and h.normal.dot(n)>.25:
		var fall=(pos-h.position).dot(n)
		# 점프대 끝처럼 갑자기 꺾여 내려가면 날아오른다.
		if fall>.16 and sp>7. and h.normal.dot(n)<.97 and f.dot(h.normal)>.06: return fly()
		pos=h.position
		n=h.normal
		on_roof=h.collider==town.roofs
		v=(v-n*v.dot(n)).normalized()*sp
		return
	# 벽 꼭대기를 넘어 위로 올라선다.
	if n.y<.45 and v.y>.5:
		var o=pos+Vector3.UP*.75-n*.5
		var t=ray(o,o+Vector3.DOWN*1.5)
		if t!=null and t.normal.y>.6:
			var side=v-Vector3.UP*v.y
			v=side-Vector3(n.x,0,n.z).normalized()*maxf(4.,sp*.62)
			pos=t.position
			n=t.normal
			v=(v-n*v.dot(n))
			squash=.5
			did.emit("trick",["담 넘기",60])
			return
	fly()

func fly():
	if n.y<.45: v+=n*.8
	leave()
	free=.12

func jump():
	want=0.
	var off=n
	v+=(off*.8+Vector3.UP*.7)*JUMP if n.y<.45 else (off*.45+Vector3.UP*.6)*JUMP
	jumps+=1
	did.emit("jump",n.y<.45)
	if n.y<.45: did.emit("trick",["벽차기",80])
	pos+=n*.08
	leave()
	free=.28 if n.y<.45 else .1
	cool=.16
	squash=-.6

func flip():
	if bail>0. or stall>0.: return
	# 공중에서는 묘기, 땅에서는 질주
	if state=="air" or state=="rail":
		if spin>.05: next_flip=true
		if spin<=0.05:
			spin=1.
			trick=choose() if state=="air" else 0
			spins+=1
			spirit=minf(100.,spirit+6.)
			did.emit("trick",[TRICKS[trick][0],TRICKS[trick][1]])
			did.emit("flip",0)
	elif spirit>=COST:
		spirit-=COST
		boost=1.25
		var f=v.normalized() if v.length()>1. else ahead
		v=f*maxf(v.length()+9.,24.)
		did.emit("boost",0)
	else: did.emit("empty",0)

func air(dt):
	airtime+=dt
	n=Vector3.UP
	if stall>0.:
		stall-=dt
		if want<=0.: return
		stall=0.
	if want>0.:
		if coyote>0. and v.y<2.:
			v.y=maxf(v.y,0.)+JUMP
			want=0.
			coyote=0.
			did.emit("jump",false)
		elif twice and airtime>.08:
			twice=false
			want=0.
			v.y=maxf(v.y*.4,0.)+JUMP*1.08
			if wish.length()>.1: v+=wish*2.5
			squash=-.7
			did.emit("twice",0)
	if sky:
		# 빛의 길 위: 누르고 있으면 오르고, 놓으면 미끄러지듯 내려온다.
		v.y=lerpf(v.y,8.5 if hold and pos.y<42. else -3.2,1.-exp(-dt*3.2))
		if wish.length()>.1:
			var h_=Vector3(v.x,0,v.z)
			h_=h_.lerp(wish*24.,1.-exp(-dt*1.9))
			v=Vector3(h_.x,v.y,h_.z)
	else: v.y-=G*dt*(.66 if hold and v.y>0. else 1.)*(.80 if absf(v.y)<1.8 and airtime>.15 else 1.)*(fall if v.y<0. else 1.)
	v.y=maxf(v.y,-30.)
	var h=Vector3(v.x,0,v.z)
	if wish.length()>.1:
		var s=h.length()
		h+=wish*13.*dt
		if h.length()>maxf(s,9.): h=h.normalized()*maxf(s,9.)
		v=Vector3(h.x,v.y,h.z)
	if cool<=0. and not (sky and hold) and catch(): return
	var d=v*dt
	var a=pos+Vector3.UP*.4
	var hit=ray(a,a+d+d.normalized()*.32)
	if hit!=null and free<=0. or hit!=null and hit.normal.y>.5 and v.y<=0.:
		var m=hit.normal
		if m.y>.35: return land(hit)
		var tang=v-m*v.dot(m)
		if m.y>-.2 and Vector2(v.x,v.z).length()>2.5 and v.dot(m)<-.4:
			# 벽에 붙는다.
			var s=v.length()
			v=tang
			v.y=maxf(v.y,-1.)+2.4
			if v.length()<s*.75: v=v.normalized()*s*.75
			pos=hit.position
			n=m
			state="ground"
			wall=0.
			told_wall=false
			did.emit("land",.4)
			return
		v=tang+m*1.
		pos+=m*.06
		d=v*dt
	pos+=d
	if v.y<=0.:
		var t=ray(pos+Vector3.UP*.55,pos-Vector3.UP*.06)
		if t!=null and t.normal.y>.3: land(t)

func land(h):
	var hard=-v.dot(h.normal)
	n=h.normal
	pos=h.position
	var s=v.length()
	v-=n*v.dot(n)
	# 비탈에 떨어지면 떨어지던 힘이 앞으로 가는 힘이 된다.
	if n.y<.97 and v.length()>.5: v=v.normalized()*lerpf(v.length(),s,.45)
	state="ground"
	on_roof=h.collider==town.roofs
	wall=0.
	squash=clampf(hard/14.,.25,1.)
	next_flip=false
	if spin>.62 and hard>8. and airtime>.5 and not perfect and bail_cool<=0. and n.y>.9: return wipe(0 if v.length()>9. else (1 if v.length()<5. else 2))
	if spin<=.05 and wish.length()<.1 and n.y>.97 and v.length()>6. and bail<=0. and not perfect:
		manual=2.4
		did.emit("trick",["매뉴얼",60])
	if spin>.05:
		# 덜 돈 채로 내려도 끊기지 않고 흘려 낸다.
		spin=minf(spin,.25)
		if v.length()>1.: v=v.normalized()*minf(v.length()+2.,FAST)
		did.emit("trick",["흘려 착지",70])
	did.emit("land",clampf(hard/16.,.1,1.))

func nearest(r,p):
	var best=1e9
	var s=0.
	var pts=r.pts
	for i in pts.size()-1:
		var q=Geometry3D.get_closest_point_to_segment(p,pts[i],pts[i+1])
		var d=q.distance_squared_to(p)
		if d<best:
			best=d
			s=r.run[i]+q.distance_to(pts[i])
	return [sqrt(best),s]

func spot(r,s):
	var i=0
	while i<r.run.size()-2 and r.run[i+1]<s: i+=1
	var l=r.run[i+1]-r.run[i]
	return [r.pts[i].lerp(r.pts[i+1],clampf((s-r.run[i])/maxf(l,.001),0.,1.)),(r.pts[i+1]-r.pts[i]).normalized()]

func catch():
	for r in town.rails:
		if v.y>=4.5 and not r.kind in SKY: continue
		if not r.box.has_point(pos): continue
		var q=nearest(r,pos+Vector3(0,.1,0))
		if q[0]>(1.7 if r.kind in SKY else (1.15 if v.y<0. else .8)): continue
		var s=spot(r,q[1])
		if s[0].y>pos.y+(1.6 if r.kind in SKY else .75): continue
		var flat=Vector3(v.x,0,v.z)
		var along=v.dot(s[1])
		# 처마와 턱은 나란히 갈 때만 탄다. 그래야 지붕에 그냥 내릴 수 있다.
		if r.kind in ["턱","스케이트장 턱","옥상 난간","차 지붕","고가 난간"] and absf(along)<flat.length()*.72: continue
		if flat.length()<1.5: along=ahead.dot(s[1])
		var len_=r.run[-1]
		dir=1. if along>=0. else -1.
		if (len_-q[1] if dir>0 else q[1])<.8: continue
		line=r
		where=q[1]
		pace=maxf(7.,maxf(absf(along),flat.length()*.85))
		state="rail"
		n=Vector3.UP
		twice=true
		wall=0.
		airtime=0.
		squash=.5
		told_wall=false
		run_no+=1
		# 들어온 각도와 기운 쪽으로 타는 자세가 정해진다.
		grind_kind=0
		if not r.kind in SKY:
			var a_=absf(along)/maxf(.1,flat.length())
			if r.kind=="전깃줄": grind_kind=[0,1,2][run_no%3]
			elif a_<.86: grind_kind=3
			elif absf(lean)>.25: grind_kind=4
			else: grind_kind=[1,3,2,0,4][run_no%5]
		did.emit("rail",r.kind)
		return true
	return false

func grind(dt):
	var s=spot(line,where)
	var t=s[1]*dir
	pace+=-t.y*G*.55*dt
	if wish.length()>.1 and wish.dot(t)>.2: pace=minf(maxf(pace,15.),pace+8.*dt)
	pace=clampf(pace,6.5,FAST)
	if boost>0.: pace=maxf(pace,24.)
	if line.kind in SKY: pace=clampf(pace,16.,22.)
	where+=pace*dir*dt
	v=t*pace
	if want>0.:
		want=0.
		pos=s[0]+Vector3(0,.1,0)
		v=t*pace+wish*2.6
		v.y=maxf(v.y*.5,0.)+JUMP
		state="air"
		cool=.35
		coyote=0.
		squash=-.6
		did.emit("jump",false)
		return
	if where<=0. or where>=line.run[-1]:
		pos=line.pts[0 if where<=0. else -1]+Vector3(0,.12,0)
		v=t*pace+Vector3.UP*2.4
		state="air"
		cool=.4
		return
	s=spot(line,where)
	pos=pos.lerp(s[0]+Vector3(0,.04,0),1.-exp(-dt*26.)) if pos.distance_to(s[0])>.3 else s[0]+Vector3(0,.04,0)
	did.emit("grind",pace*dt)

# 만들어진 길에 바로 올라탄다.
func mount(r):
	line=r
	grind_kind=0
	where=.4
	dir=1.
	pace=maxf(16.,v.length())
	state="rail"
	n=Vector3.UP
	twice=true
	wall=0.
	airtime=0.
	squash=.4
	run_no+=1
	did.emit("rail",r.kind)

func pad(force):
	state="air"
	v.y=force
	v.x*=.8
	v.z*=.8
	twice=true
	cool=.5
	free=.4
	airtime=0.
	want=0.
	squash=-1.
	did.emit("pad",0)
