extends Control
const INK=Color("101b2a")
const EDGE=Color("38516a")
const GOLD=Color("ffca50")
const MINT=Color("51f2c2")
const WHITE=Color("e8f4ff")
const RED=Color("ff7782")
const CENTERS=[Vector2(99,164),Vector2(99,322),Vector2(99,480),Vector2(99,638),Vector2(1181,164),Vector2(1181,322),Vector2(1181,480)]
const BUTTON_RADIUS=60
const BUTTON_PIXEL=4
var host
var font=SystemFont.new()
var page=-1
var drag=-1
var confirm=false
var editing=false
var message=""
var until=0
var hold=0
var mouse=Vector2.ZERO
func _ready():
	host=get_parent()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Segoe UI"])
	font.font_weight=700
	mouse_filter=MOUSE_FILTER_IGNORE
func tr2(c,e): return e if host.game.s.cfg.lang else c
func label(x,y,t,sz=18,col=WHITE,w=320):
	draw_string(font,Vector2(x-w/2.0,y+sz*0.36),str(t),HORIZONTAL_ALIGNMENT_CENTER,w,sz,col)
func panel(x,y,w,h,col=INK):
	draw_rect(Rect2(x,y,w,h),col)
func toast(t):
	message=t
	until=Time.get_ticks_msec()+3200
func button_span(y):
	return BUTTON_PIXEL*roundi(sqrt(BUTTON_RADIUS*BUTTON_RADIUS-y*y)/BUTTON_PIXEL)
func hit(p):
	for i in CENTERS.size():
		var delta=p-CENTERS[i]
		if delta.length_squared()<=BUTTON_RADIUS*BUTTON_RADIUS: return i
		if absf(delta.y)>=BUTTON_RADIUS: continue
		var y=floori(delta.y/BUTTON_PIXEL)*BUTTON_PIXEL
		if absf(delta.x)<=button_span(y): return i
	return -1
func effect(i,l):
	if i==0: return "%.1fs × %d"%[maxf(1,10-l*0.1),clampi(l-89,1,10)]
	if i==1: return "%d%%  %d–%d"%[mini(l,10),10+50*maxi(l-10,0),50+50*maxi(l-10,0)]
	return str(500-20*l)
func _draw():
	var g=host.game
	var s=g.s
	var now=Time.get_ticks_msec()
	var titles=[tr2("产币","MINT"),tr2("奖励塔","TOWER"),tr2("设置","SETTINGS"),tr2("保存","SAVE"),tr2("幸运","LUCK"),tr2("继续","RESUME") if host.paused else tr2("暂停","PAUSE"),tr2("自动","AUTO")]
	panel(335,12,610,76)
	panel(335,12,6,76,GOLD)
	label(480,49,"%s   %d"%[tr2("钱包","COINS"),s.wallet],27,GOLD)
	label(758,36,"%s   %s"%[titles[0],effect(0,s.levels[0])],18,MINT)
	label(758,65,tr2("等待空间","WAITING FOR SPACE") if g.blocked else "%s   %d%%   %.1fs"%[titles[1],mini(s.levels[1],10),(600-s.tower)/60.0],17)
	var hover=hit(mouse)
	for i in CENTERS.size():
		var p=CENTERS[i]
		var j=[0,1,-1,-1,2,-1,-1][i]
		var col=GOLD if j>=0 else MINT
		var foot=""
		var title=titles[i]
		if j>=0:
			title+=" "+str(s.levels[j])
			foot=str(g.price(j)) if g.price(j) else "MAX"
			if s.wallet<g.price(j): col=Color("a9bbce")
		if i==3: foot=tr2("长按退出","HOLD EXIT")
		if i==6: foot=("ON" if s.auto else "OFF") if s.unlocked else tr2("锁 5000","LOCK 5000")
		for y in range(-BUTTON_RADIUS,BUTTON_RADIUS,BUTTON_PIXEL):
			var dx=button_span(y)
			panel(p.x-dx,p.y+y,dx*2,BUTTON_PIXEL,col if hover==i or (i==0 and s.levels[0]==100) else EDGE)
		draw_circle(p,54,INK)
		label(p.x,p.y-(10 if foot else 0),title,17,WHITE,110)
		if foot: label(p.x,p.y+17,foot,15,col,108)
		if i==3 and hold: draw_arc(p,62,-PI/2,-PI/2+TAU*minf(1,(now-hold)/1000.0),64,GOLD,6)
	for i in (2 if s.auto else 1):
		var px=(host.aim if i==0 else g.scan_x())*host.board.limit(2.0 if s.buff[1] else 1.0)
		var p=host.board.camera.unproject_position(Vector3(px,host.board.ramp_height(host.board.DROP_Z)+0.48,host.board.DROP_Z))
		var col=MINT if i else GOLD
		for row in 5: panel(p.x-12+row*2,p.y-24+row*4,24-row*4,4,col)
		draw_circle(p,7,col,false,3)
	var loss_mid=host.board.RETURN_HALF+host.board.LOSS/2
	for x in [-loss_mid,0,loss_mid]:
		var out=host.board.camera.unproject_position(Vector3(x,-0.5,7.7))
		if x==0:
			label(out.x,out.y+2,tr2("回收 82.35%","RETURN 82.35%"),15,INK,180)
		else:
			label(out.x,out.y-6,tr2("损失","LOSS"),12,INK,54)
			label(out.x,out.y+9,"8.82%",12,INK,54)
	panel(344,711,592,74)
	label(640,731,"%s    %d / %d"%[titles[4],s.luck,g.threshold()],17,MINT)
	panel(366,748,548,7,EDGE)
	panel(366,748,548.0*s.luck/g.threshold(),7,MINT)
	var buffs=[]
	for i in 2:
		if s.buff[i]>0: buffs.append("%s  %.1fs"%[[tr2("双倍","DOUBLE"),tr2("巨型","GIANT")][i],s.buff[i]/60.0])
	label(640,769,"     ".join(buffs) if buffs else tr2("点击或空格投币     ESC 暂停","CLICK / SPACE   DROP      ESC   PAUSE"),14,GOLD,560)
	if hover in [0,1,4] and page<0:
		var i=[0,1,4].find(hover)
		var l=s.levels[i]
		panel(384,590,512,48)
		label(640,613,"Lv.%d    %s   →   %s    /    %d"%[l,effect(i,l),effect(i,l+1) if g.price(i) else "MAX",g.price(i)],18,GOLD,510)
	if host.paused or host.warm>0:
		panel(485,360,310,66)
		label(640,393,tr2("铺币中…","PREPARING…") if host.warm else tr2("已暂停","PAUSED"),23)
	if page>=0: settings()
	if now<until:
		panel(315,660,650,44)
		label(640,682,message,17,GOLD,642)
func settings():
	var s=host.game.s
	var c=s.cfg
	panel(0,0,1280,800,Color(0,0,0,0.67))
	panel(236,102,808,596,EDGE)
	panel(240,106,800,588)
	for i in 4:
		panel(268+i*176,136,166,50,MINT if page==i else EDGE)
		label(351+i*176,161,tr2(["游戏","画面","存档","统计"][i],["GAME","VIDEO","SAVE","STATS"][i]),19,INK if page==i else WHITE)
	label(997,160,"×",30)
	var rows=[]
	match page:
		0: rows=[tr2("界面语言","Language"),tr2("手动投币 / 秒","Manual / sec"),tr2("自动投币 / 秒","Auto / sec"),tr2("最低保留余额","Minimum reserve")]
		1: rows=[tr2("背景亮度","Background"),"FPS",tr2("窗口模式","Window mode")]
		2: rows=[tr2("自动保存","Autosave"),tr2("立即保存","Save now"),tr2("打开存档目录","Open save folder"),tr2("恢复默认设置","Restore settings"),tr2("确认清空并重开？","Confirm reset?") if confirm else tr2("删除存档重开","Reset game")]
		3:
			var stats=[s.elapsed/60,s.paid[0],s.paid[1],s.extra[0],s.extra[1],s.online,s.offline,s.wins,s.loss,s.towers[0],s.towers[1],s.special[0],s.special[1],s.special[2],s.special[3],host.board.bodies.size()]
			var names=tr2("游戏秒数,手动付费,自动付费,手动额外,自动额外,在线产币,离线产币,累计回收,累计损失,普通塔,砸脸塔,双倍币,巨型币,砸脸币,幸运币,场内","Seconds,Manual paid,Auto paid,Manual bonus,Auto bonus,Online,Offline,Collected,Lost,Towers,Jackpots,Double,Giant,Jackpot,Fortune,In play").split(",")
			for i in stats.size():
				label(450+(i/8)*380,234+i%8*54,names[i]+"     "+str(stats[i]),18,WHITE)
			return
	var values=[[tr2("简体中文","English"),c.rates[0],c.rates[1],str(c.reserve)+("_" if editing else "")],[c.gray,c.fps,tr2(["窗口","无边框","全屏"][c.mode],["Window","Borderless","Fullscreen"][c.mode])],[str(c.save)+" s","›","›","›","›"]][page]
	for i in rows.size():
		var y=250+82*i
		panel(285,y-31,710,62,EDGE)
		label(440,y,rows[i],18,RED if page==2 and i==4 else WHITE)
		if sliding(i):
			panel(620,y-3,250,6,INK)
			var f=(values[i]-1)/19.0 if page==0 else values[i]/100.0
			panel(620,y-3,250*f,6,MINT)
			panel(614+250*f,y-12,12,24,GOLD)
		label(929 if sliding(i) else 796,y,values[i],18,MINT,90 if sliding(i) else 370)
	if editing: label(640,610,tr2("输入数字，退格删除，回车确认","Digits / Backspace / Enter"),16,GOLD,600)
func sliding(i): return (page==0 and i in [1,2]) or (page==1 and i==0)
func slide(x):
	var f=clampf((x-620)/250.0,0,1)
	if page==0: host.game.s.cfg.rates[drag-1]=1+roundi(19*f)
	else: host.game.s.cfg.gray=roundi(f*100)
func menu_click(p):
	editing=false
	if p.y>=130 and p.y<=190:
		confirm=false
		if p.x>=970 and p.x<=1040: page=-1
		elif p.x>=268 and p.x<970: page=clampi(int((p.x-268)/176),0,3)
		return
	var i=roundi((p.y-250)/82)
	if p.x<285 or p.x>995 or i<0 or abs(p.y-250-i*82)>31: return
	var c=host.game.s.cfg
	if sliding(i):
		drag=i
		slide(p.x)
	elif page==0:
		if i==0: c.lang=1-c.lang
		if i==3: editing=true
	elif page==1:
		if i==1: c.fps={30:60,60:120,120:30}[c.fps]
		if i==2: c.mode=(c.mode+1)%3
	elif page==2:
		match i:
			0: c.save={30:60,60:120,120:180,180:300,300:600,600:30}[c.save]
			1: host.save_game(false)
			2: OS.shell_open(ProjectSettings.globalize_path("user://"))
			3: host.game.s.cfg=host.game.DEFAULTS.duplicate(true)
			4:
				if confirm: host.reset_game()
				confirm=not confirm
		if i!=4: confirm=false
	host.apply_config()
