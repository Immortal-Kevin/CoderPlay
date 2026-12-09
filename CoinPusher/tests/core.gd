extends SceneTree
const Economy=preload("res://economy.gd")
var checks=0
var failed=0
func check(ok,tag):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",tag)
func _initialize():
	var g=Economy.new()
	check(g.s.wallet==100 and not g.upgrade(2),"new")
	g.s.wallet=42000
	for i in 3:
		for l in [100,20,20][i]:
			check(g.price(i)==[100,200 if l<10 else 1000,1000][i] and g.upgrade(i),"cost")
		check(not g.upgrade(i),"max")
	check(g.s.wallet==0 and not g.spend(1),"balance")
	for l in 101:
		g=Economy.new()
		g.s.levels[0]=l
		var ms=100*(100-mini(90,l))
		check(g.produce(ms-1)==0 and g.produce(1)==(1 if l<=90 else mini(l-89,10)),"mint")
	g=Economy.new()
	g.produce(9999)
	check(g.upgrade(0) and g.s.wallet==1 and g.s.mint==99,"carry")
	print("checks=",checks," failures=",failed)
	quit(int(failed>0))
