class_name LogRollFx
extends Node2D
## 띠를 따라 구르는 통나무 그림 (37, BossMarkData.roll): 치기 조금 전 띠 밖에서 굴러 와, 치는 순간부터 띠를 처음부터 끝까지 지난다.
## 자리는 LogRollMark(판정)의 것 그대로 — 그림이 몸을 지나는 때가 맞는 때다. 지나는 자리마다 바닥이 답한다 (BossMarkData.hit).
## 픽셀마다 비춰 그린 둥근 나무라 (log_roll.gdshader) 간 만큼 껍질이 돈다. 그리기 한 번 (그늘 + 나무).

const SHADER := preload("res://shaders/log_roll.gdshader")
const PAD := 1.25  ## 칸이 나무보다 이만큼 넓다 (반지름의 몫)

var d: LogRollData
var mark: LogRollMark
var way := Vector2.RIGHT
var half := 48.0
var band := 1500.0
var _hit: BossHitData
var _wide := 100.0
var _spots := PackedFloat32Array()  # 바닥이 답할 자리 (way로 잰 px, 구르는 차례)
var _next := 0
var _t := -INF  # 치는 순간부터 잰 초


static func attach(m: LogRollMark) -> LogRollFx:
	var host := m.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var f := LogRollFx.new()
	f.d = m.data.roll
	f.mark = m
	f.half = m.data.band_width * 0.5 * f.d.long_k
	f.way = m.way()
	f.band = m.band_len()
	f._hit = m.data.hit
	f._wide = m.data.band_width
	for p in BossHitFx.along(Vector2.ZERO, f.way, f.band, f._wide):
		f._spots.append(p.dot(f.way))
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


## 띠가 사라진다: 다 굴렀거나 영웅에게 닿은 것이면 제 시계로 마저 구르고, 끊기거나 치워졌으면 같이 사라진다.
func _mark_gone() -> void:
	if mark != null and mark.done:
		_t = mark._age
		mark = null
	else:
		queue_free()


func _process(delta: float) -> void:
	if mark == null:
		_t += delta
		if _t > d.span(band) + d.after + d.fade:
			queue_free()
			return
	else:
		if not mark.struck:
			_t = mark._age if mark.rolling else -mark.time_left()
		if way != mark.way():  # 예고 중에 띠가 돌았다
			way = mark.way()
			(material as ShaderMaterial).set_shader_parameter("axis", way.orthogonal())
		global_position = mark.global_position
	while _next < _spots.size() and _t >= 0.0 and d.at(_t, band) >= _spots[_next]:
		BossHitFx.play(_hit, global_position + way * _spots[_next], _wide * BossHitFx.BAND_R)
		_next += 1
	queue_redraw()


func _draw() -> void:
	var a := d.alpha(_t, band)
	if a <= 0.0 or (mark != null and mark._must_hidden):
		return
	var far := d.at(_t, band)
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
