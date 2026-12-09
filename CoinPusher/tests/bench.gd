extends SceneTree
var app
var b
var g
var mode
var initial
var maximum=0
var start=0
var last=0
var times=[]
var steps=0
var base=0
var shrunk=false
func _initialize(): run.call_deferred()
func run():
	mode=OS.get_cmdline_user_args()[1]
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.focus=true
	b=app.board
	g=app.game
	for i in 95: await physics_frame
	app.focus=true
	var seeded=b.bodies.size()
	if mode.is_valid_int():
		var n=mode.to_int()
		while b.bodies.size()<n:
			var j=b.bodies.size()-seeded
			b.spawn(Vector3(j%13-6,2.8+0.27*(j/130),(j/13)%10-3))
	elif mode in ["tower","jackpot"]:
		g.s.queue.append([0,550 if mode=="tower" else 240,mode=="jackpot"])
		g.dispatch(b)
	elif mode in ["normal","giant"]:
		g.s.wallet=100000
		g.s.unlocked=true
		g.s.auto=true
		app.click=true
		g.s.cfg.rates=[20,20]
		if mode=="giant": g.s.buff=[3600,300]
	elif mode=="capacity":
		while b.bodies.size()<1051:
			var j=b.bodies.size()-seeded
			b.spawn(Vector3(j%13-6,2.8+0.27*(j/130),(j/13)%10-3))
		g.s.queue.append([0,550,false])
		assert(not g.dispatch(b))
	initial=b.bodies.size()
	base=g.s.elapsed
	start=Time.get_ticks_usec()
	last=start
	while true:
		await process_frame
		app.focus=true
		var now=Time.get_ticks_usec()
		times.append((now-last)/1000.0)
		last=now
		steps=g.s.elapsed-base
		maximum=maxi(maximum,b.bodies.size())
		if mode=="giant" and steps>=300 and not shrunk:
			shrunk=true
			app.click=false
			g.s.auto=false
		if (steps>=360 if mode in ["normal","giant","capacity"] else steps>=120) or now-start>35000000: break
	times.sort()
	var giant=0
	var scattered=0
	for item in b.bodies.values():
		if item.d==2.0: giant+=1
		if item.s in ["tower","jackpot"] and item.b.position.y<2.5: scattered+=1
	var secs=(last-start)/1000000.0
	var inserted=g.s.paid[0]+g.s.paid[1]+g.s.extra[0]+g.s.extra[1]
	print("RESULT ",JSON.stringify({"mode":mode,"seconds":secs,"frames":times.size(),"fps":times.size()/secs,"mean":secs*1000/times.size(),"p95":times[int(times.size()*0.95)],"p99":times[int(times.size()*0.99)],"initial":initial,"peak":maximum,"end":b.bodies.size(),"steps":steps,"leaks":b.leaks,"flips":b.flips,"inserted":inserted,"paid":g.s.paid,"queue":g.s.queue,"towers":g.s.towers,"low":scattered,"giants":giant,"exits":g.s.wins+g.s.loss}))
	quit()
