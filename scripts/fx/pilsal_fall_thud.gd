class_name PilsalFallThud
extends Node2D
## 오이당이 뒤로 넘어질 때의 무게 (PilsalFallBody, 27): 뒷걸음 두 번은 작게, 등이 닿으면 땅이 갈라지고 흙먼지가 양옆으로 밀려나며 흙덩이와 이끼가 튄다. 튕겨 다시 닿을 때 한 번 더 작게.
## 먼지는 배 튕기기와 같은 셰이더(press_dust) 네모 하나, 0.55초 뒤 지워진다.

const DUST := preload("res://shaders/press_dust.gdshader")
const LIFE := 0.55

var _t := 0.0
var _mat: ShaderMaterial


## 박자마다 한 번씩: 뒷걸음 둘 → 쿵 → 튕겨 다시 쿵 → 일어나 디딤.
static func beats(e: Enemy, now: float, d: PilsalFallData) -> void:
	var n := int(e.get_meta(PilsalFallBody.DONE, 0))
	var body := float(e.get_meta(PilsalFallBody.BODY))
	var flip := float(e.get_meta(PilsalFallBody.FLIP, INF))
	var at := [body + d.gulp + d.steps * 0.38, body + d.gulp + d.steps * 0.88, flip + d.fall, flip + d.fall + d.bounce_time,
		float(e.get_meta(PilsalFallBody.UP, INF)) + d.rise * 0.92]
	while n < at.size() and now >= float(at[n]):
		_beat(e, n, d)
		n += 1
		e.set_meta(PilsalFallBody.DONE, n)


static func _beat(e: Enemy, n: int, d: PilsalFallData) -> void:
	var host := e.get_parent()
	var fb := Feedback.instance
	var at := e.global_position + (d.dust_at if n == 2 or n == 3 else Vector2.ZERO)
	var k := 1.0 if n == 2 else d.small
	puff(host, at, d.dust * k, float(n), d)
	if n == 2:
		CrackMark.spawn(host, at, d.crack_px, d.crack_time)
		Feedback.vfx_burst(d.clods, at, Vector2.UP)
	if fb == null:
		return
	fb.add_trauma(d.trauma * k * (1.0 if n == 2 or n == 3 else 0.5), Vector2.DOWN)
	if n == 2:
		fb.play(&"boom_sub", 0.0, 0.8)
		fb.play(&"body_fall", 0.0, 0.62)
		fb.play(&"rumble", 0.0, 0.9)
	else:
		fb.play(&"thud", 0.0, 0.7 if n == 3 else 0.85)


static func puff(host: Node, at: Vector2, power: float, turn: float, d: PilsalFallData) -> PilsalFallThud:
	if host == null or d.palette == null:
		return null
	var v := PilsalFallThud.new()
	v._mat = d.palette.material(DUST)
	v._mat.set_shader_parameter("power", power)
	v._mat.set_shader_parameter("turn", turn)
	v.material = v._mat
	v.z_as_relative = false
	v.z_index = 6  # 거인 발밑 그늘 위
	host.add_child(v)
	v.global_position = at
	return v


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	if _t >= LIFE:
		queue_free()


func _draw() -> void:
	var h := 560.0
	var q := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	draw_polygon(q, PackedColorArray([Color.WHITE]), q, InkNoise.texture())
