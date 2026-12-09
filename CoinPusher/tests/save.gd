extends SceneTree
const Store=preload("res://storage.gd")
const Game=preload("res://game.gd")
const Board=preload("res://board.gd")
func _initialize(): run.call_deferred()
func run():
	var st=Store.new()
	st.path="user://test-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())+"/"
	assert(st.acquire())
	var other=Store.new()
	other.path=st.path
	assert(not other.acquire())
	var g=Game.new()
	var b=Board.new()
	root.add_child(b)
	b.seed_board()
	g.s.queue=[[3,1],[0,550,false]]
	g.s.scan=275
	g.s.buff=[713,420]
	g.s.mint=923
	b.phase=88
	b.bodies[7].b.linear_velocity=Vector3.ONE
	for i in 6: assert(st.save(g,b,true,10000))
	assert(st.files().size()==4)
	print("save bytes ",FileAccess.open(st.path+st.files()[0],FileAccess.READ).get_length())
	st.fault=true
	assert(not st.save(g,b,false,20000) and st.latest().serial==6)
	st.fault=false
	var f=FileAccess.open(st.path+st.files()[0],FileAccess.WRITE)
	f.store_string("corrupt")
	f.close()
	var d=st.latest()
	assert(d.serial==5 and st.recovered!="")
	var g2=Game.new()
	var b2=Board.new()
	root.add_child(b2)
	assert(st.restore(d,g2,b2,4000000)==360)
	assert(g2.s.mint==923 and g2.s.scan==275 and g2.s.buff==g.s.buff and g2.s.queue==g.s.queue and g.rng.state==g2.rng.state)
	assert(b2.phase==88 and b2.bodies.size()==b.bodies.size() and b2.bodies[7].b.linear_velocity==Vector3.ONE)
	assert(st.save(g2,b2,true,4000000))
	for dt in [-1,0,1000,3540000,3600000,3700000]:
		var t=st.latest()
		t.coins=[]
		t.s.levels[0]=100
		assert(st.restore(t,g2,b2,4000000+dt)==clampi(dt,0,3600000)/1000*10)
	for name in st.files():
		f=FileAccess.open(st.path+name,FileAccess.WRITE)
		f.close()
	assert(st.latest()==null and st.broken)
	assert(st.isolate() and st.files().is_empty())
	st.release()
	assert(other.acquire())
	other.release()
	print("storage assertions completed")
	quit()
