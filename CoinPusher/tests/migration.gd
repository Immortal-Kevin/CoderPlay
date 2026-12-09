extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var b=preload("res://board.gd").new()
	root.add_child(b)
	var g=preload("res://game.gd").new()
	var st=preload("res://storage.gd").new()
	st.path="res://../.tools/"
	var d=st.read_one("legacy.tmp")
	assert(d!=null and d.schema==1)
	var original=d.coins.size()
	var wallet=d.s.wallet
	st.restore(d,g,b,d.utc)
	assert(b.bodies.size()==original and g.s.wallet==wallet)
	var moved=0
	for c in d.coins:
		assert(b.bodies.has(c[0]))
		if b.bodies[c[0]].b.position!=c[4].origin: moved+=1
	var exited=0
	for tick in 450:
		b.move_plate()
		exited+=b.collect().size()
		await physics_frame
	print("legacy count=",original," moved=",moved," exits=",exited," remaining=",b.bodies.size()," leaks=",b.leaks)
	assert(b.leaks==0 and b.bodies.size()+exited==original)
	print("migration assertions completed")
	quit()
