extends Node2D

const Run=preload("res://run.gd")
const SAVE="user://journey.json"
const GOLD="ffcf82"
const IVORY="fff1d5"
const MINT="81edcf"
const ROSE="ff8294"
const HERO=[
	"   rr     ww",
	"  rryr  wwk",
	"   kkkkkkkk",
	"  kbbbbbbbk",
	" kbbwwbbbbbkk",
	" kbbbkbbkbk",
	"  kbfkkffkf",
	" rkffffkfkk",
	"rrkrrrrrrr",
	"r  wwwywwk",
	"  wwbrywff",
	"  krbbbbkk",
	"  rrwwbwrr",
	"   kk  kk"]
const SHADE=[
	" y         y",
	" cy   y   yc",
	" ccy yyy ycc",
	"  ccccccccc",
	"  cwwcccwwc",
	" ckwwwwwwwkc",
	" ckwkkwkkwkc",
	" ckkwwywwkkc",
	"cckkyyyyykkcc",
	"c kcccyccck c",
	" ckcccwccckc",
	" cc kkkk cc"]
const LITTLE=["     y","    yyy","  cccccc"," cwwccccc","ccckcckccc","ccckcckccc"," cccyyccc","  cc  cc"]
const BOX=[" yyyyyyyy","yooroorooy","yrrryyrrry","kkkkyykkkk","yoooyyoooy","yrrrrrrrry","kkkkkkkkkk"]
const BELL=["    r","   ryr","    r","  yyyyy"," yywwyyy"," yywyyyy","yyyyyyyyy","    o","   rr","  rr"]
const SPRING=["    w","   mwm","  mmwmm","  mmmmm","   mmm"," b     b","bbmmmmmbb"," bbbbbbb"]
var run=Run.new()
var font=SystemFont.new()
var path=[]
var timer=0.0
var clock=0.0
var flash=0.0
var tones=[]
var muted=false
var demo=false
var pause_menu=false
var accents=["ef8da9","79db9b","9ee2ff","ff875c","c893fd"]

func _ready():
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	demo="--preview" in OS.get_cmdline_user_args()
	for freq in [330,494,660,196,880]:
		var a=AudioStreamPlayer.new()
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var bytes=PackedByteArray()
		bytes.resize(17640)
		for i in 8820:
			var t=i/22050.0
			bytes.encode_s16(i*2,int(4600*sin(TAU*t*freq)*exp(-11*t)))
		wav.data=bytes
		a.stream=wav
		add_child(a)
		tones.append(a)
	if FileAccess.file_exists(SAVE) and not demo:
		var saved=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if saved is Dictionary and saved.has("world"):
			run.restore(saved)
	if run.d.is_empty():
		run.begin(56 if demo else randi()%999999)
	if demo:
		await RenderingServer.frame_post_draw
		snap("map")
		run.d.p=run.d.gate-1
		run.walk(1)
		queue_redraw()
		await RenderingServer.frame_post_draw
		snap("fight")
		get_tree().quit()

func snap(name_):
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/"+name_+".png"))

func update_game(index):
	if not muted:
		tones[index].play()
	if not demo:
		var f=FileAccess.open(SAVE,FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(run.d))
	queue_redraw()

func _process(dt):
	clock+=dt
	flash=maxf(0,flash-dt)
	timer-=dt
	if timer<=0 and not path.is_empty() and not pause_menu:
		step(path.pop_front()-run.d.p)
		timer=0.11
	queue_redraw()

func step(delta):
	var last=run.d.p
	var event=run.d.objects.has(str(last+delta))
	run.walk(delta)
	if run.d.mode!="walk" or event:
		path.clear()
	if last!=run.d.p:
		update_game(2 if event else 0)

func choose(i):
	var mode=run.d.mode
	if mode in ["lost","win"]:
		run.begin(randi()%999999)
	elif mode=="walk" and i==0 and run.d.cleared:
		run.d.depth+=1
		run.heal(run.book.rest)
		run.generate()
	else:
		run.action(i)
	flash=0.18
	update_game(3 if run.d.mode=="fight" else 4)

func _input(e):
	var d=run.d
	var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	var key=e.keycode if e is InputEventKey and e.pressed else 0
	if not click and not key:
		return
	var m=get_local_mouse_position()
	path.clear()
	if key==KEY_ESCAPE or (click and m.y<60 and m.x>890):
		pause_menu=not pause_menu
		return
	if pause_menu:
		if click and m.y>315 and m.y<370:
			if m.x<400:
				muted=not muted
			elif m.x<560:
				pause_menu=false
			else:
				run.begin(randi()%999999)
				pause_menu=false
				update_game(2)
		return
	if d.mode=="walk":
		var dirs={KEY_A:-1,KEY_LEFT:-1,KEY_W:-30,KEY_UP:-30,KEY_S:30,KEY_DOWN:30,KEY_D:1,KEY_RIGHT:1}
		if dirs.has(key):
			step(dirs[key])
		elif click and m.y>=60 and m.y<540:
			var target=Vector2i(int(m.x/32),int((m.y-60)/32))
			if run.grid.is_in_boundsv(target):
				for v in run.grid.get_id_path(run.pos(d.p),target).slice(1):
					path.append(run.tile(v.x,v.y))
		elif key==KEY_H or (click and m.y>540 and m.x>813):
			choose(3)
		elif d.cleared and (key==KEY_ENTER or (click and m.y>540 and m.x>640)):
			choose(0)
		return
	if key and e.echo:
		return
	if d.mode in ["win","lost"]:
		if key==KEY_ENTER or (click and Rect2(370,350,220,48).has_point(m)):
			choose(0)
	elif key>=KEY_1 and key<=KEY_4:
		choose(key-KEY_1)
	elif click and d.mode=="fight" and m.y>510 and m.y<585:
		choose(int(m.x/240))
	elif click and d.mode=="gift" and m.y>245 and m.y<365 and m.x>90 and m.x<870:
		choose(int((m.x-90)/260))

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),Color(color))

func text(x,y,value,size=18,color=IVORY):
	draw_string(font,Vector2(x,y),str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color))

func button(x,y,w,h,title,accent=GOLD):
	var hover=Rect2(x,y,w,h).has_point(get_local_mouse_position())
	box(x,y,w,h,"49415e" if hover else "302d48")
	box(x,y+h-3,w,3,accent)
	text(x+14,y+int(h/2)+6,title,17,accent)

func sprite(rows,x,y,z,c=ROSE):
	var colors={"c":c,"k":"19172c","r":"eb465a","w":IVORY,"y":GOLD,"b":"454377","f":"ffbf91","o":"994532","m":MINT}
	var start=x-int(rows[0].length()*z/2.0)
	for outline in [true,false]:
		for j in rows.size():
			for i in rows[j].length():
				var v=rows[j][i]
				if colors.has(v):
					if outline:
						box(start+i*z-2,y+j*z-2,z+4,z+4,"18152c")
					else:
						box(start+i*z,y+j*z,z,z,colors[v])

func scene():
	var d=run.d
	var tint=accents[d.depth]
	for p in 450:
		var v=run.pos(p)
		var x=v.x*32
		var y=60+v.y*32
		var n=(p*773+int(d.world)+p*p*13)%137
		if run.ground.has(p):
			box(x,y,32,32,"383449")
			box(x,y,30,30,["676278","74697c","716578"][n%3])
			box(x,y,30,2,"8e8090")
			box(x+4+n%12,y+10,8,2,"57536c")
			if not run.ground.has(p-30):
				box(x,y,32,6,"29253b77")
			if n%4==1:
				box(x+18,y+18,5,3,tint)
		elif run.ground.has(p+30):
			box(x,y,32,32,"33273f")
			box(x,y+4,30,10,"51445f")
			box(x,y+16,14,12,"453752")
			box(x+16,y+16,14,12,"453752")
			box(x,y,32,4,tint)
			if n%4==0:
				box(x+9,y+8,14,20,"be4e4c")
				box(x+11,y+8,10,16,GOLD)
				box(x+7,y+6,18,4,"241d31")
				box(x+8,y+26,16,4,"241d31")
		else:
			box(x,y,32,32,"17192f")
			for i in 9:
				var a=x+(i*9+n)%24
				var b=y+(n*i+7*i)%26
				box(a,b,10,6,["21243f","282744","362d51"][i%3])
			if n%5==0:
				box(x+10,y+10,10,4,tint)
				box(x+12,y+6,4,12,tint)
	for p in path:
		var v=run.pos(p)
		box(v.x*32+14,v.y*32+74,5,5,MINT)
	for k in d.objects:
		var v=run.pos(int(k))
		var x=v.x*32+16
		var y=v.y*32+60
		var bob=round(sin(clock*3+v.x)*2)
		box(x-14,y+24,28,6,"18152c88")
		match d.objects[k]:
			"mob": sprite(LITTLE,x,y+6+bob,3,tint)
			"spring": sprite(SPRING,x,y+4,3)
			"box": sprite(BOX,x,y+4,3)
			"bell": sprite(BELL,x,y+bob,3)
			"boss","exit":
				box(x-20,y-4,40,34,"3f243a")
				box(x-24,y-8,48,6,"db5646")
				box(x-32,y-14,64,6,GOLD)
				box(x-22,y,5,30,"fc6550")
				box(x+17,y,5,30,"fc6550")
				sprite(SHADE if not d.cleared else BELL,x,y-6+bob,3,tint)
	var at=run.pos(d.p)*32+Vector2i(16,60)
	box(at.x-16,at.y+26,32,6,"211833")
	sprite(HERO,at.x,at.y-10,3)
	text(at.x-16,at.y-14,"阿澪",15,GOLD)
	box(0,540,960,60,"19182b")
	text(24,577,d.msg,16)
	if d.cleared:
		button(650,550,150,40,"前往下一层",MINT)
	button(818,550,128,40,"药草  × %d"%d.tea,MINT)

func fight():
	var d=run.d
	var tint=accents[d.depth]
	for i in 16:
		box(0,60+i*24,960,24,Color("292543").lerp(Color(tint),i/20.0))
	for i in 64:
		box((i*173)%960,65+i*i%172,3,3,IVORY)
	draw_circle(Vector2(476,226),90,Color("ffe2ad"))
	for j in 3:
		for i in 120:
			var y=round((258+j*40+sin(i*0.12+j*7)*48+cos(i*0.34)*16)/6)*6
			box(i*8,y,8,442-y,["684662","423250","282338"][j])
	for i in 20:
		box(i*48,384,46,40,"584452")
		box(i*48,384,46,5,"ba8279")
	var jump=int(flash*210)
	sprite(HERO,204+jump,246,10)
	sprite(SHADE if d.enemy>=5 else LITTLE,718,226+round(sin(clock*3)*5),13,tint)
	box(556,80,380,111,"18152cea")
	text(574,110,run.foe()[0]+"   %d / %d"%[d.life,run.foe()[1]],22)
	text(574,143,"护甲 %d    预兆  %s"%[d.armor,"蓄力" if run.intent()==0 else "攻击 %d"%run.intent()],19,ROSE)
	text(574,173,"破防中 · 下击双倍" if not d.armor else "月华  %d / 3"%d.energy,17,MINT)
	text(26,472,d.msg,20)
	var actions=["1    铃击     +1 月华","2    满月     需 3 月华","3    格挡     +2 月华","4    药草     × %d"%d.tea]
	for i in 4:
		button(i*240+10,512,220,66,actions[i],MINT if i==1 and d.energy>=3 else GOLD)

func _draw():
	if run.d.is_empty():
		return
	var d=run.d
	box(0,0,960,600,"171629")
	if d.mode=="fight":
		fight()
	else:
		scene()
	for i in 32:
		box(int(i*173+clock*19)%960,60+int(i*37+clock*28)%474,6,3,accents[d.depth])
	box(0,0,960,60,"19182b")
	text(20,39,"月落铃途",24,GOLD)
	text(163,38,"第 %d 层   %s"%[d.depth+1,run.book.lands[d.depth]],20)
	box(374,25,160,10,"41374c")
	box(374,25,160*d.hp/d.maxhp,10,ROSE)
	text(548,37,"%d / %d"%[d.hp,d.maxhp],17)
	text(668,37,"攻击 %d    胜场 %d"%[d.atk,d.wins],17,MINT)
	button(890,10,62,40,"菜单")
	if pause_menu or d.mode in ["gift","win","lost"]:
		box(0,0,960,600,"121021da")
		if pause_menu:
			text(395,207,"月落铃途",34,GOLD)
			text(315,266,"击败钟楼守护者，寻回失落的铃音。")
			button(243,318,148,48,"声音  "+("关" if muted else "开"))
			button(407,318,146,48,"继续旅程")
			button(569,318,146,48,"重新开局")
		elif d.mode=="gift":
			text(362,189,"选择一份月神祝福",28,GOLD)
			for i in 3:
				var g=run.book.gifts[int(d.options[i])]
				button(94+i*260,245,250,120,str(i+1)+"     "+g[0])
				text(108+i*260,344,g[1],16,MINT)
		else:
			text(380,190,"钟鸣 · 归乡" if d.mode=="win" else "铃声渐远",34,GOLD)
			text(288,251,"“姐姐，我听见了。”  两人的影子走进晨光。" if d.mode=="win" else "钟楼的灯火熄灭了。新的月亮仍会升起。")
			text(318,303,"第 %d 层      %d 步      战胜 %d 名敌人"%[d.depth+1,d.steps,d.wins],19,MINT)
			button(370,350,220,48,"           再次启程")
