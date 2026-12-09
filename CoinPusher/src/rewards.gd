extends "res://economy.gd"
var rng=RandomNumberGenerator.new()
func _init():
	rng.randomize()
	s.merge({"luck":0,"tower":0,"buff":[0,0],"queue":[],"wins":0,"loss":0,"special":[0,0,0,0],"towers":[0,0],"elapsed":0})
func threshold():
	return 500-20*s.levels[2]
func pick():
	var r=rng.randi_range(0,99)
	return 1 if r<35 else (2 if r<70 else (3 if r<85 else 4))
func luck(n):
	s.luck+=n
	while s.luck>=threshold():
		s.luck-=threshold()
		s.queue.append([pick(),1])
func settle(kind,won):
	if not won:
		s.loss+=1
		return
	s.wins+=1
	s.wallet+=1
	if kind==0: return
	s.special[kind-1]+=1
	if kind<=2:
		s.buff[kind-1]=mini(7200,s.buff[kind-1]+60*rng.randi_range(10,60))
	elif kind==3: s.queue.append([0,240,true])
	else: s.wallet+=rng.randi_range(50,250)
func roll():
	if rng.randi_range(1,100)<=mini(10,s.levels[1]):
		s.queue.append([0,rng.randi_range(10,50)+50*maxi(0,s.levels[1]-10),false])
func step_rewards(board,blocked):
	s.elapsed+=1
	for i in 2:
		if s.buff[i]>0:
			s.buff[i]-=1
			if i==1 and s.buff[i]==0: board.shrink()
	if not blocked:
		s.tower+=1
		if s.tower>=600:
			s.tower-=600
			roll()
func dispatch(board):
	if s.queue.is_empty(): return true
	var q=s.queue[0]
	if not board.reward(q): return false
	s.queue.pop_front()
	if q[0]==0:
		s.towers[int(q[2])]+=1
		if not q[2]: luck(q[1])
	return s.queue.is_empty()
