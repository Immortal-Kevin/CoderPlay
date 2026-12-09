extends Node3D
var plate=AnimatableBody3D.new()
var coin=RigidBody3D.new()
var tick=0
func attach(body,shape,pos):
	var c=CollisionShape3D.new()
	c.shape=shape
	body.add_child(c)
	body.position=pos
	add_child(body)
	var m=MeshInstance3D.new()
	m.mesh=shape.get_debug_mesh()
	body.add_child(m)
func _ready():
	var cam=Camera3D.new()
	add_child(cam)
	cam.position=Vector3(0,5,6)
	cam.look_at(Vector3.ZERO)
	var floor_shape=BoxShape3D.new()
	floor_shape.size=Vector3(10,1,10)
	attach(StaticBody3D.new(),floor_shape,Vector3(0,-0.5,0))
	var box=BoxShape3D.new()
	box.size=Vector3(6,1,1)
	attach(plate,box,Vector3(0,0.51,-2))
	var cylinder=CylinderShape3D.new()
	cylinder.height=0.18
	cylinder.radius=0.5
	attach(coin,cylinder,Vector3(0,1,0))
func _physics_process(_dt):
	tick+=1
	plate.position.z=-2+min(tick,100)*0.025
	if tick==130:
		print("P0 ",Engine.get_version_info().string," GPU ",RenderingServer.get_video_adapter_name()," position ",coin.position," fps ",Engine.get_frames_per_second())
		get_tree().quit(0 if coin.position.z>1 and coin.position.y>0 else 1)
