extends Node3D
const Board=preload("res://board.gd")
const Game=preload("res://game.gd")
var board=Board.new()
var game=Game.new()
var ui=preload("res://hud.gd").new()
var warm=90
var paused=false
var focus=true
var aim=0.0
var click=false
var space=false
var pending=false
var args=OS.get_cmdline_user_args()
var frames=0
var clock=0
func _ready():
	add_child(board)
	add_child(ui)
	board.seed_board()
	apply_config()
	clock=Time.get_ticks_msec()
func apply_config():
	var c=game.s.cfg
	Engine.max_fps=c.fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().mode=Window.MODE_FULLSCREEN if c.mode==2 else Window.MODE_WINDOWED
	get_window().borderless=c.mode==1
	game.protect()
func clear_input():
	click=false
	space=false
	pending=false
	ui.hold=0
	ui.drag=-1
func active():
	return focus and not paused and ui.page<0 and warm==0
func _input(e):
	if not is_node_ready(): return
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
		ui.mouse=e.position
		if ui.drag>=0: ui.slide(e.position.x)
		if ui.hold and ui.hit(e.position)!=3: ui.hold=0
		if ui.page<0 and e.position.x>165 and e.position.x<1115:
			var edge=board.camera.unproject_position(Vector3(6.95 if game.s.buff[1] else 7.45,3.4,-4.9))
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
				game.upgrade([0,1,4].find(i))
			elif i==6: game.toggle()
			elif Rect2(178,95,924,610).has_point(e.position):
				click=true
				pending=true
func _physics_process(_dt):
	if warm>0:
		warm-=1
		return
	if active():
		game.tick(board,click or space or pending,aim)
		pending=false
func _process(_dt):
	frames+=1
	var now=Time.get_ticks_msec()
	var ms=now-clock
	clock=now
	if not paused and ui.page<0 and warm==0 and ms<5000: game.produce(ms)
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
	if "preview" in args and frames in [110,115,120]:
		if frames==115: ui.page=0
		if frames==120: game.s.cfg.lang=1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../.tools/view%d.png"%frames)
		if frames==120: get_tree().quit()
func save_game(_exit): ui.toast("P6")
func reset_game(): ui.toast("P6")
