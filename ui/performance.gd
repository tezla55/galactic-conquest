class_name Performance3D
extends RefCounted

const FULL_FPS := 120
const MINIMIZED_FPS := 4
const LOW_3D_SCALE := 0.67
const SLOW_FPS := 40.0
const SLOW_AFTER_S := 6.0
const WEAK_ADAPTERS: Array[String] = ["intel", "radeon(tm) graphics", "radeon graphics", "vega",
	"geforce mx", "basic render", "llvmpipe", "swiftshader", "mali", "adreno"]


static func is_weak_adapter(adapter: String) -> bool:
	var a := adapter.to_lower()
	if a.contains("intel") and a.contains(" arc "):
		return false
	for part in WEAK_ADAPTERS:
		if a.contains(part):
			return true
	return false


static func frame_cap(minimized: bool) -> int:
	return MINIMIZED_FPS if minimized else FULL_FPS


static func apply_low(viewport: Viewport, env: Environment, light: Light3D) -> void:
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.scaling_3d_scale = LOW_3D_SCALE
	if env != null:
		env.glow_enabled = false
	if light != null:
		light.shadow_enabled = false
