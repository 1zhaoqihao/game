extends RefCounted

const LIMIT=2800
const NAMES=["樱川原","苍竹岭","红叶谷","白霜境"]
const BOSSES=["春岚","竹隐","绯夜","霜王"]
const ALTARS=[Vector2(-1870,-1700),Vector2(1980,-1820),Vector2(-2010,1740),Vector2(1840,1920)]
var p=Vector2(-440,-360)
var face=Vector2.RIGHT
var mobs=[]
var chests=[]
var won=[]
var hp=100
var xp=0
var level=1
var herbs=3
var kills=0
var bonus=0
var swing=0.0
var wait=0.0
var dash=0.0
var dodge_cd=0.0
var skill_cd=0.0
var pulse=0.0
var immune=0.0
var combo=0
var chain=0.0
var time=0.0
var moving=false
var notices=[]
var sound=-1
var spirit=0
var burst=0.0
var ready=false
var dirty=false
var props=[]
var rocks=[]
var guardians=JSON.parse_string(FileAccess.get_file_as_string("res://data/guardians.json"))

func zone(a):
	return int(a.x>=0)+2*int(a.y>=0)

func max_hp():
	return 100+12*(level-1)

func need():
	return 30+10*(level-1)

func spawn(a,kind):
	var z=zone(a)
	var life=[38,58,78,300][kind]+z*12
	if kind==3:
		life=int(guardians[z].hp)
	mobs.append({"p":a,"home":a,"type":kind,"z":z,"hp":life,"max":life,"cd":0.0,"wind":0.0,"target":a,"flash":0.0,"respawn":0.0})

func _init():
	var rng=RandomNumberGenerator.new()
	rng.seed=729
	for i in 4:
		spawn(ALTARS[i],3)
		props.append([ALTARS[i]+Vector2.UP*160,"gate"])
	spawn(p+Vector2(206,8),0)
	spawn(p+Vector2(325,-130),1)
	for i in 96:
		var a=Vector2(rng.randi_range(-2650,2650),rng.randi_range(-2650,2650))
		if a.distance_to(p)>500:
			spawn(a,rng.randi_range(0,2))
	chests.append(p+Vector2(-220,-120))
	for i in 26:
		chests.append(Vector2(rng.randi_range(-2580,2580),rng.randi_range(-2580,2580)))
	props.append([p+Vector2(0,-250),"gate"])
	for i in 860:
		var a=Vector2(rng.randi_range(-2900,2900),rng.randi_range(-2900,2900))
		if a.distance_to(p)<185 or abs(a.y-a.x-80)<90 or abs(a.x+a.y)<90 or abs(a.x-p.x)<125 and abs(a.y-p.y)<360:
			continue
		var kind=["tree","tree","rock","lamp"][i%4]
		props.append([a,kind])
		if kind in ["tree","rock"]:
			rocks.append(a)

func note(a,s,color):
	notices.append([a,s,color,1.1])

func gain(n):
	xp+=n
	while xp>=need():
		xp-=need()
		level+=1
		hp=max_hp()
		note(p+Vector2.UP*65,"升级！  Lv.%d"%level,"ffda79")
		sound=4
	dirty=true

func strike(special,aim,ultimate=false):
	if ultimate and spirit<100:
		return
	if hp<=0 or dash>0 or wait>0 or (special and skill_cd>0 and not ultimate):
		return
	ready=true
	var reach=205 if special else 123
	var nearest=reach+20
	if aim.length()>0.1:
		face=aim.normalized()
	elif not special:
		for m in mobs:
			var dist=m.p.distance_to(p)
			if m.hp>0 and dist<nearest and dist>0.01:
				nearest=dist
				face=p.direction_to(m.p)
	if ultimate:
		spirit=0
		burst=0.65
		immune=0.7
		reach=320
		note(p+Vector2.UP*90,"奥义 · 千樱流星","ffe589")
	elif special:
		pulse=0.38
		skill_cd=4.0
	else:
		combo=(combo+1)%3 if chain>0 else 0
		chain=0.72
		swing=0.23
	wait=0.42 if special or combo==2 else 0.28
	sound=2 if special else 0
	for m in mobs:
		if m.hp<=0 or m.p.distance_to(p)>reach:
			continue
		if not special and p.distance_to(m.p)>24 and face.dot(p.direction_to(m.p))<0.05:
			continue
		var damage=(16+3*(level-1)+bonus)*(3 if special else (2 if combo==2 else 1))
		if ultimate:
			damage=(16+3*(level-1)+bonus)*6
		else:
			spirit=min(100,spirit+10)
		m.hp-=damage
		m.flash=0.13
		note(m.p,str(damage),"ffdb80" if special else "ffffff")
		if m.type!=3:
			m.p=bound(m.p+p.direction_to(m.p)*14)
		if m.hp<=0:
			kills+=1
			m.respawn=32.0
			if m.type==3:
				won.append(m.z)
				note(p,"四境安宁 · 自由探索" if won.size()==4 else BOSSES[m.z]+" 已净化","ffe895")
			if kills%3==0:
				herbs+=1
			gain([15,21,30,85][m.type])

func roll(dir):
	if dodge_cd>0 or hp<=0:
		return
	if dir.length()>0:
		face=dir.normalized()
	ready=true
	dash=0.18
	dodge_cd=0.85
	immune=0.32
	sound=1

func bound(a):
	return a.clamp(Vector2.ONE*-LIMIT,Vector2.ONE*LIMIT)

func heal():
	if herbs>0 and hp>0 and hp<max_hp():
		hp=min(max_hp(),hp+55)
		herbs-=1
		dirty=true
		sound=4

func revive():
	ready=false
	p=Vector2(-440,-360)
	hp=max_hp()
	immune=3
	for m in mobs:
		m.p=m.home
		m.wind=0
		if m.hp>0:
			m.hp=m.max
	dirty=true

func tick(dt,dir):
	if hp<=0:
		return
	time+=dt
	if not ready and dir.is_zero_approx():
		return
	ready=true
	for key in ["swing","wait","dash","immune","chain","pulse","dodge_cd","skill_cd","burst"]:
		set(key,maxf(0,get(key)-dt))
	moving=dir.length()>0
	if moving and dash<=0 and swing<=0:
		face=dir.normalized()
	p=bound(p+(face*880 if dash>0 else dir.normalized()*245)*dt)
	for a in rocks:
		if a.distance_squared_to(p)<1100:
			p=bound(a+a.direction_to(p)*34)
	for a in chests:
		if a.distance_to(p)<55:
			chests.erase(a)
			herbs+=1
			bonus+=1
			note(p,"遗宝 · 攻击 +1   药草 +1","ffdb80")
			sound=4
			dirty=true
			break
	for n in notices.duplicate():
		n[3]-=dt
		if n[3]<=0:
			notices.erase(n)
	for m in mobs:
		if m.hp<=0:
			if m.type!=3:
				m.respawn-=dt
				if m.respawn<=0 and p.distance_to(m.home)>400:
					m.hp=m.max
					m.p=m.home
					m.wind=0
			continue
		m.cd=maxf(0,m.cd-dt)
		m.flash=maxf(0,m.flash-dt)
		var dist=m.p.distance_to(p)
		var boss=m.type==3
		var spec=guardians[m.z]
		var rage=boss and m.hp*2<=m.max
		if m.wind>0:
			m.wind-=dt
			if m.wind<=0:
				m.cd=spec.cooldown*(0.6 if rage else 1.0) if boss else 1.15
				if m.type==3 and m.z==1:
					m.p=m.target.move_toward(m.p,45)
				if immune<=0 and p.distance_to(m.target)<radius(m):
					var hit=int(spec.hit)+(6 if rage else 0) if boss else [8,12,14][m.type]+m.z*2
					hp=max(0,hp-hit)
					immune=0.55
					sound=3
					note(p,"−%d"%hit,"ff7777")
					dirty=true
		elif dist<(spec.reach if boss else [62,76,255][m.type]) and m.cd<=0:
			m.wind=spec.wind if boss else [0.55,0.47,0.83][m.type]
			m.duration=m.wind
			m.target=m.p if m.type==3 and m.z in [0,2] else p
		elif dist<365 and dist>52 and m.p.distance_to(m.home)<680:
			m.p+=m.p.direction_to(p)*[90,132,68,107][m.type]*dt
		elif dist>=365 or m.p.distance_to(m.home)>=680:
			m.p=m.p.move_toward(m.home,dt*75)

func radius(m):
	return guardians[m.z].radius if m.type==3 else [58,72,92][m.type]

func save_data():
	return [p.x,p.y,hp,xp,level,herbs,kills,bonus,won,chests.map(func(a):return [a.x,a.y]),spirit]

func load_data(data):
	p=Vector2(data[0],data[1])
	hp=int(data[2])
	xp=int(data[3])
	level=int(data[4])
	herbs=int(data[5])
	kills=int(data[6])
	bonus=int(data[7])
	spirit=int(data[10])
	won=data[8].map(func(n):return int(n))
	chests.clear()
	for a in data[9]:
		chests.append(Vector2(a[0],a[1]))
	for m in mobs:
		if m.type==3 and m.z in won:
			m.hp=0
	immune=2
