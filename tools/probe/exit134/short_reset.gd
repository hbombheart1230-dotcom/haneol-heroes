extends "res://tools/probe/exit134/short_1.gd"
## 탐침: 끝내기 바로 전(마지막 _wait 5)에 정적 시계를 되돌린다


func _wait(n: int) -> void:
	await super._wait(n)
	if n == 5:
		BossSim.reset_globals()
