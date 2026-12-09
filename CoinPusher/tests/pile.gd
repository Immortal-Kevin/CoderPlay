extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	seed(421 if args.is_empty() else args[0].to_int())
	var board=preload("res://board.gd").new()
	root.add_child(board)
	board.seed_board()
	var initial=board.bodies.size()
	for i in 90: await physics_frame
	var accepted=0
	var exits=0
	var peak=0.0
	var total=0.0
	var samples=0
	for tick in 1500:
		board.move_plate()
		exits+=board.collect().size()
		if tick<1200 and tick%12==0 and board.drop(0.0,1.0,1,0): accepted+=1
		await physics_frame
		if tick%12==11:
			var height=0.0
			for item in board.bodies.values():
				var p=item.b.position
				if p.z<0 and abs(p.x)<2 and item.b.linear_velocity.length()<1.0:
					height=maxf(height,p.y)
			total+=height
			peak=maxf(peak,height)
			samples+=1
	print("initial=",initial," accepted=",accepted," exits=",exits," remaining=",board.bodies.size()," leaks=",board.leaks," mean=",total/samples," peak=",peak)
	quit(int(board.leaks!=0 or initial+accepted!=board.bodies.size()+exits))
