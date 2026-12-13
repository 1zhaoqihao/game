extends SceneTree

func _init():
	var f=FileAccess.open("res://build/NOTICES.txt",FileAccess.WRITE)
	f.store_line(Engine.get_license_text())
	for part in Engine.get_copyright_info():
		f.store_line(JSON.stringify(part,"  "))
	var licenses=Engine.get_license_info()
	for name_ in licenses:
		f.store_line(name_+"\n"+licenses[name_])
	f.close()
	print("PASS notices")
	quit()
