extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	assert(app.isolated)
	var folder=ProjectSettings.globalize_path("res://../.tools/soak/")
	app.store.path=folder
	assert(app.store.acquire())
	for i in 95: await physics_frame
	var g=app.game
	g.s.wallet=100000
	g.s.levels=[100,20,20]
	g.s.unlocked=true
	g.s.auto=true
	g.s.cfg.rates=[1,2]
	var start=Time.get_ticks_msec()
	var minute=0
	var log_file=FileAccess.open("res://../docs/soak.txt",FileAccess.WRITE)
	log_file.store_line("start UTC "+Time.get_datetime_string_from_system(true))
	while minute<480:
		await create_timer(60.0,true,false,true).timeout
		minute=(Time.get_ticks_msec()-start)/60000
		var ok=app.store.save(g,app.board,false,app.utc())
		var count=app.board.bodies.size()
		var conserved=app.board.next_id-1==count+g.s.wins+g.s.loss
		log_file.store_line("%d min alive=%d wallet=%d memory=%d serial=%d queue=%d leaks=%d conserved=%s saved=%s"%[minute,count,g.s.wallet,OS.get_static_memory_usage(),app.store.serial,g.s.queue.size(),app.board.leaks,conserved,ok])
		log_file.flush()
		if not conserved or not ok or app.board.leaks or g.s.wallet<0:
			quit(1)
			return
	log_file.store_line("completed UTC "+Time.get_datetime_string_from_system(true))
	log_file.close()
	quit()
