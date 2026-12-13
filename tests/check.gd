extends SceneTree

func _init():
	var game=preload("res://run.gd").new()
	for number in 100:
		game.begin(number)
		for floor_id in 5:
			game.d.depth=floor_id
			game.generate()
			var before=game.ground.duplicate()
			game.generate()
			assert(before==game.ground)
			for k in game.d.objects:
				assert(not game.grid.get_id_path(game.pos(game.d.p),game.pos(int(k))).is_empty())
	game.begin(56)
	for floor_id in 5:
		for category in ["box","bell","spring","boss"]:
			for k in game.d.objects.keys():
				if game.d.objects.get(k)!=category:
					continue
				var path=game.grid.get_id_path(game.pos(game.d.p),game.pos(int(k)))
				for cell in path.slice(1):
					game.walk(game.tile(cell.x,cell.y)-game.d.p)
					if game.d.mode=="fight":
						game.restore(JSON.parse_string(JSON.stringify(game.d)))
					for t in 40:
						if game.d.mode!="fight":
							break
						if game.d.energy>=3 and game.d.armor!=1:
							game.action(1)
						elif game.intent()>10 and game.d.armor>1:
							game.action(2)
						else:
							game.action(0)
					assert(game.d.hp>0)
					if game.d.mode=="gift":
						var pick=game.d.options.find(0)
						game.action(max(0,pick))
					if game.d.mode=="win":
						break
		if floor_id<4:
			assert(game.d.cleared)
			game.walk(-1)
			game.walk(1)
	assert(game.d.mode=="win")
	game.begin(3)
	game.d.p=game.d.gate-1
	game.walk(1)
	game.d.armor=1
	game.action(0)
	assert(game.d.hp==game.d.maxhp and game.d.armor==0)
	game.d.hp=1
	game.d.turn=2
	game.action(0)
	assert(game.d.mode=="lost")
	print("PASS 500 maps, save reload, five bosses, break, defeat")
	quit()
