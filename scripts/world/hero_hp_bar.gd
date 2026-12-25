class_name HeroHpBar
extends Node2D
## 영웅 발밑 작은 체력 띠: 맞았을 때·체력이 반 아래일 때만 보이고 몇 초 뒤 흐려진다. 회복은 천천히 차오른다.
## 상태는 HpViewState, 수치는 HeroHpViewData. 체력이 low_below 아래면 왼쪽 위 띠와 같은 빨강 (LowHpCue, 12-21: 두 띠가 다르면 헷갈림).

const FX_Z := 5

@export var player: Player
var view := HpViewState.new()
## 낮은 체력 색만 쓴다 (진동은 왼쪽 위 HeroBadge가 낸다).
var low := LowHpCue.new()
var _last_a: float = 0.0


func _ready() -> void:
	z_index = FX_Z
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if player and player.health:
		var real := delta / maxf(Engine.time_scale, 0.001)
		view.tick(real, player.health.current, player.health.max)
		low.tick(real, view.ratio)
	z_index = maxi(HurtCue.lift_z, FX_Z)  # 맞은 순간 깎인 몫이 어두워진 세상 위에 보이게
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
	var fill := low.fill_color(d.fill, false)
	var under := st.bar_under.lerp(d.low_foot_rim, low.red)  # 낮으면 금빛 밑칠: 적 빨간 체력 띠와 구분
	var rect := Rect2(player.global_position + Vector2(-d.size.x * 0.5, d.offset_y), d.size)
	InkPaint.bar(self, rect, 0.0, fill, Color(st.bar_back, st.bar_back.a * a), 3.0, Color(under, under.a * a))
	InkPaint.fill_part(self, rect, maxf(view.shown, view.ratio), Color(d.ghost, d.ghost.a * a))
	InkPaint.fill_part(self, rect, minf(view.shown, view.ratio), Color(fill, a))
