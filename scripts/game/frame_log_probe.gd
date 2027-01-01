class_name FrameLogProbe
extends Node
## 틀 시간 재는 문지기 (FrameLogExtra): 가장 먼저(BEGIN) 도는 것이 시작 시각을, 가장 나중(END)이 끝 시각을 적는다.
## 엔진 모니터(TIME_PROCESS)는 지난 1초의 값이라 이 틀의 값이 아니다 → 직접 잰다.
## 물리 틱은 틱마다 BEGIN~END 사이를 합한다 (한 틀에 틱이 여럿일 수 있음). FrameLogExtra가 읽고 지운다.

enum Kind { BEGIN, END }

var kind: Kind = Kind.BEGIN
var extra: FrameLogExtra


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lo := -1000000 if kind == Kind.BEGIN else 1000000
	process_priority = lo
	process_physics_priority = lo


func _process(_d: float) -> void:
	if kind == Kind.BEGIN:
		extra.server(false)
		extra.frame_begin_us = Time.get_ticks_usec()


func _physics_process(_d: float) -> void:
	if kind == Kind.BEGIN:
		extra.server(false)
		extra.tick_begin_us = Time.get_ticks_usec()
	elif extra.tick_begin_us > 0:
		extra.phys_us += Time.get_ticks_usec() - extra.tick_begin_us
		extra.server(true)
