extends RefCounted
var path="user://profiles/"
var serial=0
var recovered=""
var broken=false
var locked=false
var fault=false
func _init():
	# Packaging smoke tests use a fresh namespace without touching player saves.
	var sandbox=OS.get_environment("COINPUSHER_QA_ID")
	if sandbox.length()==32 and sandbox.is_valid_hex_number(false):
		path="user://qa-"+sandbox+"/"

func acquire():
	DirAccess.make_dir_recursive_absolute(path)
	var dir=path+"writer"
	var pid=dir+"/pid"
	if DirAccess.dir_exists_absolute(dir):
		if not FileAccess.file_exists(pid): return false
		var owner=FileAccess.get_file_as_string(pid).to_int()
		if owner<=0 or OS.is_process_running(owner): return false
		DirAccess.remove_absolute(pid)
		DirAccess.remove_absolute(dir)
	if DirAccess.make_dir_absolute(dir)!=OK: return false
	var file=FileAccess.open(pid,FileAccess.WRITE)
	if not file:
		DirAccess.remove_absolute(dir)
		return false
	file.store_string(str(OS.get_process_id()))
	file.close()
	locked=true
	return true
func release():
	if locked:
		DirAccess.remove_absolute(path+"writer/pid")
		DirAccess.remove_absolute(path+"writer")
		locked=false
func files():
	var result=[]
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".cps") and f.get_basename().is_valid_int(): result.append(f)
	result.sort()
	result.reverse()
	return result
func read_one(file):
	var f=FileAccess.open(path+file,FileAccess.READ)
	if not f or f.get_length()<36 or f.get_length()>16000000: return null
	var expected=f.get_buffer(32)
	var bytes=f.get_buffer(f.get_length()-32)
	if digest(bytes)!=expected: return null
	var data=bytes_to_var(bytes)
	if not data is Dictionary or not data.has_all(["schema","s","utc","coins","rng","phase","next","serial","paused"]): return null
	if data.schema not in [1,2] or not data.s is Dictionary or not data.coins is Array: return null
	if not data.s.has_all(["wallet","levels","cfg","queue","mint","buff","scan"]): return null
	return data
func latest():
	var names=files()
	broken=false
	recovered=""
	if names.is_empty(): return null
	serial=names[0].to_int()
	for f in names:
		var d=read_one(f)
		if d!=null:
			if f!=names[0]: recovered=f
			return d
	broken=true
	return null
func digest(bytes):
	var hash=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()
func save(g,b,paused,utc):
	if not locked or broken: return false
	var coins=[]
	for id in b.bodies:
		var i=b.bodies[id]
		var rb=i.b
		coins.append([id,i.d,i.k,i.s,rb.transform,rb.linear_velocity,rb.angular_velocity,rb.sleeping])
	var data={"schema":2,"serial":serial+1,"utc":utc,"s":g.s,"coins":coins,"rng":g.rng.state,"next":b.next_id,"phase":b.phase,"paused":paused}
	var bytes=var_to_bytes(data)
	var tmp=path+"writing.tmp"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f: return false
	f.store_buffer(digest(bytes))
	f.store_buffer(bytes)
	f.flush()
	f.close()
	if fault or read_one("writing.tmp")==null: return false
	if DirAccess.rename_absolute(tmp,path+"%018d.cps"%(serial+1))!=OK: return false
	serial+=1
	var keep=0
	for name in files():
		if read_one(name)!=null:
			keep+=1
			if keep>4: DirAccess.remove_absolute(path+name)
		else: DirAccess.rename_absolute(path+name,path+name+".bad")
	return true
func restore(d,g,b,now):
	g.s=d.s
	g.rng.state=d.rng
	b.next_id=d.next
	b.phase=d.phase
	b.plate.sync_to_physics=false
	b.plate.position.z=-3.6-cos(TAU*b.phase/150.0)
	b.plate.sync_to_physics=true
	for c in d.coins:
		var rb=b.spawn(c[4].origin,c[1],c[2],c[3],c[0])
		rb.transform=c[4]
		rb.linear_velocity=c[5]
		rb.angular_velocity=c[6]
		rb.sleeping=c[7]
	if d.schema==1: b.migrate_legacy()
	return g.produce(clampi(now-d.utc,0,3600000),true)
func isolate():
	var folder=path+"archive-"+str(Time.get_unix_time_from_system())+"/"
	if DirAccess.make_dir_absolute(folder)!=OK: return false
	var moved=[]
	for name in files():
		if DirAccess.rename_absolute(path+name,folder+name)!=OK:
			for old in moved: DirAccess.rename_absolute(folder+old,path+old)
			return false
		moved.append(name)
	broken=false
	return true
