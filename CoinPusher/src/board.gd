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
# X is lateral. Positive Z points toward the collection lip.
const BACK=-6.3
const LIP=7.2
const HALF=8.0
const RETURN_HALF=5.6
const LOSS=(HALF-RETURN_HALF)/2.0
const MOUTH=RETURN_HALF+LOSS
const BUMP_Z=-4.55
const BUMP_TIP=1.65
# Leave the rear wall clear even for a two-diameter giant.
const DROP_Z=BACK+1.08
const RAMP_BACK=2.80
const RAMP_FRONT=1.48
static func ramp_height(z):
	return lerpf(RAMP_BACK,RAMP_FRONT,(z-BACK)/(BUMP_Z-BACK))
const SHOULDER=1.65
const SETBACK=1.35
const SLOPE=LOSS/(LIP-BACK)
static func width_at(z):
	return HALF-clampf(z-BACK,0.0,LIP-BACK)*SLOPE
static func limit(d):
	return width_at(DROP_Z)-d*0.5-0.06
static func rear(x):
	return lerpf(BUMP_Z,BACK,clampf((absf(x)-BUMP_TIP)/(RETURN_HALF-BUMP_TIP),0,1))
static func nose(x):
	return -SETBACK*clampf((absf(x)-SHOULDER)/(HALF-SHOULDER),0,1)

# A convex footprint generates both the visible faces and the Jolt hull.
func prism(points,lo,hi,color,body=null,solid=true,slope=false):
	if body==null:
		body=StaticBody3D.new()
		add_child(body)
	var hull=PackedVector3Array()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var vertices=[]
	for y in [lo,hi]:
		for p in points:
			var height=y
			if slope and y==hi: height=ramp_height(p.y)
			var vertex=Vector3(p.x,height,p.y)
			vertices.append(vertex)
			hull.append(vertex)
	var n=points.size()
	for i in range(1,n-1):
		for j in [0,i+1,i,n,n+i,n+i+1]: st.add_vertex(vertices[j])
	for i in n:
		var k=(i+1)%n
		for j in [i,k,k+n,i,k+n,i+n]: st.add_vertex(vertices[j])
	st.generate_normals()
	var mesh=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=material(color)
	body.add_child(mesh)
	if solid:
		var c=CollisionShape3D.new()
		c.shape=ConvexPolygonShape3D.new()
		c.shape.points=hull
		c.shape.margin=0.006
		body.add_child(c)
	return body
func machine():
	prism([Vector2(-HALF,BACK),Vector2(HALF,BACK),Vector2(MOUTH,LIP),Vector2(-MOUTH,LIP)],-1.1,0,"233951")
	plate=AnimatableBody3D.new()
	plate.position=Vector3(0,0.65,-4.6)
	add_child(plate)
	var outline=[Vector2(-HALF,-3.8),Vector2(HALF,-3.8),Vector2(HALF,4.6-SETBACK),Vector2(SHOULDER,4.6),Vector2(-SHOULDER,4.6),Vector2(-HALF,4.6-SETBACK)]
	prism(outline,-0.62,0.62,"42607a",plate)
	for i in range(2,5):
		var a=outline[i]
		var b=outline[i+1]
		prism([a,b,b-Vector2(0,0.09),a-Vector2(0,0.09)],0.62,0.624,"89d4dd",plate,false)
	box(Vector3(0,11.29,-6.5),Vector3(16,20,0.4),"")
	box(Vector3(0,1.7,-6.5),Vector3(16,0.84,0.4),"233951",false)
	var bumper=[Vector2(-RETURN_HALF,BACK),Vector2(RETURN_HALF,BACK),Vector2(BUMP_TIP,BUMP_Z),Vector2(-BUMP_TIP,BUMP_Z)]
	var ramp=prism(bumper,1.29,RAMP_BACK,"75c5d6",null,true,true)
	ramp.physics_material_override=PhysicsMaterial.new()
	ramp.physics_material_override.friction=0.22
	for side in [-1,1]:
		var wall=[Vector2(side*HALF,BACK),Vector2(side*(HALF+0.86),BACK),Vector2(side*(MOUTH+0.86),LIP),Vector2(side*MOUTH,LIP)]
		if side<0: wall.reverse()
		prism(wall,-1.15,1.77,"284663",null,false)
		prism(wall,1.77,1.87,"75c5d6",null,false)
		# Continue the wall past the lip to constrain coins until settlement.
		var rail=prism(wall,-4,22,"284663")
		rail.visible=false
		box(Vector3((MOUTH+0.43)*side,9,10.2),Vector3(0.86,26,6),"")
		box(Vector3(side*(RETURN_HALF+LOSS/2),-0.65,7.7),Vector3(LOSS,0.22,1),"ed485d",false)
	box(Vector3(0,-0.65,7.7),Vector3(RETURN_HALF*2,0.22,1),"25deac",false)
func _ready():
	add_child(camera)
	camera.position=Vector3(0,20,19)
	camera.look_at(Vector3(0,0.9,0.65))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=17.5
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
	machine()
	for d in [1.0,1.2,2.0]:
		var s=CylinderShape3D.new()
		s.height=H
		s.radius=d/2
		s.margin=0.012
		shapes[d]=s
func seed_board():
	var extra=[]
	for upper in [true,false]:
		for row in (6 if upper else 7):
			var z=(-5.65 if upper else 0.56)+row*1.02
			var cols=floori(2*width_at(z)-0.025)
			for col in cols:
				var x=col-(cols-1)*0.5
				if upper and (z<rear(x)+0.56 or z>nose(x)-0.52): continue
				var p=Vector3(x,1.40 if upper else 0.13,z)
				spawn(p)
				if row!=(5 if upper else 6): extra.append(p)
	extra.shuffle()
	for i in 100: spawn(extra[i]+Vector3.UP*0.26)
# Re-seat only legacy coins intersecting a new obstacle, without changing IDs.
func migrate_legacy():
	var displaced=[]
	for item in bodies.values():
		var p=item.b.position
		var r=sqrt(item.d*item.d*0.25+H*H*0.25)
		if p.y< -0.5: continue
		if absf(p.x)+r*1.005>width_at(p.z) or p.z<rear(p.x)+1.10*r:
			displaced.append(item)
	for item in displaced:
		var rb=item.b
		var p=rb.position
		var r=item.d*0.5
		p.z=maxf(p.z,BUMP_Z+r+0.1)
		var edge=width_at(p.z)-r-0.07
		p.x=clampf(p.x,-edge,edge)
		var floor_y=1.50 if p.z<plate.position.z+4.6+r else 0.24
		p.y=ceiling(p.x,p.z,r,floor_y)
		rb.transform=Transform3D(Basis.IDENTITY,p)
		rb.linear_velocity=Vector3.ZERO
		rb.angular_velocity=Vector3.ZERO
		rb.sleeping=false
	return displaced.size()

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
	return abs(x)<=RETURN_HALF
func collect():
	var exits=[]
	for id in bodies.keys():
		var item=bodies[id]
		var b=item.b
		var p=b.position
		if abs(p.x)>width_at(p.z)+0.05 or (p.y< -0.5 and p.z<6.9): leaks+=1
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
		var y=ceiling(0,DROP_Z,0.6,3.4)
		if y>14: return false
		spawn(Vector3(0,y,DROP_Z),1.2,q[0],"special")
	else:
		var y=ceiling(0,0,4.7,3.5)
		if y>14: return false
		for offset in hexagon(q[1]):
			spawn(Vector3(0,y,0)+offset,1.0,0,"jackpot" if q[2] else "tower")
	return true
func drop(x,d,n,i):
	if bodies.size()+n>CAP: return false
	var px=x*limit(d)
	var y=ceiling(px,DROP_Z,d/2,3.4)
	if y+(n-1)*0.29>8: return false
	for j in n: spawn(Vector3(px,y+j*0.29,DROP_Z),d,0,"manual" if i==0 else "auto")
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


