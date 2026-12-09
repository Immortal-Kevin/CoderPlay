extends "res://rewards.gd"
const DEFAULTS={"lang":0,"rates":[1,1],"reserve":0,"gray":12,"fps":60,"mode":0,"save":60}
var reason=false
var blocked=false
func _init():
	super()
	s.merge({"cfg":DEFAULTS.duplicate(true),"unlocked":false,"auto":false,"scan":0,"cool":[0,0],"paid":[0,0],"extra":[0,0]})
func protect():
	if s.wallet<=s.cfg.reserve and s.auto:
		s.auto=false
		reason=true
func toggle():
	if not s.unlocked:
		s.unlocked=spend(5000)
	else:
		s.auto=not s.auto
		protect()
func scan_x():
	return 1.0-abs(s.scan-300)/150.0
func insert(board,i,x):
	if s.wallet<1 or (i==1 and (not s.auto or s.wallet<=s.cfg.reserve)): return false
	var n=2 if s.buff[0]>0 else 1
	var d=2.0 if s.buff[1]>0 else 1.0
	if not board.drop(x,d,n,i):
		blocked=true
		return false
	spend(1)
	s.paid[i]+=1
	s.extra[i]+=n-1
	luck(n)
	return true
func tick(board,manual,x):
	for e in board.collect(): settle(e[1],e[2])
	board.move_plate()
	protect()
	if s.auto: s.scan=(s.scan+1)%600
	blocked=not dispatch(board) or board.bodies.size()>=board.CAP
	for i in 2:
		s.cool[i]=maxi(1-s.cfg.rates[i],s.cool[i]-s.cfg.rates[i])
		if not (manual if i==0 else s.auto):
			s.cool[i]=maxi(0,s.cool[i])
		elif s.cool[i]<=0:
			s.cool[i]+=60
			if not blocked and s.queue.is_empty(): insert(board,i,x if i==0 else scan_x())
	step_rewards(board,blocked or board.bodies.size()>=board.CAP)
