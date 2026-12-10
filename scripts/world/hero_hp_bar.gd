class_name HeroHpBar
extends Node2D
## 영웅 발밑 작은 체력 띠: 맞았을 때·체력이 반 아래일 때만 보이고 몇 초 뒤 흐려진다. 회복은 천천히 차오른다.
## 상태는 HpViewState, 수치는 HeroHpViewData. 왼쪽 위 영웅 띠는 그대로 둔다.

@export var player: Player
var view := HpViewState.new()
var _last_a: float = 0.0


func _ready() -> void:
	z_index = 5
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if player and player.health:
		view.tick(delta / maxf(Engine.time_scale, 0.001), player.health.current, player.health.max)
	var a := view.bar_alpha() if player and player.health and not player.health.is_dead() else 0.0
	if a > 0.0 or _last_a > 0.0:  # 안 보이는 동안은 다시 그리지 않는다
		queue_redraw()
	_last_a = a


func _draw() -> void:
	if player == null or player.health == null or player.health.is_dead():
		return
	var a := view.bar_alpha()
	if a <= 0.0:
		return
	var d := view.data
	var st := InkUiStyle.default()
	var rect := Rect2(player.global_position + Vector2(-d.size.x * 0.5, d.offset_y), d.size)
	InkPaint.bar(self, rect, 0.0, d.fill, Color(st.bar_back, st.bar_back.a * a), 3.0, Color(st.bar_under, st.bar_under.a * a))
	InkPaint.fill_part(self, rect, maxf(view.shown, view.ratio), Color(d.ghost, d.ghost.a * a))
	InkPaint.fill_part(self, rect, minf(view.shown, view.ratio), Color(d.fill, a))
