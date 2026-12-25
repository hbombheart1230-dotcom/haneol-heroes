class_name PilsalFireRing
extends Node2D
## 답 물체 둘레에 번지는 불 (12-17 소다 화약통 어려움): 둘레를 따라 붓 불길(FireArt, 들불과 같은 부품 30)이 일렁이며 fire_grow초에 fire_px까지 커진다.
## 바닥엔 그을린 먹 번짐. 금·주황 불 (빨강은 예고만 — 불은 바닥 범위 테가 아니라 불꽃 방울로). 물체가 깨지면 함께 걷힌다 (자식).

const TALL := 74.0
const LOW := 34.0
const SCORCH := Color(0.06, 0.04, 0.03, 0.35)

var d: PilsalAnswerData
var _t := 0.0
var _fire: Node2D
var _art := FireArt.new()


static func make(w: Enemy, data: PilsalAnswerData) -> PilsalFireRing:
	var f := PilsalFireRing.new()
	f.d = data
	f.show_behind_parent = true
	f.z_as_relative = false  # 통은 우두머리 위(target_z)에 그려도 불은 땅 층에: 영웅·적의 몸을 안 덮게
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
	for f: Array in tongues(r, flat, low, d.fire_px):
		_art.flame(f[0], f[1], f[3], 1.0, FireArt.LEFT | FireArt.RIGHT, f[2])
	_art.flush(_fire)


## 둘레를 따라 세운 불길 [밑동, 너비, 씨앗, 키], 뒤(위)부터 (순수, 시험용): 바깥 끝이 판정 원을 넘지 않고, 수는 다 컸을 때로 정해 두어
## 커지는 동안 자리가 튀지 않는다. 앞쪽(아래)은 발목까지만 — 통 앞에 선 영웅의 몸을 안 가린다.
static func tongues(r: float, flat: float, low: float, full: float) -> Array:
	var n := clampi(int(TAU * full / 46.0), 6, 20)
	var size := clampf(r / maxf(full, 1.0) * 1.4, 0.3, 1.0)
	var out: Array = []
	for i in n:
		var a := TAU * float(i) / n
		var wide := minf(lerpf(52.0, 84.0, absf(sin(a))) * size, r * 1.4)
		var at := Vector2(cos(a) * maxf(r - wide * 0.5 * absf(cos(a)), 0.0), sin(a) * r * flat + low)
		out.append([at, wide, i * 0.37, lerpf(TALL, LOW, smoothstep(0.0, 0.6, sin(a))) * lerpf(0.6, 1.0, size)])
	out.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).y < (y[0] as Vector2).y)
	return out
