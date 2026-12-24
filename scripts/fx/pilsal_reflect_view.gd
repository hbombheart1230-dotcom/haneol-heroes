class_name PilsalReflectView
extends Node2D
## 오시와케 불화살: 물러날 자리의 붓 자국 (메인 12-24 — 어디까지 물러날지 안 보였다). 되받아지는 거리(PilsalReflectAnswer.in_place)에 영웅 쪽 휜 마른 획 하나 +
## 바깥을 가리키는 짧은 획 셋. 안쪽이면 바깥으로 흐르며 부르고, 다 물러나면 금빛으로 자리를 알린다. 그리기 한 번, 새 그림 없음.

const PALE := Color(0.96, 0.92, 0.82)
const GOLD := Color(0.98, 0.80, 0.34)
const INK := Color(0.05, 0.04, 0.03)
const HALF := 0.62  ## 휜 획의 반 각 (라디안)

var boss: Enemy
var radius := 230.0
var _t := 0.0
var _way := Vector2.DOWN
var _ok := 0.0  # 다 물러난 몫
var _brush := BrushRibbons.new()


static func make(e: Enemy, low_px: float) -> PilsalReflectView:
	if GameTime.clock.is_valid() or e.get_parent() == null or low_px <= 0.0:
		return null
	var v := PilsalReflectView.new()
	v.boss = e
	v.radius = low_px
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래 바닥
	v.global_position = Vector2.ZERO
	return v


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(boss) or not BossPilsalAnswer.answering(boss):
		queue_free()
		return
	var p := MetaRef.valid(boss.target) as Player
	if p:
		var off := p.global_position - boss.global_position
		if off.length() > 1.0:
			_way = _way.slerp(off.normalized(), minf(delta * 8.0, 1.0)) if _t > delta else off.normalized()
		_ok = move_toward(_ok, 1.0 if PilsalReflectAnswer.in_place(boss, p, radius) else 0.0, delta / 0.08)  # 판정과 같은 식: 금빛이면 정말 받아진다
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(boss):
		return
	_brush.clear()
	var at := boss.global_position
	var mid := _way.angle()
	var show := clampf(_t / 0.25, 0.0, 1.0)
	var col := PALE.lerp(GOLD, _ok)
	for pass_i in 2:
		var arc := PackedVector2Array()
		var wide := PackedFloat32Array()
		var c := PackedColorArray()
		for i in 15:
			var u := i / 14.0
			arc.append(at + Vector2.from_angle(mid + lerpf(-HALF, HALF, u) * show) * radius)
			wide.append((38.0 if pass_i == 0 else 27.0) * sin(PI * lerpf(0.06, 0.94, u)))
			c.append(Color(INK, 0.5 * show) if pass_i == 0 else Color(col, (0.75 + 0.2 * _ok) * show))
		_brush.ribbon(arc, wide, c)
	if _ok < 1.0:
		for k in 3:
			var dir := Vector2.from_angle(mid + (k - 1) * 0.34)
			var run := fposmod(_t * 1.5 + k * 0.12, 1.0)
			var a := at + dir * lerpf(radius * 0.52, radius * 0.72, run)
			var f := sin(PI * run) * (1.0 - _ok)
			_dab(a, a + dir * 62.0, 34.0, Color(INK, 0.5 * f))
			_dab(a, a + dir * 58.0, 23.0, Color(col, 0.9 * f))
	_brush.flush(self)


## 뒤가 굵고 바깥 끝이 뾰족한 짧은 획.
func _dab(a: Vector2, b: Vector2, wide: float, c: Color) -> void:
	_brush.ribbon(PackedVector2Array([a, a.lerp(b, 0.35), b]), PackedFloat32Array([wide * 0.45, wide, 0.5]), PackedColorArray([c, c, c]))
