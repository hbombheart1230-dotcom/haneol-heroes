extends "res://tools/audit/sound_trace.gd"
## 소리를 아예 끄고(효과음 끔 + 다른 소리 난수) 같은 판: sound_trace.gd와 한 작업에서 이어 돌려 [snd-ev]·[vs-trace] 줄이 같은지 견준다
## (프로세스마다 첫 판끼리 — 같은 프로세스의 둘째 판은 소리와 상관없이 앞 판이 남긴 것 때문에 갈릴 수 있다).


func _initialize() -> void:
	_mute = true
	_games = 1
	super()
