extends Node3D
const Board=preload("res://board.gd")
const Game=preload("res://game.gd")
var board=Board.new()
var game=Game.new()
var ui=preload("res://hud.gd").new()
var warm=90
var paused=false
var saving_exit=false
var focus=true
var aim=0.0
var click=false
var space=false
var pending=false
var args=OS.get_cmdline_user_args()
var store=preload("res://storage.gd").new()
var last_save=0
var invalid=false
var isolated=false
var frames=0
var clock=0
var applied_mode=-1
var restore_maximized=false
func _ready():
	add_child(board)
	add_child(ui)
	get_tree().auto_accept_quit=false
	isolated=OS.has_feature("editor") and ("preview" in args or "integration" in args or "bench" in args)
	if not isolated:
		if not store.acquire():
			OS.alert("存档正在使用或不可写 / Save locked or read-only","CoinPusher")
			get_tree().quit(2)
			return
		var d=store.latest()
		if d!=null:
			warm=0
			paused=d.paused
			var gain=store.restore(d,game,board,utc())
			var msg=ui.tr2("离线收益 +","Offline +")+str(gain)
			if store.recovered: msg+=ui.tr2("  恢复自 ","  Recovered ")+store.recovered
			if save_game(false): ui.toast(msg)
		elif store.broken:
			invalid=true
			ui.page=2
			warm=0
		else: board.seed_board()
	else: board.seed_board()
	last_save=Time.get_ticks_msec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	apply_config()
	sync_physics()
	clock=Time.get_ticks_msec()
func apply_config():
	var c=game.s.cfg
	Engine.max_fps=c.fps
	game.protect()
	# Maximized is a state of the windowed preference. Do not reset it on unrelated edits.
	if applied_mode==c.mode: return
	var window=get_window()
	if window.mode!=Window.MODE_FULLSCREEN:
		restore_maximized=window.mode==Window.MODE_MAXIMIZED
	applied_mode=c.mode
	if c.mode==2:
		window.mode=Window.MODE_FULLSCREEN
		return
	# Windows must leave maximized state before Godot changes frame styles.
	if window.mode==Window.MODE_FULLSCREEN or (window.mode==Window.MODE_MAXIMIZED and window.borderless!=(c.mode==1)):
		window.mode=Window.MODE_WINDOWED
	if window.borderless!=(c.mode==1):
		window.borderless=c.mode==1
	if restore_maximized and window.mode!=Window.MODE_MAXIMIZED:
		window.mode=Window.MODE_MAXIMIZED
func clear_input():
	click=false
	space=false
	pending=false
	ui.hold=0
	ui.drag=-1
func active():
	return not invalid and focus and not paused and ui.page<0 and warm==0
func _input(e):
	if not is_node_ready() or not focus: return
	# Godot already removes window stretch and letterboxing before _input.
	# Convert once from viewport to the same local space used by HUD drawing.
	if e is InputEventMouse:
		e=ui.make_input_local(e)
		ui.mouse=e.position
	if invalid and not (e is InputEventMouseButton and e.pressed and e.position.y>545 and e.position.y<610): return
	if e is InputEventKey:
		if e.keycode==KEY_SPACE and not e.pressed: space=false
		if not e.pressed or e.echo: return
		if e.keycode==KEY_ESCAPE:
			clear_input()
			if ui.page>=0:
				ui.page=-1
				ui.editing=false
				ui.confirm=false
			elif warm==0: paused=not paused
		elif ui.editing and ui.page==0:
			var c=game.s.cfg
			if e.keycode==KEY_BACKSPACE: c.reserve=int(c.reserve/10)
			elif e.keycode==KEY_ENTER: ui.editing=false
			elif e.unicode>=48 and e.unicode<=57 and c.reserve<922337203685477580: c.reserve=c.reserve*10+e.unicode-48
			game.protect()
		elif e.keycode==KEY_SPACE and active():
			space=true
			pending=true
	if e is InputEventMouseMotion:
		if ui.drag>=0: ui.slide(e.position.x)
		if ui.hold and ui.hit(e.position)!=3: ui.hold=0
		if ui.hit(e.position)>=0: click=false
		if ui.page<0 and e.position.x>165 and e.position.x<1115:
			var edge=board.camera.unproject_position(Vector3(board.limit(2.0 if game.s.buff[1] else 1.0),3.4,board.DROP_Z))
			aim=clampf((e.position.x-640)/(edge.x-640),-1,1)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:
			click=false
			ui.drag=-1
			if ui.hold:
				ui.hold=0
				save_game(false)
			return
		if ui.page>=0:
			ui.menu_click(e.position)
			return
		if warm>0: return
		var i=ui.hit(e.position)
		if i==2:
			clear_input()
			ui.page=0
		elif i==3: ui.hold=Time.get_ticks_msec()
		elif i==5:
			clear_input()
			paused=not paused
		elif active():
			if i in [0,1,4]:
				var route=[0,1,4].find(i)
				if not game.upgrade(route) and game.price(route)>0:
					ui.toast(ui.tr2("余额不足","Not enough coins"))
			elif i==6:
				game.toggle()
				if not game.s.unlocked: ui.toast(ui.tr2("解锁需要 5000 币","Requires 5000 coins"))
			elif Rect2(178,95,924,610).has_point(e.position):
				click=true
				pending=true
func _physics_process(_dt):
	sync_physics()
	if warm>0:
		warm-=1
		if warm==0 and saving_exit:
			saving_exit=false
			save_game(true)
		return
	if active():
		game.tick(board,click or space or pending,aim)
		pending=false
func _process(_dt):
	frames+=1
	var now=Time.get_ticks_msec()
	var ms=now-clock
	clock=now
	if not invalid and not paused and ui.page<0 and warm==0 and ms>=0: game.produce(mini(ms,3600000))
	if ui.hold and now-ui.hold>=1000:
		ui.hold=0
		save_game(true)
	if game.reason:
		ui.toast(ui.tr2("自动投币已关闭 · 余额保护","AUTO OFF · RESERVE"))
		game.reason=false
	var v=game.s.cfg.gray*0.01
	board.camera.environment.background_color=Color(v,v,v)
	board.render()
	ui.queue_redraw()
	if invalid: ui.toast(ui.tr2("存档全部损坏，确认重开或关闭窗口","All saves corrupt. Reset or close window."))
	if not invalid and warm==0 and not isolated and now-last_save>=game.s.cfg.save*1000: save_game(false)
	if isolated and "preview" in args and frames in [110,115,120]:
		if frames==115: ui.page=0
		if frames==120: game.s.cfg.lang=1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../.tools/view%d.png"%frames)
		if frames==120: get_tree().quit()

func utc(): return int(Time.get_unix_time_from_system()*1000)
func sync_physics():
	PhysicsServer3D.set_active(active() or warm>0)
func save_game(exit_after):
	last_save=Time.get_ticks_msec()
	if invalid or isolated or not store.save(game,board,paused,utc()):
		ui.toast(ui.tr2("保存失败，请检查磁盘后重试","Save failed. Check disk and retry."))
		return false
	ui.toast(ui.tr2("已保存","Saved"))
	if exit_after: get_tree().quit()
	return true
func reset_game():
	if isolated or not store.isolate():
		ui.toast(ui.tr2("重置失败","Reset failed"))
		return
	invalid=false
	paused=false
	ui.page=-1
	clear_input()
	remove_child(board)
	board.queue_free()
	board=Board.new()
	add_child(board)
	game=Game.new()
	board.seed_board()
	warm=90
	apply_config()
	sync_physics()
func _notification(what):
	if not is_node_ready(): return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if invalid or isolated: get_tree().quit()
		elif warm>0: saving_exit=true
		else: save_game(true)
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		focus=what==NOTIFICATION_APPLICATION_FOCUS_IN
		clear_input()
		sync_physics()
func _exit_tree():
	store.release()
