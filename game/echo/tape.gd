extends RefCounted
# Absolute centimetre keyframes every second; centimetre deltas between them.
# Yaw, pitch, roll, steering and wheel rotation are separate from the transform.
const RATE:=20
const MAX_FRAMES:=12000
var frames:=PackedFloat32Array()

func count_frames()->int:
	return frames.size()/8

func record(node:Node3D,steer:float,spin:float)->void:
	if count_frames()>=MAX_FRAMES:return
	var p:=node.position
	var r:=node.rotation
	frames.append_array(PackedFloat32Array([p.x,p.y,p.z,r.x,r.y,r.z,steer,spin]))

func packed()->String:
	var buf:=StreamPeerBuffer.new()
	for i in count_frames():
		for j in 3:
			var value:=roundi(100*frames[i*8+j])
			if i%RATE==0:buf.put_32(value)
			else:buf.put_16(value-roundi(100*frames[i*8+j-8]))
		for j in range(3,8):buf.put_16(roundi(wrapf(frames[i*8+j],-PI,PI)*10000))
	return Marshalls.raw_to_base64(buf.data_array)

func read(raw:String)->void:
	frames.clear()
	if raw.length()>400000:return
	var buf:=StreamPeerBuffer.new()
	buf.data_array=Marshalls.base64_to_raw(raw)
	var xyz:=[0,0,0]
	while count_frames()<MAX_FRAMES:
		var key:=count_frames()%RATE==0
		if buf.get_available_bytes()<(22 if key else 16):break
		for j in 3:
			xyz[j]=buf.get_32() if key else xyz[j]+buf.get_16()
			frames.append(xyz[j]*.01)
		for j in 5:frames.append(buf.get_16()*.0001)

func playback(t:float,model:Node3D)->void:
	if count_frames()<2:return
	var cursor:=clampf(t*RATE,0,count_frames()-1.001)
	var i:=floori(cursor)*8
	var v:=PackedFloat32Array()
	for j in 8:
		var a:=frames[i+j]
		var b:=frames[i+j+8]
		v.append(lerpf(a,b,cursor-floorf(cursor)) if j<3 else lerp_angle(a,b,cursor-floorf(cursor)))
	model.position=Vector3(v[0],v[1],v[2])
	model.rotation=Vector3(v[3],v[4],v[5])
	model.spin=v[7]
	model.animate(0,-v[6]*.38,false,0)
