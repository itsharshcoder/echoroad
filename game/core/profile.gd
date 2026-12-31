extends RefCounted
const FILE:="user://echo-data.json"
const DEFAULTS:={"version":1,"owned":{"sport":true},"wear":{},"panels":{},"visited":{},"tuning":{},"layout":{},"coins":0,"care":60,"style":0,"help":0,"jumps":0,"stars":{},"best":{},"times":{},"sprint_records":{},"car":"sport","paint":"","audio":true,"assist":true,"large":false,"shake":true,"vibrate":true,"quality":-1,"tilt":false,"auto":false,"size":1.0,"opacity":.8,"frame_cap":0,"stunt_best":0,"steering":1.0,"fov_gain":1.0,"difficulty":1,"camera":0,"secrets":0,"first":true}
var data:Dictionary=DEFAULTS.duplicate(true)

const COST:={"sport":0,"hatch":1000,"rally":2100,"mustang":3600,"sedan":1450,"suv":2250,"exotic":6400,"luxury":4900,"pickup":1750,"trail":2900,"coupe":3200,"utility":1250}
const PRICES:=[150,325,625]

func buy(id:String)->bool:
	if not COST.has(id):return false
	if data.owned.has(id):return true
	if data.coins<COST[id]:return false
	data.coins-=COST[id]
	data.owned[id]=true
	return true

func condition_loss()->int:
	return clampi(int(data.wear.get(data.car,0)),0,100)

func panels()->Vector4:
	var mask:=int(data.panels.get(data.car,1))
	return Vector4(mask&1,(mask>>1)&1,(mask>>2)&1,(mask>>3)&1)

func impact(speed:float,panel:int=0)->void:
	data.panels[data.car]=int(data.panels.get(data.car,0)) | (1<<panel)
	data.wear[data.car]=mini(100,condition_loss()+clampi(roundi(speed*.82),2,26))

func repair()->bool:
	var fee:=condition_loss()*2
	if fee==0 or data.coins<fee:return false
	data.coins-=fee
	data.wear.erase(data.car)
	data.panels.erase(data.car)
	return true

func tow()->int:
	var lost:=clampi(int(data.coins),0,500)
	data.coins-=lost
	return lost
const PARTS:=["Engine","Tyres","Nitro"]
const GAINS:=["+12% power  /  +5% top speed","+7% grip  /  bronze rims","+25% boost duration"]
func level(part:int)->int:
	return clampi(int(data.tuning.get(data.car+"_"+str(part),0)),0,3)

func install(part:int)->bool:
	if part<0 or part>=PARTS.size():return false
	var n:=level(part)
	if n>=3 or data.coins<PRICES[n]:return false
	data.coins-=PRICES[n]
	data.tuning[data.car+"_"+str(part)]=n+1
	return true

func tuned(base:Dictionary)->Dictionary:
	var spec:=base.duplicate()
	spec.drive*=1.+.12*level(0)
	spec.top*=1.+.05*level(0)
	spec.grip*=1.+.07*level(1)
	spec["bronze"]=level(1)
	spec["tank"]=1.+.25*level(2)
	return spec

func load_profile(path:String=FILE)->void:
	for suffix in ["",".bak",".tmp"]:
		if not FileAccess.file_exists(path+suffix):continue
		var wrap=JSON.parse_string(FileAccess.get_file_as_string(path+suffix))
		if not wrap is Dictionary or not wrap.get("text") is String:continue
		if wrap.text.sha256_text()!=wrap.get("digest"):continue
		var saved=JSON.parse_string(wrap.text)
		if saved is Dictionary and saved.get("version")==1:
			data=DEFAULTS.duplicate(true)
			data.merge(saved,true)
			data.owned[data.car]=true
			for key:String in data.tuning:data.owned[key.get_slice("_",0)]=true
			return

func save(path:String=FILE)->void:
	var text:=JSON.stringify(data)
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:return
	file.store_string(JSON.stringify({"text":text,"digest":text.sha256_text()}))
	file.flush()
	file.close()
	var directory:=DirAccess.open("user://")
	var base:=path.get_file()
	if directory.file_exists(base):
		var old=JSON.parse_string(FileAccess.get_file_as_string(path))
		if old is Dictionary and old.get("text") is String and old.text.sha256_text()==old.get("digest"):
			if directory.file_exists(base+".bak"):directory.remove(base+".bak")
			if directory.rename(base,base+".bak")!=OK:return
		else:directory.remove(base)
	directory.rename(base+".tmp",base)

func remember(clean:int,style:int,jumps:int,help:int)->String:
	var before:Dictionary=data.duplicate()
	data.care=clampi(int(data.care)+clean,0,100)
	data.style=clampi(int(data.style)+style,0,100)
	data.help=clampi(int(data.help)+help,0,100)
	data.jumps+=jumps
	if data.help>=3 and before.help<3:return "SHOP_OK"
	if data.jumps>=5 and before.jumps<5:return "RAMP_OK"
	if data.care<30 and before.care>=30:return "BLOCK"
	return ""
