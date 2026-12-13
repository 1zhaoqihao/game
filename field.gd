extends Node2D

const World=preload("res://world.gd")
const Art=preload("res://art.gd")
var profile=preload("res://profile.gd").new()
const ORIGIN=Vector2(480,324)
const GOLD="ffdf91"
const MINT="76ffe1"
const PINK="ff6d83"
const DARK="141b2ee9"
var w=World.new()
var font=SystemFont.new()
var paused=false
var settings=ConfigFile.new()
var volume=80
var atlas={}
var tones=[]
var timer=0.0
var demo=false
var big=false
var colors=["f68baa","65e7b4","ff955f","a3e5ff"]
var noise=FastNoiseLite.new()

func _ready():
	font.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	noise.frequency=0.004
	if "--qa-smoke" in OS.get_cmdline_user_args():
		demo=true
		profile.base="user://smoke_"+str(Time.get_ticks_usec())
		profile.legacy=profile.base+".old"
		w.tick(0.016,Vector2.RIGHT)
		w.strike(true,Vector2.ZERO)
		w.herbs=12
		var check=World.new()
		if profile.write(w):
			profile.restore(check)
			if check.herbs==12 and check.p.distance_to(w.p)<0.001:
				print("PASS runtime")
			DirAccess.remove_absolute(profile.base+".json")
		get_tree().quit()
		return
	demo="--preview" in OS.get_cmdline_user_args()
	if not demo:
		settings.load("user://settings.cfg")
		volume=clampi(int(settings.get_value("audio","volume",80)),0,100)
		apply_settings()
		profile.restore(w)
	for freq in [450,270,820,128,990]:
		var player=AudioStreamPlayer.new()
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var bytes=PackedByteArray()
		bytes.resize(17640)
		for i in 8820:
			var t=i/22050.0
			bytes.encode_s16(i*2,int(5500*sin(TAU*t*freq*(1.0-t))*exp(-13*t)))
		wav.data=bytes
		player.stream=wav
		add_child(player)
		tones.append(player)
	if demo:
		await RenderingServer.frame_post_draw
		snap("fields")
		w.p+=Vector2(100,0)
		w.strike(false,Vector2.RIGHT)
		w.swing=0.062
		w.mobs[5].wind=0.75
		w.mobs[5].target=w.p
		await RenderingServer.frame_post_draw
		snap("action")
		get_tree().quit()

func snap(file):
	var image=get_viewport().get_texture().get_image()
	if image and image.get_width()>0 and image.save_png("user://qa_"+file+".png")==OK:
		print("Captured ",file)

func apply_settings():
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume/100.0,0.001)))
	var full=settings.get_value("video","fullscreen",false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)

func adjust(key):
	if key==KEY_F:
		settings.set_value("video","fullscreen",not settings.get_value("video","fullscreen",false))
	else:
		volume=clampi(volume+(10 if key==KEY_RIGHT else -10),0,100)
		settings.set_value("audio","volume",volume)
	apply_settings()
	tones[1].play()
	if settings.save("user://settings.cfg")!=OK:
		profile.status="保存失败，请检查设置文件权限"

func save():
	if demo or profile.locked:
		return
	if not profile.write(w):
		profile.status="保存失败，请检查磁盘空间或目录权限"
	elif profile.status.begins_with("保存失败"):
		profile.status=""
	w.dirty=false
	timer=0

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		save()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not demo:
		paused=true

func down(a,b):
	return int(Input.is_key_pressed(a) or Input.is_key_pressed(b))

func direction():
	return Vector2(down(KEY_D,KEY_RIGHT)-down(KEY_A,KEY_LEFT),down(KEY_S,KEY_DOWN)-down(KEY_W,KEY_UP))

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			paused=not paused
			big=false
		elif paused and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_F]:
			adjust(e.keycode)
		elif e.keycode==KEY_M and not paused:
			big=not big
		elif not paused and not big:
			match e.keycode:
				KEY_SPACE:w.roll(direction())
				KEY_K:w.strike(true,Vector2.ZERO)
				KEY_L:w.strike(true,Vector2.ZERO,true)
				KEY_H:w.heal()
				KEY_ENTER:
					if w.hp<=0:
						w.revive()
	if e is InputEventMouseButton and e.pressed and not paused and not big:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			w.roll(direction())

func _physics_process(dt):
	queue_redraw()
	if paused or big or demo:
		return
	w.tick(dt,direction())
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		w.strike(false,(get_local_mouse_position()-ORIGIN)/Vector2(1,0.62))
	elif Input.is_key_pressed(KEY_J):
		w.strike(false,Vector2.ZERO)
	if w.sound>=0:
		tones[w.sound].play()
		w.sound=-1
	timer+=dt
	if w.dirty or timer>5:
		save()

func ground(a):
	return noise.get_noise_2dv(a)*34

func screen(a):
	return (ORIGIN+(a-w.p)*Vector2(1,0.62)+Vector2.UP*(ground(a)-ground(w.p))).round()

func rect(x,y,width,height,c):
	draw_rect(Rect2(x,y,width,height),Color(c))

func label(x,y,s,size=16,c="fff5db"):
	draw_string(font,Vector2(x+1,y+2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("11202c"))
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))

func disk(a,r,c):
	draw_set_transform(a,0,Vector2(1,0.62))
	draw_circle(Vector2.ZERO,r,Color(c))
	draw_set_transform(Vector2.ZERO)

func sprite(rows,q,size,tint,flip=false,flash=false):
	var code=str(rows)+tint+str(flash)
	if not atlas.has(code):
		var img=Image.create(18,rows.size()+2,false,Image.FORMAT_RGBA8)
		var colors={"c":tint,"k":"19172c","r":"eb465a","w":"fff8dd","y":GOLD,"b":"454377","f":"ffbf91","o":"994532","m":MINT}
		for outline in [true,false]:
			for y in rows.size():
				for x in rows[y].length():
					var ch=rows[y][x]
					if colors.has(ch):
						if outline:
							img.fill_rect(Rect2i(x,y,3,3),Color("151629"))
						else:
							img.set_pixel(x+1,y+1,Color.WHITE if flash else Color(colors[ch]))
		atlas[code]=ImageTexture.create_from_image(img)
	draw_set_transform(q,0,Vector2(-1 if flip else 1,1)*size)
	draw_texture(atlas[code],Vector2(-int(rows[0].length()/2.0)-1,-rows.size()-1))
	draw_set_transform(Vector2.ZERO)

func terrain():
	rect(0,0,960,600,"285b59")
	var base=(w.p/48).floor()
	for j in range(-13,14):
		for i in range(-11,12):
			var a=(base+Vector2(i,j))*48
			var q=screen(a)
			var n=abs(int(a.x/48)*179+int(a.y/48)*439)%113
			var road=abs(a.y-a.x-80)<95 or abs(a.y+a.x)<80
			var c=Color(["458567","237267","a16a45","9ac0c6"][w.zone(a)])
			if road:
				c=Color("c4a26f")
			if max(abs(a.x),abs(a.y))>=w.LIMIT:
				c=Color("255274")
				road=true
			var hue=noise.get_noise_2dv(a*1.4)*0.22
			rect(q.x,q.y,49,52,c.lightened(hue))
			for b in 6:
				var x=q.x+(n+b*31)%45
				var y=q.y+(n*b+9*b)%28
				rect(x,y,8,3,c.lightened(hue+0.13))
				if not road:
					rect(x+3,y-4,3,6,c.lightened(hue+0.25))
					if (n+b)%9==0:
						rect(x+2,y-6,4,4,"ffe3bd")

func prop(a,kind):
	var q=screen(a)
	var x=q.x
	var y=q.y
	var z=w.zone(a)
	var tint=colors[z]
	if kind=="tree":
		var fade=abs(x-480)<105 and y>315 and y<565
		for m in w.mobs:
			if m.hp>0 and abs(m.p.x-a.x)<105 and a.y>m.p.y and a.y-m.p.y<340:
				fade=true
				break
		var alpha="44" if fade else "ff"
		rect(x-15,y-105,31,107,"442f41"+alpha)
		rect(x-9,y-96,8,94,"986049"+alpha)
		for side in [-1,1]:
			draw_line(q+Vector2(0,-48),q+Vector2(side*46,-100),Color("513542"+alpha),12)
		for i in 62:
			var u=posmod(i*43+i*i*3+int(a.x),121)-60
			var v=posmod(i*37+i*i*5,80)
			var col=Color(tint+alpha).darkened(0.49-v*0.007+sin(i)*0.08)
			var top=y-95-v+abs(u)*0.58
			rect(x+u-18,top,36,14,col)
			rect(x+u-12,top-6,24,26,col)
			rect(x+u-7,top-9,13,5,col.lightened(0.26))
			rect(x+u+9,top-4,5,5,col.lightened(0.4))
	elif kind=="rock":
		rect(x-30,y-24,60,26,"384755")
		rect(x-22,y-33,46,24,"69797b")
		rect(x-19,y-35,39,8,"aabb94")
	elif kind=="lamp":
		rect(x-6,y-53,12,53,"453449")
		rect(x-13,y-55,26,24,"d5563c")
		rect(x-8,y-54,16,21,"ffe49c")
		rect(x-20,y-61,40,8,"30283e")
		for r in [46,32,22]:
			draw_circle(q+Vector2.UP*44,r,Color("ffb34317"))
	elif kind=="gate":
		for k in [-72,72]:
			rect(x+k-10,y-148,20,148,"9f2d36")
			rect(x+k-7,y-140,8,134,"fa6340")
			rect(x+k-13,y-24,26,25,"25283a")
		rect(x-106,y-112,212,11,"b53932")
		rect(x-119,y-147,238,18,"dd4231")
		rect(x-128,y-157,256,12,"242537")
		rect(x-12,y-135,24,35,GOLD)
		for k in [-46,-21,21,46]:
			rect(x+k,y-101,6,18,"ffedce")
	else:
		sprite(Art.BOX,q,4,GOLD)

func actor(m):
	var hero=m==null
	var a=w.p if hero else m.p
	var q=screen(a)
	if hero:
		var bob=abs(sin(w.time*13))*6 if w.moving else 0
		if w.dash>0:
			for i in 4:
				disk(screen(w.p-w.face*i*23),17,"94ffff66")
		sprite(Art.HERO,q-Vector2(0,bob),4,PINK,w.face.x<0,w.immune>0 and int(w.time*15)%3==0)
		if w.swing>0:
			var angle=w.face.angle()
			var turn=(1-w.swing/0.23)*2.6-1.3
			var tip=Vector2.from_angle(angle+turn)*89*Vector2(1,0.62)
			draw_line(q-Vector2(0,24),q+tip-Vector2(0,24),Color.WHITE,5)
			draw_set_transform(q-Vector2(0,22),0,Vector2(1,0.62))
			for i in 6:
				draw_arc(Vector2.ZERO,121-i*5,angle-1.35,angle+turn+0.2,40,Color("fff9cf" if i==0 else "75ffea88"),6)
			draw_set_transform(Vector2.ZERO)
	else:
		var boss=m.type==3
		var rows=[Art.LITTLE,Art.SHADE,Art.BELL,Art.BOSS][m.type]
		var size=[4,4,4,7][m.type]
		var tint=colors[m.z] if boss else ["67d7ef","fa7b70","f3d571"][m.type]
		sprite(rows,q-Vector2(0,4+sin(w.time*5+a.x)*4),size,tint,a.x<w.p.x,m.flash>0)
		var y=q.y-rows.size()*size-24
		rect(q.x-28,y,56,6,"281831")
		rect(q.x-27,y+1,54*m.hp/m.max,4,PINK)
		if boss:
			label(q.x-24,y-8,w.BOSSES[m.z]+(" · 狂怒" if m.hp*2<=m.max else ""),17,GOLD)

func _draw():
	terrain()
	var entries=[[w.p,"hero",null]]
	for item in w.props:
		if Rect2(-130,-20,1220,820).has_point(screen(item[0])):
			entries.append([item[0],item[1],null])
	for a in w.chests:
		if a.distance_to(w.p)<820:
			entries.append([a,"box",null])
	for m in w.mobs:
		if m.hp>0 and m.p.distance_to(w.p)<825:
			entries.append([m.p,"enemy",m])
			if m.wind>0:
				disk(screen(m.target),w.radius(m),"fb264282")
				draw_set_transform(screen(m.target),0,Vector2(1,0.62))
				draw_arc(Vector2.ZERO,w.radius(m),0,TAU,64,Color("ffaf96"),3)
				draw_arc(Vector2.ZERO,w.radius(m)*m.wind/m.get("duration",0.83),0,TAU,56,Color("ffecdf"),2)
				draw_set_transform(Vector2.ZERO)
	entries.sort_custom(func(a,b):return a[0].y<b[0].y)
	for e in entries:
		disk(screen(e[0]),65 if e[1]=="tree" else 25,"18224166")
	for e in entries:
		if e[1] in ["hero","enemy"]:
			actor(e[2])
		else:
			prop(e[0],e[1])
	if w.pulse>0:
		draw_set_transform(ORIGIN,0,Vector2(1,0.62))
		draw_circle(Vector2.ZERO,205,Color("64faff40"))
		draw_arc(Vector2.ZERO,205*(1-w.pulse/0.4),0,TAU,72,Color(MINT),10)
		draw_set_transform(Vector2.ZERO)
	if w.burst>0:
		rect(0,0,960,600,"1b113d55")
		for i in 24:
			var a=Vector2.from_angle(i*2.4)*Vector2(1,0.62)*sqrt(i/24.0)*320
			var fall=posmod(int(1200*w.burst)+i*79,360)
			var end=ORIGIN+a+Vector2(fall*0.45,-fall)
			draw_line(end,end+Vector2(36,-80),Color("ffa2dbbb"),12)
			draw_line(end,end+Vector2(27,-60),Color("ffffcc"),4)
	for i in 42:
		var x=fmod(i*111+w.time*38,960)
		var y=fmod(i*i*59+w.time*26,600)
		rect(x,y,6,3,colors[w.zone(w.p)])
	for n in w.notices:
		var q=screen(n[0])
		label(q.x-16,q.y-112+n[3]*42,n[1],20,n[2])
	hud()
	if profile.status!="" and (profile.locked or profile.status.begins_with("保存失败") or w.time<5):
		label(275,494,profile.status,17,GOLD)

func hud():
	rect(18,16,300,78,DARK)
	label(32,45,"阿澪  Lv.%d"%w.level,20,GOLD)
	label(190,45,"%d / %d"%[w.hp,w.max_hp()],17)
	rect(32,55,270,10,"4a3852")
	rect(32,55,270*w.hp/w.max_hp(),10,PINK)
	rect(32,73,270,5,"445268")
	rect(32,73,270*w.xp/w.need(),5,MINT)
	rect(18,95,150,30,DARK)
	label(27,116,"L   千樱   %d%%"%w.spirit,15,GOLD if w.spirit==100 else "e9beec")
	label(438,43,w.NAMES[w.zone(w.p)],23)
	rect(18,538,214,46,DARK)
	label(32,568,"净化四境   %d / 4    击败 %d"%[w.won.size(),w.kills],16,GOLD)
	var titles=["J   连斩","K   月华","空格   闪避","H   药草 ×%d"%w.herbs]
	for i in 4:
		var x=438+i*127
		var cd=[w.wait,w.skill_cd,w.dodge_cd,0][i]
		rect(x,538,118,46,DARK)
		rect(x,581,118*(1-cd/[0.42,4.0,0.85,1.0][i]),3,MINT)
		label(x+10,567,titles[i] if cd<=0 or i==0 else "%.1f 秒"%cd,16)
	if paused or big or w.hp<=0:
		rect(0,0,960,600,"101526ad")
	var width=420 if big else 124
	var corner=Vector2(270,90) if big else Vector2(808,22)
	draw_rect(Rect2(corner-Vector2.ONE*4,Vector2.ONE*(width+8)),Color(DARK))
	for i in 4:
		var off=Vector2(i%2,int(i/2.0))*width/2
		draw_rect(Rect2(corner+off,Vector2.ONE*width/2),Color(colors[i]+"44"))
		var q=corner+(w.ALTARS[i]/5600+Vector2.ONE*0.5)*width
		disk(q,7,MINT if i in w.won else GOLD)
		if big:
			label(q.x-30,q.y+28,w.NAMES[i])
	if big:
		for a in w.chests:
			var q=corner+(a/5600+Vector2.ONE*0.5)*width
			rect(q.x,q.y,5,5,GOLD)
	draw_circle(corner+(w.p/5600+Vector2.ONE*0.5)*width,5,Color.WHITE)
	if w.hp<=0:
		label(325,310,"力竭   ·   回车返回樱川原",27,GOLD)
	elif paused:
		label(360,295,"旅途暂停   ·   Esc 继续",24,GOLD)
		label(345,340,"攻击 %d     经验 %d / %d"%[16+3*(w.level-1)+w.bonus,w.xp,w.need()])
		label(345,378,"音量  ◀  %d%%  ▶     F  %s"%[volume,"切换窗口" if settings.get_value("video","fullscreen",false) else "切换全屏"],17,MINT)
