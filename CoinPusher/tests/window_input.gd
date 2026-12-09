extends SceneTree
var app
var failures=0
var events=0
func _initialize(): run.call_deferred()
func check(ok,reason):
	if not ok:
		failures+=1
		print("FAIL ",reason)
func settle():
	for i in 6: await process_frame
func click(p):
	var scale=minf(root.size.x/1280.0,root.size.y/800.0)
	var pixel=((Vector2(root.size)-Vector2(1280,800)*scale)*0.5+p*scale).round()
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pixel
		e.global_position=pixel
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,false)
	events+=1
func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	assert(app.isolated)
	for i in 95: await physics_frame
	for size in [Vector2i(1280,800),Vector2i(2560,1600),Vector2i(1920,1080),Vector2i(1440,960),Vector2i.ZERO]:
		if size==Vector2i.ZERO: root.mode=Window.MODE_MAXIMIZED
		else: root.size=size
		await settle()
		app.focus=true
		var before=root.size
		print("window ",before," mode ",root.mode," DPI ",DisplayServer.screen_get_dpi())
		if size==Vector2i.ZERO: check(root.mode==Window.MODE_MAXIMIZED,"maximize")
		app.ui.page=-1
		app.paused=false
		app.game.s.wallet=10000
		app.game.s.unlocked=false
		app.game.s.auto=false
		var levels=app.game.s.levels.duplicate()
		for i in [0,1,4]:
			click(app.ui.CENTERS[i])
		for i in 3: check(app.game.s.levels[i]==levels[i]+1,"upgrade "+str(i))
		click(Vector2(1181,480))
		check(app.game.s.unlocked,"auto unlock")
		click(Vector2(99,638))
		check(app.ui.message.contains("Save") or app.ui.message.contains("保存"),"save click")
		if before.x*800!=before.y*1280:
			var outside=Vector2(-12,480) if before.x*800>before.y*1280 else Vector2(640,-10)
			click(outside)
			check(app.ui.page==-1 and not app.pending,"letterbox click")
		click(Vector2(1181,322))
		check(app.paused,"right pause")
		click(Vector2(1181,322))
		check(not app.paused,"resume")
		click(Vector2(1181+18,322+58))
		check(app.paused,"painted rim")
		click(Vector2(1181,322))
		click(Vector2(99,480))
		check(app.ui.page==0,"left settings")
		var lang=app.game.s.cfg.lang
		app.game.s.cfg.rates[0]=1
		click(Vector2(795,250))
		await settle()
		check(app.game.s.cfg.lang!=lang,"language")
		check(root.size==before,"resize on language")
		click(Vector2(870,332))
		check(app.game.s.cfg.rates[0]==20,"slider")
		click(Vector2(527,161))
		check(app.ui.page==1,"video tab")
		var fps=app.game.s.cfg.fps
		click(Vector2(790,332))
		await settle()
		check(root.size==before,"resize on fps")
		click(Vector2(703,161))
		check(app.ui.page==2,"save tab")
		var interval=app.game.s.cfg.save
		click(Vector2(780,250))
		await settle()
		check(interval!=app.game.s.cfg.save and root.size==before,"save interval")
		click(Vector2(879,161))
		check(app.ui.page==3,"statistics tab")
		check(app.game.s.cfg.fps!=fps,"fps click")
		click(Vector2(997,160))
		check(app.ui.page==-1,"close")
		if size==Vector2i.ZERO: check(root.mode==Window.MODE_MAXIMIZED,"lost maximize")
		check(app.game.s.paid==[0,0],"UI leaked a drop")
	for mode in [1,2,0]:
		app.game.s.cfg.mode=mode
		app.apply_config()
		await settle()
		if mode==2: check(root.mode==Window.MODE_FULLSCREEN,"fullscreen")
		else: check(root.mode==Window.MODE_MAXIMIZED,"restore maximized")
	print("clicks=",events," failures=",failures)
	quit(int(failures>0))
