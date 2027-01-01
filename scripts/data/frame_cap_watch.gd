class_name FrameCapWatch
extends Node
## 판 도중 화면 주사율이 바뀌면 (폴드 접고 펴기·앱이 앞으로 돌아옴·처음 60 보고 나중에 120) 그리기 상한을 다시 맞춘다 (12-22).
## watch_ms(기본 2초, 실제 시간)마다과 앱이 앞으로 돌아올 때 FrameCap.apply를 부른다. 값이 바뀔 때만 적용되니 싸다.

var _next := 0


static func attach(host: Node) -> FrameCapWatch:
	var w := FrameCapWatch.new()
	w.name = "FrameCapWatch"
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(w)
	return w


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now >= _next:
		_next = now + FrameCap.data().watch_ms
		var us := Time.get_ticks_usec()
		FrameCap.apply()
		FrameLogTally.java(us)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		FrameCap.apply()
