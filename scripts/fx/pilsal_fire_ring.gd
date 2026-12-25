class_name PilsalFireRing
extends Node2D
## 답 물체 둘레에 번지는 불 (12-17 소다 화약통 어려움): 둘레를 따라 붓 불길(FireArt, 들불과 같은 부품 30)이 일렁이며 fire_grow초에 fire_px까지 커진다.
## 바닥엔 그을린 먹 번짐. 금·주황 불 (빨강은 예고만 — 불은 바닥 범위 테가 아니라 불꽃 방울로). 물체가 깨지면 함께 걷힌다 (자식).

const TALL := 74.0
const SCORCH := Color(0.06, 0.04, 0.03, 0.35)

var d: PilsalAnswerData
var _t := 0.0
var _fire: Node2D
var _art := FireArt.new()


static func make(w: Enemy, data: PilsalAnswerData) -> PilsalFireRing:
	var f := PilsalFireRing.new()
	f.d = data
	f.show_behind_parent = true
	f._fire = Node2D.new()
	f._fire.material = FireArt.material(80.0)
	f.add_child(f._fire)
	w.add_child(f)
	return f


func _process(delta: float) -> void:
	_t += delta
	(_fire.material as ShaderMaterial).set_shader_parameter("t", _t)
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
	RenderingServer.canvas_item_clear(_fire.get_canvas_item())
	for f: Array in tongues(r, flat, low):
		_art.flame(f[0], f[1], TALL, clampf(_t * 3.0, 0.4, 1.0), FireArt.LEFT | FireArt.RIGHT, f[2])
	_art.flush(_fire)


## 둘레를 따라 세운 불길 [밑동, 너비, 씨앗], 뒤(위)부터 (순수, 시험용): 밑동은 판정 원 위.
static func tongues(r: float, flat: float, low: float) -> Array:
	var n := clampi(int(TAU * r / 46.0), 6, 20)
	var out: Array = []
	for i in n:
		var a := TAU * float(i) / n
		out.append([Vector2(cos(a) * r, sin(a) * r * flat + low), lerpf(52.0, 84.0, absf(sin(a))), i * 0.37])
	out.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).y < (y[0] as Vector2).y)
	return out
