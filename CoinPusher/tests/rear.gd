extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var b=preload("res://board.gd").new()
	root.add_child(b)
	assert(is_equal_approx(b.DROP_Z,-5.22))
	assert(b.DROP_Z-b.BACK>1.0)
	for d in [1.0,2.0]:
		for x in [-1.0,0.0,1.0]:
			var id=b.next_id
			assert(b.drop(x,d,1,0))
			assert(is_equal_approx(b.bodies[id].b.position.z,b.DROP_Z))
	var special=b.next_id
	assert(b.reward([1,1]))
	assert(is_equal_approx(b.bodies[special].b.position.z,b.DROP_Z))
	for tick in 180:
		b.move_plate()
		b.collect()
		await physics_frame
	print("center Z after 3s: ",b.bodies[2].b.position.z," / ",b.bodies[5].b.position.z," / ",b.bodies[special].b.position.z)
	assert(b.leaks==0)
	for id in [2,5,special]: assert(b.bodies[id].b.position.z>b.BUMP_Z)
	print("rear assertions completed")
	quit()
