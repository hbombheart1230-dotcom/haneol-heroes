class_name LogRollFx
extends Node2D
## 띠를 따라 구르는 통나무 (37, BossMarkData.roll): 맞기 조금 전 띠 끝 쪽에서 굴러 와, 띠가 터지는 바로 그때 띠 가운데를 깔고 지나간다.
## 픽셀마다 비춰 그린 둥근 나무라 (log_roll.gdshader) 간 만큼 껍질이 돈다. 그림일 뿐 판정·예고는 BossMark 그대로. 그리기 한 번 (그늘 + 나무).

const SHADER := preload("res://shaders/log_roll.gdshader")
const JUST := 0.1  ## 터지기 이만큼(초) 안에 사라진 띠는 터진 것이다 (끊긴 띠도 struck이 켜진다)
const PAD := 1.25  ## 칸이 나무보다 이만큼 넓다 (반지름의 몫)

var d: LogRollData
var mark: BossMark
var way := Vector2.RIGHT
var half := 48.0
var _t := -INF  # 맞는 순간부터 잰 초


static func attach(m: BossMark) -> LogRollFx:
	var host := m.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var f := LogRollFx.new()
	f.d = m.data.roll
	f.mark = m
	f.half = m.data.band_width * 0.5 * f.d.long_k
	f.way = rolls(m.dir)
	host.add_child(f)
	f.global_position = m.global_position
	BossHitFx.below_bodies(host, f)
	m.tree_exiting.connect(f._mark_gone)
	return f


## 구르는 쪽 (순수): 띠를 따라, 화면 아래쪽으로.
static func rolls(dir: Vector2) -> Vector2:
	var v := dir.normalized()
	return -v if v.y < -0.001 or (absf(v.y) <= 0.001 and v.x < 0.0) else v


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("bark", d.bark)
	m.set_shader_parameter("wood", d.wood)
	m.set_shader_parameter("ink", d.ink)
	m.set_shader_parameter("half_len", half / d.radius)
	m.set_shader_parameter("axis", way.orthogonal())
	material = m


## 띠가 사라진다: 터졌으면 이제부터 제 시계로 마저 구르고, 끊겼으면 같이 사라진다.
func _mark_gone() -> void:
	if mark != null and mark.struck and not mark._must_hidden and _t > -JUST and not _broken(mark.source):
		_t = 0.0
		mark = null
	else:
		queue_free()


## 주인이 쓰러졌거나 멎어서 끊긴 띠인가 (맞기 직전에 끊겨도 헛구르지 않게).
static func _broken(e: Variant) -> bool:
	if e == null:
		return false
	return not is_instance_valid(e) or (e as Enemy).health.is_dead() or (e as Enemy).is_stunned() or (e as Enemy).is_frozen() \
		or (e as Enemy).attack.state == EnemyAttack.State.READY


func _process(delta: float) -> void:
	if mark != null:
		if not mark.struck:
			_t = -mark.time_left()
	else:
		_t += delta
		if _t > d.after + d.fade:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var a := d.alpha(_t)
	if a <= 0.0 or (mark != null and mark._must_hidden):
		return
	var far := d.at(_t)
	(material as ShaderMaterial).set_shader_parameter("roll", far / d.radius)
	var up := absf(sin(PI * far / d.hop_px)) * d.hop
	_quad(way * far + Vector2(0.0, d.radius * 0.55), Color(0, 0, 0, 0.5 * a))
	_quad(way * far + Vector2(0.0, -up), Color(1, 1, 1, a))


## 셰이더가 칠하는 칸 하나 (모양을 그리는 것이 아니다). UV = 나무 축을 따라·구르는 쪽으로 반지름의 배수. 빨강 0 = 그늘.
func _quad(at: Vector2, c: Color) -> void:
	var lx := half / d.radius + PAD - 1.0
	var ax := way.orthogonal()
	var pts := PackedVector2Array()
	var uv := PackedVector2Array([Vector2(-lx, -PAD), Vector2(lx, -PAD), Vector2(lx, PAD), Vector2(-lx, PAD)])
	for p in uv:
		pts.append(at + (ax * p.x + way * p.y) * d.radius)
	draw_polygon(pts, PackedColorArray([c]), uv)
