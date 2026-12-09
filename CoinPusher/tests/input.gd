extends SceneTree
class Mock:
	const CAP=1600
	var bodies={}
	var phase=0
	var accept=true
	func move_plate(): pass
	func collect(): return []
	func drop(_x,_d,_n,_i): return accept
func _initialize():
	var b=Mock.new()
	var g=preload("res://game.gd").new()
	g.s.wallet=5001
	g.toggle()
	assert(g.s.unlocked and not g.s.auto and g.s.wallet==1)
	g.toggle()
	g.insert(b,0,0)
	assert(not g.s.auto and g.s.wallet==0)
	g.s.wallet=100000
	g.toggle()
	g.s.cfg.reserve=99999
	g.insert(b,1,0)
	assert(not g.s.auto and g.s.wallet==99999)
	g.s.cfg.reserve=0
	g.toggle()
	g.s.buff=[7200,7200]
	b.accept=false
	assert(not g.insert(b,0,0) and g.s.wallet==99999)
	b.accept=true
	for r in range(1,21):
		g.s.cool=[0,0]
		g.s.cfg.rates=[r,21-r]
		var before=g.s.paid.duplicate()
		for j in 60:
			g.s.luck=0
			g.tick(b,true,0)
		assert(g.s.paid[0]-before[0]==r and g.s.paid[1]-before[1]==21-r)
		if r==5: assert(g.scan_x()==1.0)
		if r==10: assert(g.scan_x()==-1.0)
	assert(g.s.extra==[210,210])
	print("input assertions completed")
	quit()
