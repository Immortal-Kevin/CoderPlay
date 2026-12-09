extends Node3D
const H=0.24
const COLORS=["ffbf33","359bff","42ef87","ff435a","fff26b"]
var bodies={}
var shapes={}
var batches={}
var plate
var camera=Camera3D.new()
var phase=0
var next_id=1
var leaks=0
var flips=0
var cache={}
func material(hex):
	if not cache.has(hex):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.metallic=0.32
		m.roughness=0.38
		cache[hex]=m
	return cache[hex]
func box(pos,size,color,solid=true,moving=false):
	var b=AnimatableBody3D.new() if moving else StaticBody3D.new()
	b.position=pos
	add_child(b)
	if solid:
		var c=CollisionShape3D.new()
		c.shape=BoxShape3D.new()
		c.shape.size=size
		b.add_child(c)
	if color!="":
		var mesh=MeshInstance3D.new()
		mesh.mesh=BoxMesh.new()
		mesh.mesh.size=size
		mesh.material_override=material(color)
		b.add_child(mesh)
	return b
func _ready():
	add_child(camera)
	camera.position=Vector3(0,20,19)
	camera.look_at(Vector3(0,0.9,1.2))
	camera.fov=39
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-32,0)
	sun.light_energy=1.6
	add_child(sun)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=0.64
	camera.environment=env
	box(Vector3(0,-0.55,0),Vector3(16,1.1,14.4),"233951")
	plate=box(Vector3(0,0.65,-4.6),Vector3(16,1.24,9.2),"42607a",true,true)
	box(Vector3(0,11.29,-6.5),Vector3(16,20,0.4),"")
	box(Vector3(0,1.6,-6.5),Vector3(16,0.6,0.4),"233951",false)
	for side in [-1,1]:
		box(Vector3(8.25*side,9,0),Vector3(0.5,26,26),"")
		box(Vector3(8.25*side,0.25,0.4),Vector3(0.5,2.8,14.4),"284663",false)
		box(Vector3(8.25*side,1.69,0.4),Vector3(0.51,0.1,14.4),"75c5d6",false)
		box(Vector3(side*6.8,-0.65,7.7),Vector3(2.4,0.22,1),"ed485d",false)
	box(Vector3(0,-0.65,7.7),Vector3(11.2,0.22,1),"25deac",false)
	for d in [1.0,1.2,2.0]:
		var s=CylinderShape3D.new()
		s.height=H
		s.radius=d/2
		s.margin=0.012
		shapes[d]=s
func seed_board():
	var extra=[]
	for row in 13:
		for col in 16:
			var p=Vector3((col-7.5)*1.0,0.13+(1.27 if row<6 else 0.0),-5.65+row*1.02 if row<6 else 0.56+(row-6)*1.02)
			spawn(p)
			if row!=12 and row!=5: extra.append(p)
	extra.shuffle()
	for i in 100: spawn(extra[i]+Vector3.UP*0.26)
func spawn(p,d=1.0,kind=0,source="initial",id=0):
	var b=RigidBody3D.new()
	var c=CollisionShape3D.new()
	c.shape=shapes[d]
	b.add_child(c)
	b.mass=d*d
	b.position=p
	b.continuous_cd=true
	b.physics_material_override=PhysicsMaterial.new()
	b.physics_material_override.friction=0.52
	if id==0:
		id=next_id
		next_id+=1
	bodies[id]={"b":b,"d":d,"k":kind,"s":source}
	add_child(b)
	return b
func move_plate():
	phase=(phase+1)%150
	plate.position.z=-4.6+1.0-cos(TAU*phase/150.0)
static func center(x):
	return abs(x)<=5.6
func collect():
	var exits=[]
	for id in bodies.keys():
		var item=bodies[id]
		var b=item.b
		var p=b.position
		if abs(p.x)>8.05 or (p.y< -0.5 and p.z<6.9): leaks+=1
		if b.basis.y.y<0: flips+=1
		if p.y< -0.5 and p.z>=6.9:
			exits.append([id,item.k,center(p.x)])
			bodies.erase(id)
			b.queue_free()
	return exits
func batch(key,r,h,color):
	if not batches.has(key):
		var node=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var mesh=CylinderMesh.new()
		mesh.radial_segments=20
		mesh.rings=0
		mesh.top_radius=r
		mesh.bottom_radius=r
		mesh.height=h
		mesh.material=material(color)
		mm.mesh=mesh
		node.multimesh=mm
		add_child(node)
		batches[key]=mm
	return batches[key]
func render():
	var counts={}
	for i in bodies.values():
		var key=i.k+10 if i.d==2.0 else i.k
		var n=counts.get(key,0)
		var t=i.b.transform
		for j in 2:
			var mm=batch(key*2+j,i.d*(0.5 if j==0 else 0.387),H+j*0.012,COLORS[i.k] if j==0 else ("d48016" if i.k==0 else "312d51"))
			if n>=mm.instance_count:
				mm.instance_count=8192
			mm.set_instance_transform(n,t)
		counts[key]=n+1
	for k in batches: batches[k].visible_instance_count=counts.get(k>>1,0)

