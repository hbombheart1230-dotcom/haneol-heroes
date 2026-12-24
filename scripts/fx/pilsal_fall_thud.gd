class_name PilsalFallThud
extends Node2D
## 오이당이 뒤로 넘어질 때의 무게 (PilsalFallBody, 27): 뒷걸음 두 번은 작게, 등이 닿으면 땅이 갈라지고 흙먼지가 양옆으로 밀려나며 흙덩이와 이끼가 튄다. 튕겨 다시 닿을 때 한 번 더 작게.
## 먼지(몸 위)와 꺼진 땅(몸 아래)은 셰이더 네모 하나씩, 그림 없음. 다 사라지면 지워진다.

const DUST := preload("res://shaders/fall_dust.gdshader")
const CRACK := preload("res://shaders/ground_crack.gdshader")

var _t := 0.0
var _life := 1.0
var _half := 560.0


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
	if host == null:
		return
	var dust := lay(host, DUST, at, d.dust_time * (1.0 if n == 2 else 0.7), 860.0)
	(dust.material as ShaderMaterial).set_shader_parameter("power", d.dust * k)
	(dust.material as ShaderMaterial).set_shader_parameter("from", d.dust_from * (1.0 if n == 2 or n == 3 else d.small))
	(dust.material as ShaderMaterial).set_shader_parameter("clods", 1.0 if n == 2 else 0.0)
	dust.z_as_relative = false
	dust.z_index = 6  # 거인 발 앞으로
	if n == 2:
		var crack := lay(e, CRACK, at, d.crack_time, d.crack_px + 6.0)
		(crack.material as ShaderMaterial).set_shader_parameter("reach", d.crack_px)
		e.move_child(crack, 0)  # 제 그늘 위, 제 몸 아래 (누워 있는 동안은 움직이지 않는다)
	if fb == null:
		return
	fb.add_trauma(d.trauma * k * (1.0 if n == 2 or n == 3 else 0.5), Vector2.DOWN)
	if n == 2:
		fb.play(&"boom_sub", 0.0, 0.8)
		fb.play(&"body_fall", 0.0, 0.62)
		fb.play(&"rumble", 0.0, 0.9)
	else:
		fb.play(&"thud", 0.0, 0.7 if n == 3 else 0.85)


static func lay(host: Node, shader: Shader, at: Vector2, life: float, half: float) -> PilsalFallThud:
	var v := PilsalFallThud.new()
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("seed", VfxRng.f())
	m.set_shader_parameter("life", life)
	v.material = m
	v._life = life
	v._half = half
	host.add_child(v)
	v.global_position = at
	return v


func _process(delta: float) -> void:
	_t += delta
	(material as ShaderMaterial).set_shader_parameter("t", _t)
	if _t >= _life:
		queue_free()


func _draw() -> void:
	var h := _half
	var q := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	draw_polygon(q, PackedColorArray([Color.WHITE]), q, InkNoise.texture())
