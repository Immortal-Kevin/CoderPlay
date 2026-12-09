extends RefCounted
var s={"wallet":100,"levels":[0,0,0],"mint":0,"online":0,"offline":0,"spent":0}
func interval():
	return maxi(1000,10000-100*s.levels[0])
func yield_count():
	return clampi(s.levels[0]-89,1,10)
func produce(ms,offline=false):
	s.mint+=ms
	var n=int(s.mint/interval())*yield_count()
	s.mint%=interval()
	s.wallet+=n
	s["offline" if offline else "online"]+=n
	return n
func price(i):
	if s.levels[i]>=[100,20,20][i]: return 0
	return [100,200 if s.levels[1]<10 else 1000,1000][i]
func spend(n):
	if n<=0 or s.wallet<n: return false
	s.wallet-=n
	s.spent+=n
	protect()
	return true
func upgrade(i):
	if not spend(price(i)): return false
	s.levels[i]+=1
	if i==0: produce(0)
	if i==2: luck(0)
	return true
func protect(): pass
func luck(_n): pass
