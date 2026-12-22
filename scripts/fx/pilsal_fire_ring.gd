class_name PilsalFireRing
extends Node2D
## 답 물체 둘레에 번지는 불 (12-17 소다 화약통 어려움): 붓 불꽃 방울이 둘레를 따라 일렁이며 fire_grow초에 fire_px까지 커진다.
## 바닥엔 그을린 먹 번짐. 금·주황 불 (빨강은 예고만 — 불은 바닥 범위 테가 아니라 불꽃 방울로). 물체가 깨지면 함께 걷힌다 (자식).

const FLAME := Color(1.0, 0.62, 0.18, 0.85)
const CORE := Color(1.0, 0.86, 0.45, 0.9)
const SCORCH := Color(0.06, 0.04, 0.03, 0.35)

var d: PilsalAnswerData
var _t := 0.0


static func make(w: Enemy, data: PilsalAnswerData) -> PilsalFireRing:
	var f := PilsalFireRing.new()
	f.d = data
	f.show_behind_parent = true
	w.add_child(f)
	return f


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## 바닥 그림 꼴 (세로 눌림, 아래로 민 px): 예고 둥글게(가, 12-22)면 판정(둥근 원, PilsalTargetRules)대로 (1, 0), 아니면 예전 납작 (0.55, 6).
static func floor_shape() -> Vector2:
	return Vector2(1.0, 0.0) if TelegraphPaint.squash() >= 1.0 else Vector2(0.55, 6.0)


func _draw() -> void:
	var r := PilsalTargetRules.fire_radius(d, _t)
	if r < 4.0:
		return
	var fl := floor_shape()
	var flat := fl.x
	var low := fl.y
	draw_set_transform(Vector2(0, low), 0.0, Vector2(1.0, flat))
	InkPaint.wash(self, Vector2.ZERO, r * 1.05, SCORCH)
	draw_set_transform(Vector2.ZERO)
	var n := clampi(int(r / 18.0), 6, 14)
	var c := 46.0  # 불꽃 키 (grass_fire._draw_flames와 같은 붓 혀: 굵은 바깥 + 가는 속)
	for i in n:
		var a := TAU * float(i) / n + _t * 0.4
		var base := Vector2(cos(a) * r, sin(a) * r * flat + low)
		for k in 2:
			var f := 0.7 + 0.3 * sin(_t * 9.0 + i * 1.7 + k * 2.1)
			var b := base + Vector2((k - 0.5) * c * 0.35, 0)
			var tip := b + Vector2(sin(_t * 6.0 + k + i) * 7.0, -c * (0.9 + 0.3 * ((i + k) % 3) * 0.5) * f)
			Ink.stroke(self, b, tip, c * 0.42, FLAME)
			Ink.stroke(self, b, b.lerp(tip, 0.55), c * 0.2, CORE)
