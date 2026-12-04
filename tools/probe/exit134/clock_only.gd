extends SceneTree
## 탐침: 판 없이, 이 스크립트의 람다를 게임 정적 변수에 남긴 채 끝낸다


func _initialize() -> void:
	GameTime.clock = func() -> int: return _ms()
	await process_frame
	quit(0)


func _ms() -> int:
	return 0
