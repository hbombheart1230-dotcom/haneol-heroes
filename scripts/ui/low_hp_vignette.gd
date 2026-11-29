class_name LowHpVignette
extends Control
## 체력이 낮으면 화면 가장자리가 먹색으로 숨 쉬듯 어두워진다 (붉은 인주는 적 위험 전용이라 쓰지 않는다).
## 가운데는 그대로라 예고를 가리지 않는다. 상태는 HpViewState, 수치는 HeroHpViewData.

@export var player: Player
var view := HpViewState.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if player and player.health:
		view.tick(delta / maxf(Engine.time_scale, 0.001), player.health.current, player.health.max)
	queue_redraw()


func _draw() -> void:
	var a := view.edge_alpha()
	if a <= 0.0 or player == null or player.health.is_dead():
		return
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	BossBanner.draw_edge_glow(self, vp, view.data.edge_color, a, view.data.edge_depth)
