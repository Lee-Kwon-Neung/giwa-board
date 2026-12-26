extends RefCounted
# Channels: anticipation or lean, shoulder lift, twist, extension.
# Blend targets are deltas on top of the original skate and combat rigs.
const IDLE=[
	Vector4(.07,.1,.1,.08),Vector4(-.05,.21,-.2,.1),Vector4(.18,-.1,.14,.06),Vector4(.04,.25,.18,.19),
	Vector4(.2,.19,-.12,-.12),Vector4(-.12,.08,.27,.2),Vector4(.02,-.14,-.29,.11),Vector4(.11,.27,.04,.23)]
const RUN=[
	Vector4(.03,.02,.04,.06),Vector4(.04,.08,.13,.10),Vector4(.065,.04,.14,-.05),Vector4(.12,.01,-.04,-.08),
	Vector4(.12,-.01,.08,-.14),Vector4(.13,.085,.19,-.13),Vector4(.14,.1,-.18,-.21),Vector4(.15,-.09,-.11,-.12),
	Vector4(.16,-.12,.04,-.18),Vector4(.21,-.09,.18,-.23),Vector4(.26,-.06,-.14,-.25),Vector4(.32,-.13,.21,-.3)]
const BOARD=[
	Vector4(.32,.15,.26,-.15),Vector4(.25,.25,-.31,.2),Vector4(.18,-.09,.56,.2),Vector4(.32,.36,-.55,.35),
	Vector4(.11,.35,.27,-.27),Vector4(.13,.23,-.16,-.35),Vector4(-.08,.25,.09,.39),Vector4(.48,.38,.2,-.17),Vector4(.23,.22,-.42,.33),
	Vector4(.11,.05,.25,.2),Vector4(.2,.19,-.37,.13),Vector4(.21,.16,.31,-.26),Vector4(-.11,.21,-.3,.29),Vector4(.23,.14,.19,.35),Vector4(-.12,.27,-.27,.21)]
# Per stage: rake, drive, uppercut, sweep, stagger.
const IMPACT=[
	Vector4(-.14,.24,.32,.19),Vector4(.31,.16,-.16,.23),Vector4(-.36,.36,-.28,.14),Vector4(.19,.14,.47,.22),Vector4(-.33,-.23,.41,-.25),
	Vector4(.23,.34,.27,.38),Vector4(.42,.09,.0,.41),Vector4(-.39,.38,-.26,.21),Vector4(.16,.19,-.6,.23),Vector4(-.43,.2,-.23,-.26),
	Vector4(.26,.23,-.55,.19),Vector4(.35,-.08,.33,.31),Vector4(-.48,.48,.12,.23),Vector4(.22,.16,.78,.2),Vector4(-.29,-.21,.24,-.12),
	Vector4(.07,.31,.4,.31),Vector4(.39,.18,-.3,.53),Vector4(-.28,.49,-.26,.35),Vector4(-.08,.28,-.7,.31),Vector4(-.21,.34,-.21,-.21)]
const BOND={
	"pet":[Vector4(.22,.04,.12,.08),Vector4(.29,-.14,-.27,.04),Vector4(-.21,.12,.27,.12)],
	"snack":[Vector4(.04,.06,-.15,.11),Vector4(.33,-.06,.13,.16),Vector4(-.18,.16,-.21,.01)],
	"hug":[Vector4(-.15,.04,.07,.15),Vector4(.1,.08,.27,.1),Vector4(-.06,.11,-.21,.04)],
	"five":[Vector4(.24,-.19,-.13,-.1),Vector4(-.26,.31,.24,.18),Vector4(.17,-.12,-.13,-.1)],
	"perch":[Vector4(-.11,.04,-.23,0),Vector4(.06,.02,.09,.02),Vector4(.13,-.03,-.3,0)]}
const REVEAL=[
	Vector4(.2,-.08,.13,0),Vector4(-.34,.21,-.17,.22),Vector4(-.15,.13,.31,.12),Vector4(.19,-.03,-.2,0),
	Vector4(.22,-.1,.29,.05),Vector4(-.18,.28,-.34,.13),Vector4(.39,-.08,.19,.14),Vector4(-.09,.03,-.33,.03),
	Vector4(.18,.02,-.18,.09),Vector4(-.13,.19,-.28,.21),Vector4(-.24,.17,.3,.11),Vector4(-.12,.04,.16,0)]
# Eyes, mouth, head roll, bob. The last two channels belong to the pose.
const FACE=[
	Vector4(0,0,.05,.01),Vector4(7,7,-.09,.02),Vector4(3,3,.12,.01),Vector4(9,2,-.06,.04),
	Vector4(8,8,.03,-.02),Vector4(0,7,.11,-.01),Vector4(3,0,-.12,.02),Vector4(7,9,.19,.03),
	Vector4(10,8,.06,-.02),Vector4(0,2,-.08,.01),Vector4(9,5,-.09,.05),Vector4(3,7,.18,.01),
	Vector4(7,0,.14,-.01),Vector4(0,9,-.12,.01),Vector4(8,0,.07,-.02),Vector4(0,3,.09,.01),
	Vector4(4,8,-.16,.02),Vector4(9,1,.14,.03),Vector4(7,3,-.2,.02),Vector4(3,9,.11,-.01)]
static func sample(keys,t):
	var s=clampf(t,0.,1.)*(keys.size()-1)
	var a=int(s)
	return keys[a].lerp(keys[mini(a+1,keys.size()-1)],smoothstep(0.,1.,s-a))
static func ride(r,t,rest,front):
	if rest>.4 or front:
		return IDLE[int(t/2.)%8]*sin(fmod(t,2.)*PI*.5)
	if r.spin>0.: return BOARD[clampi(r.trick,0,8)]*sin(PI*r.spin)
	if r.state=="rail": return BOARD[9+clampi(int(r.grind_kind),0,4)]
	if r.manual>0.: return BOARD[14]
	return sample(RUN,r.v.length()/24.)
