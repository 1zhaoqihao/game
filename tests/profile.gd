extends SceneTree

const Profile=preload("res://profile.gd")
const World=preload("res://world.gd")

func put(path,text):
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _init():
	var s=Profile.new()
	s.base="user://qa_"+str(Time.get_ticks_usec())
	s.legacy=s.base+".old"
	var w=World.new()
	w.herbs=7
	put(s.legacy,JSON.stringify(w.save_data()))
	var copy=World.new()
	s.restore(copy)
	assert(copy.herbs==7)
	assert(s.write(copy))
	copy.herbs=8
	assert(s.write(copy))
	copy.herbs=9
	assert(s.write(copy))
	put(s.base+".json","{")
	s.restore(w)
	assert(w.herbs==8)
	assert(s.write(w))
	assert(s.read_file(s.base+".json")[5]==8)
	var bad=w.save_data()
	bad[9]=[[null,1]]
	assert(not s.valid(bad))
	put(s.base+".json","{}")
	put(s.base+".bak","[]")
	s.restore(w)
	assert(s.locked and not s.write(w))
	for suffix in [".json",".bak",".old"]:
		DirAccess.remove_absolute(s.base+suffix)
	print("PASS migration, rotation, corruption recovery, read-only guard")
	quit()
