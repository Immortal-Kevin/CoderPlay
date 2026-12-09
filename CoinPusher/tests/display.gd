extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	assert(app.isolated)
	for i in 95: await physics_frame
	for size in [Vector2i(960,600),Vector2i(1280,800),Vector2i(1440,900)]:
		root.size=size
		for lang in 2:
			app.game.s.cfg.lang=lang
			for page in range(-1,4):
				app.ui.page=page
				await process_frame
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image()
				assert(not img.is_empty())
				if page==3: img.save_png("res://../.tools/stats%d-%d.png"%[size.x,lang])
		print("display ",root.size," DPI ",DisplayServer.screen_get_dpi())
	for mode in [1,2,0]:
		app.game.s.cfg.mode=mode
		app.apply_config()
		for i in 4: await process_frame
		assert(root.mode==(Window.MODE_FULLSCREEN if mode==2 else Window.MODE_WINDOWED))
		print("mode ",root.mode," borderless ",root.borderless)
	print("display assertions completed")
	quit()
