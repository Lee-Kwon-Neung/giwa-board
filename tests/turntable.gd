extends Node3D
# Use only in a disposable copy as the main scene. Each cell is an independent 3D pose.
const Doll=preload("res://doll.gd")
const Hero=preload("res://hero.gd")
const Beast=preload("res://beast.gd")
var row
var plate=0
func _ready():
	RenderingServer.set_default_clear_color(Color("f5ead6"))
	var cam=Camera3D.new()
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=4.
	cam.position=Vector3(0,0,8)
	cam.current=true
	draw_plate()
func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_RIGHT:
		plate=(plate+1)%5
		draw_plate()
func draw_plate():
	if row: row.queue_free()
	row=Node3D.new()
	add_child(row)
	for i in 16:
		var a=TAU*i/16.
		var rig=Doll.new() if plate==0 else Beast.new()
		row.add_child(rig)
		var s=[.486,.735,.48,.265,.259][plate]
		rig.position=Vector3(i%4-1.5,1.5-floorf(i/4.)-.404,0.)
		rig.scale=Vector3.ONE*s
		rig.rotation.y=a-PI*.5 if plate==0 else a
		var eye=rig.position+Vector3.BACK*20.
		if plate==0:
			rig.dress(Hero.LOOK,true,false)
			rig.apply(Doll.fit(Doll.clip("idle",.2),false,Doll.LEG))
			rig.face(eye,0,0,Vector2.ZERO)
		else:
			rig.build("pal%d"%plate)
			rig.emote(0.,.34 if plate==1 else .12,.63 if plate>1 else .0)
			rig.direct(eye,plate)
	print("Turntable ",plate)
