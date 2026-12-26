extends Node3D
# 파트너와 몬스터의 몸. tools/cast가 구운 매끈한 몸에 뼈를 달아 움직인다. 모두 이 게임을 위해 지은 모습이다. 앞은 +z.
const Kit=preload("res://kit.gd")
const Cast=preload("res://cast.gd")
var sk
var body
var rest=[]        # 뼈마다 제자리
var kind=""

func build(kind_):
	kind=kind_
	Cast.open()
	rest=Cast.book[kind].rig.map(func(q): return Vector3(q[0],q[1],q[2]))
	sk=Cast.puppet(kind,rest.map(func(q): return Transform3D(Basis.IDENTITY,q)))
	body=sk.get_meta("body")
	keys=range(body.mesh.get_blend_shape_count()).map(func(i): return String(body.mesh.get_blend_shape_name(i)))
	add_child(sk)
	for i in rest.size(): put(i)
	return self

var held=false      # 애니 박자 사이에는 자세를 그대로 둔다
func put(i,move=Vector3.ZERO,turn=Vector3.ZERO,size=Vector3.ONE):
	if held: return
	sk.set_bone_pose_position(i,rest[i]+move)
	sk.set_bone_pose_rotation(i,Quaternion.from_euler(turn))
	sk.set_bone_pose_scale(i,size)

# 팔꿈치와 무릎: [아래 마디, 윗마디]. 윗마디를 따라가며 bend만큼 더 접힌다.
const JOINT={"pal2":[[11,2],[12,3],[13,4],[14,5]],"pal3":[[13,2],[14,3],[15,4],[16,5]],"pal4":[[16,2],[17,3],[18,4],[19,5]]}
var bend=[0.,0.,0.,0.]
var keys=[]
var act={}
var joy=false        # 반가울 때는 눈이 휘어지게 웃는다
var cell=0

func direct(_cam=null,_id=0):
	var J=JOINT.get(kind,[])
	for i in J.size():
		var c=J[i][0]
		var p=J[i][1]
		var q=sk.get_bone_pose_rotation(p)
		var s=sk.get_bone_pose_scale(p)
		sk.set_bone_pose_position(c,sk.get_bone_pose_position(p)+q*((rest[c]-rest[p])*s))
		sk.set_bone_pose_rotation(c,q*Quaternion(Vector3.RIGHT,bend[i]))
		sk.set_bone_pose_scale(c,s)

func morph(n,v):
	if act.get(n,0.)==v: return
	act[n]=v
	var i=keys.find(n)
	if i>=0: body.set_blend_shape_value(i,v)

# 셀 그림처럼 눈매와 입을 통째로 갈아 끼운다.
func emote(blink,call_,focus):
	if keys.is_empty(): return
	var lid="Lid"
	if blink>.55: lid="Smile" if joy else "Shut"
	elif joy and call_>.3: lid="Smile"
	elif focus>.45 or cell==2: lid="Angry"
	elif cell==3: lid="Wide"
	for n in ["Wide","Angry","Shut","Smile"]: morph(n,1. if n==lid else 0.)
	morph("Lid",0. if lid=="Lid" else 1.)      # 1이면 보통 눈매를 감춘다
	var lip="Growl" if lid=="Angry" and call_>.2 else ("Open" if call_>.33 else "")
	for n in ["Open","Growl"]: morph(n,1. if n==lip else 0.)
	morph("Mouth",0. if lip=="" else 1.)

func shade(n,v):
	if n=="cell": cell=int(v)
	elif n=="gaze":
		morph("LookX",clampf(v.x,-1.,1.))
		morph("LookY",clampf(-v.y,-1.,1.))
	else: Cast.shade(body,n,v)
