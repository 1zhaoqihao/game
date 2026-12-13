extends RefCounted

var book = JSON.parse_string(FileAccess.get_file_as_string("res://data/book.json"))
var d = {}
var ground = {}
var rng = RandomNumberGenerator.new()
var grid = AStarGrid2D.new()

func begin(number):
	d = {"world":number,"depth":0,"hp":book.life,"maxhp":book.life,"atk":book.power,
		"tea":book.herbs,"moon":0,"echo":0,"start":0,"mode":"walk","wins":0,"steps":0}
	generate()

func tile(x,y):
	return x + 30*y

func pos(p):
	return Vector2i(int(p)%30,int(p/30.0))

func generate():
	rng.seed = int(d.world)+int(d.depth)*131
	ground.clear()
	var rooms = []
	for i in 9:
		var x = 4+i%3*10+rng.randi_range(-1,1)
		var y = 2+int(i/3.0)*5
		var w = rng.randi_range(2,3)
		for a in range(-w,w+1):
			for b in range(-1,2):
				ground[tile(x+a,y+b)] = true
		var c = tile(x,y)
		rooms.append(c)
		if i>0:
			var left = i%3!=0
			var up = i>=3
			var both = rng.randf()<0.4
			if left and (not up or both or rng.randf()<0.5):
				for p in range(rooms[i-1],c):
					ground[p]=true
			elif left:
				both=true
			if up and (not left or both):
				var q = rooms[i-3]
				for p in range(q,q+151,30):
					ground[p]=true
				for p in range(min(q+150,c),max(q+150,c)+1):
					ground[p]=true
	grid.region=Rect2i(0,0,30,15)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for i in 450:
		grid.set_point_solid(pos(i),not ground.has(i))
	d.p=rooms[0]
	d.gate=rooms[8]
	d.cleared=false
	d.objects={str(d.gate):"boss"}
	var pool=["mob","mob","mob","box","box","spring","bell"]
	for i in range(1,8):
		d.objects[str(rooms[i])]=pool.pop_at(rng.randi_range(0,pool.size()-1))
	d.msg=book.story[d.depth]
	d.mode="walk"

func restore(data):
	d=data.duplicate(true)
	for k in d:
		if typeof(d[k])==TYPE_FLOAT:
			d[k]=int(d[k])
	var saved=d.duplicate(true)
	generate()
	d=saved

func gift():
	var r=RandomNumberGenerator.new()
	r.seed=int(d.world)+int(d.depth)*991+int(d.p)*17
	var choices=[0,1,2,3,4,5]
	d.options=[]
	for i in 3:
		d.options.append(choices.pop_at(r.randi_range(0,choices.size()-1)))
	d.mode="gift"

func heal(n):
	d.hp=min(d.maxhp,d.hp+n)

func walk(delta):
	if d.mode!="walk" or delta not in [-1,1,-30,30] or not ground.has(d.p+delta):
		return
	if pos(d.p).distance_to(pos(d.p+delta))!=1:
		return
	d.p+=delta
	d.steps+=1
	var k=str(d.p)
	match d.objects.get(k,""):
		"mob","boss":
			d.enemy=int(d.depth)+(5 if d.p==d.gate else 0)
			d.life=foe()[1]
			d.armor=foe()[2]
			d.turn=0
			d.energy=min(book.charge,d.start)
			d.mode="fight"
			d.msg="击碎护甲能打断敌招，下一击伤害翻倍。"
		"box":
			d.objects.erase(k)
			gift()
		"spring":
			d.objects.erase(k)
			heal(book.rest)
			d.tea+=1
			d.msg="山泉恢复体力，获得一株药草。"
		"bell":
			d.objects.erase(k)
			d.atk+=1
			d.msg="拾得遗铃，攻击永久提升 1 点（本局）。"
		"exit":
			d.depth+=1
			heal(book.rest)
			generate()

func foe():
	return book.foes[d.enemy]

func intent():
	var seq=foe()[3]
	var hit=seq[int(d.turn)%seq.size()]
	if d.enemy==9 and d.life<=foe()[1]/2:
		hit+=5
	return hit

func action(i):
	if d.mode=="gift" and i in [0,1,2]:
		var pick=int(d.options[i])
		match pick:
			0: d.atk+=2
			1:
				d.maxhp+=12
				heal(12)
			2: d.moon+=8
			3: d.echo+=4
			4: d.tea+=2
			5: d.start=min(3,d.start+1)
		d.mode="walk"
		d.msg="获得「"+book.gifts[pick][0]+"」   "+book.gifts[pick][1]
		if d.cleared:
			d.msg+="     再次踏入钟楼即可下行。"
		return
	if i==3 and d.mode in ["walk","fight"]:
		if d.tea<=0 or d.hp>=d.maxhp:
			d.msg="药草不足或体力已满。"
			return
		d.tea-=1
		heal(book.heal)
		d.msg="服下药草，回复体力。"
	if d.mode!="fight" or i not in [0,1,2,3]:
		return
	var damage=0
	var hit=intent()
	if i==0:
		damage=d.atk
		d.energy=min(book.charge,d.energy+1)
	elif i==1:
		if d.energy<book.charge:
			d.msg="月华不足，普攻或格挡可以蓄力。"
			return
		d.energy=0
		damage=d.atk*2+d.moon
	elif i==2:
		hit=max(0,hit-book.guard)
		d.energy=min(book.charge,d.energy+2)
	if damage>0:
		if d.armor==0:
			damage*=2
			d.armor=foe()[2]
		else:
			d.armor=max(0,d.armor-(2 if i==1 else 1))
			if d.armor==0:
				hit=0
		d.life-=damage
	if d.life<=0:
		d.wins+=1
		heal(d.echo)
		d.mode="walk"
		d.objects.erase(str(d.p))
		d.msg="战胜"+foe()[0]+"，获得一株药草。"
		d.tea+=1
		if d.enemy>=5:
			d.cleared=true
			d.objects[str(d.p)]="exit"
			if d.enemy==9:
				d.mode="win"
			else:
				gift()
		return
	d.hp=max(0,d.hp-hit)
	d.turn+=1
	d.msg="造成 %d 点伤害    受到 %d 点伤害"%[damage,hit]
	if d.armor==0:
		d.msg+="    破防！下一击双倍"
	if d.hp<=0:
		d.mode="lost"
