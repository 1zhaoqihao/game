extends RefCounted

var base="user://journey_v1"
var legacy="user://wilds.json"
var locked=false
var status=""

func integer(v,lo,hi):
	return (v is float or v is int) and is_finite(v) and v>=lo and v<=hi and int(v)==v

func valid(a):
	if not a is Array or a.size()!=11:
		return false
	for i in [0,1]:
		if typeof(a[i]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a[i]) or abs(a[i])>2800:
			return false
	if not integer(a[4],1,100000) or not integer(a[10],0,100):
		return false
	if not integer(a[2],0,100+12*(a[4]-1)) or not integer(a[3],0,29+10*(a[4]-1)):
		return false
	for i in [5,6,7]:
		if not integer(a[i],0,100000000):
			return false
	if not a[8] is Array or not a[9] is Array or a[9].size()>27:
		return false
	for z in a[8]:
		if not integer(z,0,3) or a[8].count(z)!=1:
			return false
	for point in a[9]:
		if not point is Array or point.size()!=2 or not integer(point[0],-2800,2800) or not integer(point[1],-2800,2800):
			return false
	return true

func read_file(path):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>65536:
		return null
	var json=JSON.new()
	if json.parse(f.get_as_text())!=OK:
		return null
	var obj=json.data
	if path==legacy:
		return obj if valid(obj) else null
	if not obj is Dictionary or obj.get("version")!=1:
		return null
	var raw=obj.get("payload")
	if not raw is String or raw.sha256_text()!=obj.get("digest"):
		return null
	if json.parse(raw)==OK and valid(json.data):
		return json.data
	return null

func restore(world):
	var found=false
	for path in [base+".json",base+".bak",legacy]:
		if path==legacy and found:
			break
		if not FileAccess.file_exists(path):
			continue
		found=true
		var data=read_file(path)
		if data!=null:
			world.load_data(data)
			if path==base+".bak":
				status="已从备份恢复"
			elif path==legacy:
				status="已导入旧版进度"
			return
	if found:
		locked=true
		status="存档异常，已保护原文件。本次进度不会保存。"

func write(world):
	if locked:
		return false
	var raw=JSON.stringify(world.save_data(),"",true,true)
	var temp=base+".tmp"
	var dest=base+".json"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify({"version":1,"payload":raw,"digest":raw.sha256_text()}))
	f.close()
	if read_file(temp)==null:
		return false
	if FileAccess.file_exists(dest) and read_file(dest)!=null:
		if DirAccess.rename_absolute(dest,base+".bak")!=OK:
			return false
	return DirAccess.rename_absolute(temp,dest)==OK
