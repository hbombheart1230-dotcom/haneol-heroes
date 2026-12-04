extends SceneTree
## 조사용: 우두머리 이름 글자를 처음 쓰는 크기로 그릴 때(글자 그림 새로 만듦)와 두 번째의 시간 차이.

var _c: Control
var _px := 46
var _round := 0
var _log := PackedStringArray()


func _initialize() -> void:
	_c = Control.new()
	_c.size = Vector2(720, 1280)
	root.add_child(_c)
	_c.draw.connect(_draw_it)
	_go()


func _go() -> void:
	for p in [46, 46, 45, 45, 44, 44, 41, 41, 38, 38, 46]:
		_px = p
		_c.queue_redraw()
		await process_frame
		await process_frame
	for l in _log:
		print(l)
	quit()


func _draw_it() -> void:
	var t := Time.get_ticks_usec()
	UiStyle.text(_c, UiStyle.TITLE_FONT, Vector2(200, 56), "올량합 추장 외 2", _px, EnemyNameTag.BOSS_COLOR, 400.0, Color(0, 0, 0, 0.95), 10)
	_log.append("[font] px=%d %.2f ms" % [_px, (Time.get_ticks_usec() - t) / 1000.0])
