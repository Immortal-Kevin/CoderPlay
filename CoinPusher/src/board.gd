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
		mm.mesh=stamp(int(key/3),r/0.387) if key%3==2 else mesh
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
		for j in 3:
			var mm=batch(key*3+j,i.d*(0.5 if j==0 else 0.387),H+j*0.012,COLORS[i.k] if j==0 else ("d48016" if i.k==0 else "312d51"))
			if n>=mm.instance_count:
				mm.instance_count=8192
			mm.set_instance_transform(n,t)
		counts[key]=n+1
	for k in batches: batches[k].visible_instance_count=counts.get(int(k/3),0)

const CAP=1600
func shrink():
	for item in bodies.values():
		if item.d==2.0:
			item.b.get_child(0).shape=shapes[1.0]
			item.b.mass=1.0
			item.b.sleeping=false
			item.d=1.0
func ceiling(x,z,r,base):
	var y=base
	for item in bodies.values():
		var b=item.b
		var p=b.position
		if Vector2(x-p.x,z-p.z).length()>r+item.d*0.5+0.15: continue
		var a=absf(b.basis.y.y)
		y=maxf(y,p.y+0.12*a+0.5*item.d*sqrt(maxf(0,1-a*a))+0.22)
	return y
static func hexagon(n):
	var r=1 if n<=50 else (2 if n<=150 else (3 if n<=350 else 4))
	var layer=[Vector3.ZERO]
	for ring in range(1,r+1):
		for j in ring:
			for side in [0,3,1,4,2,5]:
				var a=Vector3.RIGHT.rotated(Vector3.UP,side*PI/3)
				var b=Vector3.RIGHT.rotated(Vector3.UP,(side+1)*PI/3)
				layer.append((a*(ring-j)+b*j)*1.015)
	var result=[]
	for i in n: result.append(layer[i%layer.size()]+Vector3.UP*(i/layer.size())*0.26)
	return result
func reward(q):
	if bodies.size()+q[1]>CAP: return false
	if q[0]>0:
		var y=ceiling(0,-4.9,0.6,3.4)
		if y>14: return false
		spawn(Vector3(0,y,-4.9),1.2,q[0],"special")
	else:
		var y=ceiling(0,0,4.7,3.5)
		if y>14: return false
		for offset in hexagon(q[1]):
			spawn(Vector3(0,y,0)+offset,1.0,0,"jackpot" if q[2] else "tower")
	return true
func drop(x,d,n,i):
	if bodies.size()+n>CAP: return false
	var px=x*(7.95-d/2)
	var y=ceiling(px,-4.9,d/2,3.4)
	if y+(n-1)*0.29>8: return false
	for j in n: spawn(Vector3(px,y+j*0.29,-4.9),d,0,"manual" if i==0 else "auto")
	return true

func stamp(k,d):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patterns=[["010","110","010","010","111"],["111","001","111","100","111"],["00100","01110","11111","00100","00100"],["00100","11111","01110","11011","10001"],["01110","11011","10001","11011","01110"]]
	var pattern=patterns[k%10]
	for y in 5:
		for x in pattern[y].length():
			if pattern[y][x]=="0": continue
			for side in [-1,1]:
				for v in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					st.set_normal(Vector3.UP*side)
					st.add_vertex(Vector3((x+v.x-pattern[y].length()*0.5)*0.085*d,0.129*side,(y+v.y-2.5)*0.085*d*side))
	st.set_material(material("ffd975" if k%10==0 else COLORS[k%10]))
	return st.commit()
