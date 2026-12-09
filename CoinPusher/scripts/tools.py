import subprocess, pathlib, concurrent.futures, zipfile, io
d=pathlib.Path('.tools')
d.mkdir(exist_ok=True)
def chunk(job):
    suffix,a,b=job
    f=d/(suffix+str(a))
    for _ in range(5):
        if f.exists() and f.stat().st_size==b-a: return f.read_bytes()
        subprocess.run(['curl.exe','-fsSL','--max-time','60','-r',f'{a}-{b-1}','-o',str(f),'https://godot-releases.nbg1.your-objectstorage.com/4.5.1-stable/Godot_v4.5.1-stable_'+suffix])
    raise IOError(f)
with concurrent.futures.ThreadPoolExecutor(16) as pool:
    for suffix,start,end in [('export_templates.tpz',1355526999-33726216,1355592535),('win64.exe.zip',0,76685794)]:
        raw=b''.join(pool.map(chunk,[(suffix,a,min(a+1048576,end)) for a in range(start,end,1048576)]))
        with zipfile.ZipFile(io.BytesIO(raw)) as z:
            if start: z.extract('templates/windows_release_x86_64.exe',d)
            else: z.extractall(d)
        print(suffix,flush=True)
