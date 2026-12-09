extends SceneTree
func _initialize(): run.call_deferred()
func key(app,k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	app._input(e)
func mouse(app,p,down):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	app._input(e)
func run():
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	assert(app.isolated)
	for i in 100: await physics_frame
	app.focus=true
	mouse(app,Vector2(99,480),true)
	assert(app.ui.page==0)
	var phase=app.board.phase
	var pos=app.board.bodies[10].b.position
	for i in 30: await physics_frame
	assert(app.game.s.paid==[0,0] and app.board.phase==phase and pos==app.board.bodies[10].b.position)
	key(app,KEY_ESCAPE)
	key(app,KEY_ESCAPE)
	assert(app.paused)
	mouse(app,Vector2(99,480),true)
	key(app,KEY_ESCAPE)
	assert(app.paused and app.ui.page==-1)
	key(app,KEY_ESCAPE)
	mouse(app,Vector2(640,420),true)
	mouse(app,Vector2(640,420),false)
	for i in 4: await physics_frame
	assert(app.game.s.paid==[1,0])
	app.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not app.active())
	app.clock-=10001
	app._process(0)
	var w=app.game.s.wallet
	for i in 3:
		app.clock-=4000
		app._process(0)
	assert(app.game.s.wallet==w+1)
	app.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	app.store.path="user://integration-"+str(Time.get_ticks_usec())+"/"
	assert(app.store.acquire())
	app.isolated=false
	mouse(app,Vector2(99,638),true)
	mouse(app,Vector2(99,638),false)
	assert(app.store.serial==1)
	app.store.fault=true
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(app.store.serial==1)
	mouse(app,Vector2(99,638),true)
	app.ui.hold-=1001
	app._process(0)
	assert(app.ui.hold==0 and app.store.serial==1)
	app.store.fault=false
	print("lifecycle assertions completed")
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
