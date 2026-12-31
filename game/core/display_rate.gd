extends RefCounted
# A surface vote is advisory. Let Android enforce battery and thermal policy.
# Always reacquire the Surface after resume instead of holding a stale holder.
static func request(hz:int)->bool:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	var version:Variant=JavaClassWrapper.wrap("android.os.Build$VERSION")
	if not version or int(version.SDK_INT)<30:return false
	var runtime:Variant=Engine.get_singleton("AndroidRuntime")
	var context:Variant=runtime.getApplicationContext()
	if not context:return false
	var engine_class:Variant=JavaClassWrapper.wrap("org.godotengine.godot.Godot")
	if not engine_class:return false
	var engine:Variant=engine_class.getInstance(context)
	if not engine:return false
	var renderer:Variant=engine.getRenderView()
	if not renderer:return false
	var view:Variant=renderer.getView()
	if not view:return false
	var surface:Variant=view.getHolder().getSurface()
	if not surface or not surface.isValid():return false
	# FRAME_RATE_COMPATIBILITY_DEFAULT for a variable-rate game.
	surface.setFrameRate(float(hz),0)
	return true
