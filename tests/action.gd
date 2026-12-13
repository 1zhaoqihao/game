extends SceneTree

func _init():
	var model=preload("res://world.gd")
	var w=model.new()
	for i in 600:
		w.tick(1.0/60,Vector2.ZERO)
	assert(w.hp==100 and w.mobs[4].p==w.mobs[4].home)
	w.ready=true
	var m=w.mobs[4]
	w.mobs=[m]
	w.p=m.p-Vector2(48,0)
	w.tick(0.016,Vector2.ZERO)
	assert(m.wind>0)
	w.roll(Vector2.LEFT)
	for i in 42:
		w.tick(1.0/60,Vector2.ZERO)
	assert(w.hp==100)
	w.p=m.p-Vector2(45,0)
	w.strike(false,Vector2.RIGHT)
	var life=m.hp
	w.strike(false,Vector2.RIGHT)
	assert(life==m.hp)
	for i in 45:
		w.tick(1.0/60,Vector2.ZERO)
		w.strike(false,Vector2.ZERO)
	assert(w.kills==1 and w.combo==2)
	w.gain(15)
	assert(w.level==2 and w.hp==112)
	w=model.new()
	w.ready=true
	w.p=w.mobs[0].home+Vector2.LEFT*50
	for i in 300:
		w.tick(1.0/60,Vector2.ZERO)
		w.strike(true,Vector2.ZERO)
		w.strike(false,Vector2.ZERO)
	assert(w.mobs[0].hp>0 and w.hp<30)
	w=model.new()
	w.ready=true
	for z in 4:
		var boss=w.mobs[z]
		w.p=boss.home+Vector2.LEFT*50
		for i in 1200:
			var towards=w.p.direction_to(boss.p)
			if boss.wind>0 and boss.wind<0.14:
				w.roll(towards.orthogonal())
			w.tick(1.0/60,towards if w.p.distance_to(boss.p)>65 else Vector2.ZERO)
			w.strike(true,Vector2.ZERO)
			w.strike(false,Vector2.ZERO)
			if boss.hp<=0:
				break
		print(z," hp ",w.hp," distance ",boss.p.distance_to(w.p)," boss ",boss.hp)
		assert(boss.hp<=0)
		w.heal()
	var loaded=model.new()
	loaded.load_data(JSON.parse_string(JSON.stringify(w.save_data())))
	assert(loaded.won.size()==4 and loaded.level==w.level)
	assert(loaded.spirit==100)
	loaded.strike(true,Vector2.ZERO,true)
	assert(loaded.spirit==0 and loaded.burst>0)
	for i in 4:
		assert(loaded.mobs[i].hp==0)
	print("PASS dodge, combo, cooldown, leveling, 4 bosses, save")
	quit()
