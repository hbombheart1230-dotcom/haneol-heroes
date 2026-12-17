class_name PilsalRangeView
extends Node2D
## 필살 범위 예고 그림 (PilsalRange): 붓 그림만 (12-02 도형 금지) — 원은 붓 고리 + 먹 번짐, 띠는 양쪽 끝 붓 획 둘 + 번짐 사각.
## 빨강은 예고라 됨. 굳기 전엔 옅게 숨 쉬고 영웅을 따라가며, 굳으면 진하게 한 번 번쩍한 뒤 진한 채로 남는다.
## 필살 어둠 동안에도 이것만은 보인다 (다른 예고는 숨김). 그리기 2~3장.

const COLOR := Color(0.78, 0.14, 0.1, 0.55)
const LOCKED := Color(0.86, 0.12, 0.08, 0.9)
const WASH := Color(0.55, 0.06, 0.04, 0.08)  # 속은 옅게, 테는 진하게 (12-17 검토: 영웅·사슬이 묻힘)
const LONG := 2400.0  # 띠 길이 (화면 밖까지)

var boss: WeakRef
var _t := 0.0
var _lock_t := -1.0


static func make(e: Enemy) -> PilsalRangeView:
	if e.get_parent() == null:
		return null
	var v := PilsalRangeView.new()
	v.boss = weakref(e)
	v.z_index = 2
	e.get_parent().add_child(v)
	v.global_position = Vector2.ZERO
	return v


func lock() -> void:
	_lock_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _lock_t >= 0.0:
		_lock_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or not is_instance_valid(e) or not PilsalRange.active(e):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or not is_instance_valid(e) or not PilsalRange.active(e):
		return
	var f := BossFrame.of(e)
	var exit := f.pilsal_range_exit if f else 280.0
	var c: Vector2 = e.get_meta(PilsalRange.CENTER)
	var dir: Vector2 = e.get_meta(PilsalRange.DIR)
	var col := COLOR
	var wash := WASH
	if _lock_t >= 0.0:
		var flash := clampf(1.0 - _lock_t / 0.25, 0.0, 1.0)
		col = LOCKED.lerp(Color(1.0, 0.9, 0.85, 1.0), flash * 0.6)
		wash = Color(WASH, WASH.a * (1.6 + flash))
	else:
		col = Color(col, col.a * (0.75 + 0.25 * sin(_t * TAU * 1.5)))
	match PilsalRange.kind_of(e):
		PilsalRange.Kind.CIRCLE:
			InkPaint.wash(self, c, exit, wash)
			InkPaint.stamp(self, InkPaint.BRUSH_RING, c, _t * 0.3, Vector2.ONE * exit * 2.1, col)
		PilsalRange.Kind.CHARGE:
			_band(c, dir, dir.orthogonal(), exit, col, wash)
		PilsalRange.Kind.SWEEP:
			_band(c, dir.orthogonal(), dir, exit, col, wash)


## 긴 축 along, 나가는 축 out, 반폭 exit.
func _band(c: Vector2, along: Vector2, out: Vector2, exit: float, col: Color, wash: Color) -> void:
	var w := 14.0 if _lock_t >= 0.0 else 9.0
	draw_set_transform(c, along.angle(), Vector2.ONE)
	InkPaint.wash_rect(self, Rect2(-LONG * 0.5, -exit, LONG, exit * 2.0), wash)
	draw_set_transform(Vector2.ZERO)
	for s in [1.0, -1.0]:
		var o: Vector2 = c + out * exit * s
		InkPaint.along(self, InkPaint.STROKE, o - along * LONG * 0.5, o + along * LONG * 0.5, w, col)
