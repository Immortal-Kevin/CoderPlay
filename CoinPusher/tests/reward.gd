extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=preload("res://rewards.gd").new()
	var b=preload("res://board.gd").new()
	root.add_child(b)
	g.rng.seed=442
	var counts=[0,0,0,0]
	for i in 100000: counts[g.pick()-1]+=1
	print("weights ",counts)
	for i in 4: assert(abs(counts[i]-[35000,35000,15000,15000][i])<650)
	for l in 21:
		g.s.levels[1]=l
		for j in 10000: g.roll()
		var low=10+maxi(0,l-10)*50
		for q in g.s.queue: assert(q[1]>=low and q[1]<=low+40)
		assert(abs(g.s.queue.size()-mini(l,10)*100)<140)
		if l==0: assert(g.s.queue.is_empty())
		g.s.queue.clear()
	for n in range(10,551):
		var pts=b.hexagon(n)
		assert(pts.size()==n)
		var seen={}
		for p in pts:
			assert(not seen.has(p))
			seen[p]=1
	g.s.wallet=1000
	g.luck(490)
	g.upgrade(2)
	assert(g.s.luck==10 and g.s.queue.size()==1)
	g.s.queue.clear()
	g.s.levels[2]=20
	g.s.luck=0
	g.s.queue.append([0,550,false])
	assert(g.dispatch(b)==false and g.s.queue.size()==5 and g.s.luck==50 and b.bodies.size()==550)
	g.s.queue.clear()
	g.settle(3,true)
	assert(g.dispatch(b) and b.bodies.size()==790 and g.s.luck==50)
	for i in 20:
		g.settle(1,true)
		g.settle(2,true)
	assert(g.s.buff==[7200,7200])
	var w=g.s.wallet
	g.settle(4,false)
	assert(g.s.wallet==w)
	g.settle(4,true)
	assert(g.s.wallet-w in range(51,252))
	b.spawn(Vector3.UP*10,2.0)
	g.s.buff[1]=1
	g.step_rewards(b,true)
	assert(b.bodies[791].d==1.0 and g.s.tower==0)
	print("reward assertions completed")
	quit()

