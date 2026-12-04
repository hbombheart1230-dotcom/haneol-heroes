extends SceneTree
## 탐침: self를 붙들지 않는 람다를 남긴 채


func _initialize() -> void:
	GameTime.clock = func() -> int: return 0
	await process_frame
	quit(0)
