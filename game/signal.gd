extends RefCounted
# Broken signal fragments orbit each contaminated object. They fall away as it is cleansed.
const Kit=preload("res://kit.gd")
const COLORS={"box":"ff8562","light":"ff425e","phone":"f374ff","kick":"ffda43","vend":"4af8ff","boss":"f55fff"}
static var shared={}
static func install(f,height,radius):
	var id=f.k
	var count=3 if id=="boss" else 1
	f.shards=[]
	for layer in count:
		var tag=id+str(layer)
		if not shared.has(tag):
			var k=Kit.new()
			var tone=COLORS[id]
			k.hard=false
			for s in [-1,1]:
				var base=Vector3(radius*.68*s,height,0)
				match id:
					"phone":
						for j in 3:
							var p=base+Vector3(.11*s*j,-.15,0)
							k.tube(p,p+Vector3.UP*(.13+j*.13),.036,.03,tone,9,5)
					"light":
						for j in 3:
							var p=base+Vector3(0,.23*j,.07)
							k.ball(p,.127,"211738")
							k.ball(p+Vector3.BACK*.058,.093,["ff2953","ffac26","7dffc2"][j],9)
					"vend":
						for j in 4:
							var x=base+Vector3(0,.49-j*.24,0)
							k.box(x,Vector3(.16,.208,.26),"28183d")
							k.box(x+Vector3.BACK*.132,Vector3(.086,.11,.014),tone,9)
					"kick":
						for j in 4:
							var p=base+Vector3(.068*j*s,-.48,.12)
							k.tube(p,p+Vector3(0,.19+j*.079,-.41),.081,.004,tone if j==2 else "282044",9 if j==2 else 0,6)
					_:
						for j in 3:
							var p=base+Vector3(.052*j*s,.23*j,0)
							var end=p+Vector3(.34*s,.28+j*.044,-.35)
							k.tube(p,end,.159,.004,"332449",0,6)
							k.tube(p+Vector3.BACK*.11,end+Vector3.BACK*.043,.039,.003,tone,9,5)
			shared[tag]=k.mesh()
		var shard=MeshInstance3D.new()
		shard.mesh=shared[tag]
		shard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.o.add_child(shard)
		f.shards.append(shard)

static func update(f):
	for i in f.shards.size():
		var q=f.shards[i]
		q.visible=f.dead<=0. and (i==0 or f.hp/f.max>(.20*i+.055))
		if not q.visible: continue
		var pulse=sin(f.t*4.7+i*2.)
		q.position=Vector3(0,.051*pulse+i*.59,0)
		q.rotation=Vector3(.085*pulse,(f.t*(1.+i*.23) if f.k=="boss" else .20*pulse),.13*f.hit)
		q.scale=Vector3.ONE*(1.+.24*f.hit+.16*(1.-f.hp/f.max)+.033*pulse)
	f.o.shade("fracture",Vector2(clampf(1.-f.hp/f.max,0.,1.),f.hit))
