class_name FrenzyAuraFx
extends Node2D
## 광폭 기운 (FrenzyAuraData, 12-23): 몸 그림 뒤에 그린다. 방법마다 그리기 호출 — 피어오름 1 · 붓 가닥 1 · 바닥+공기 2.
## 붙는 자리는 몸 그림의 발밑 가운데, 크기는 그려진 몸(스프라이트 칸 × 배율)에서 — 사람 몸도 거인도 같은 길.
## 시뮬(GameTime.clock)에는 붙지 않는다. 그림 난수는 VfxRng만.

const NAME := "FrenzyAuraFx"
const RISE := preload("res://shaders/frenzy_rise.gdshader")
const POOL := preload("res://shaders/frenzy_pool.gdshader")
const STRAND := preload("res://shaders/frenzy_strand.gdshader")
## 스프라이트 칸에서 몸이 차지하는 몫 (너비, 키)과 칸 가운데에서 발까지.
const BODY := Vector2(0.42, 0.72)
const FEET := 0.36
const NODES := 12

var enemy: Enemy
var data: FrenzyAuraData
var _clock := 0.0
var _mats: Array[ShaderMaterial] = []
var _list: Array[Dictionary] = []
var _next := 0.0
var _side := 1.0
var _strip := BrushStrip.new()


static func attach(e: Enemy, d: FrenzyAuraData) -> FrenzyAuraFx:
	if e == null or d == null or e.sprite == null or GameTime.clock.is_valid():
		return null
	var n := FrenzyAuraFx.new()
	n.name = NAME
	n.enemy = e
	n.data = d
	e.add_child(n)
	e.move_child(n, 0)  # 몸 뒤 (바닥 위)
	n._build()
	return n


## 그려진 몸: 너비·키 (세계 px).
static func body_of(e: Enemy) -> Vector2:
	var s := e.sprite
	var t := s.sprite_frames.get_frame_texture(s.animation, 0) if s.sprite_frames and s.sprite_frames.has_animation(s.animation) else null
	var cell := (t.get_size().y if t else 224.0) * absf(s.scale.y)
	return BODY * cell


func _build() -> void:
	var b := body_of(enemy)
	position = Vector2(0, enemy.sprite.position.y + b.y / BODY.y * FEET)
	match data.method:
		FrenzyAuraData.Method.RISE:
			_quad(RISE, Rect2(-b.x * data.size.x * 0.5, -b.y * data.size.y, b.x * data.size.x, b.y * (data.size.y + 0.08)), 1.0)
		FrenzyAuraData.Method.GROUND:
			_quad(POOL, Rect2(-b.x * 2.3, -b.x * 0.95, b.x * 4.6, b.x * 1.9), 1.0)
			_quad(RISE, Rect2(-b.x * data.size.x * 0.55, -b.y * data.size.y, b.x * data.size.x * 1.1, b.y * data.size.y), 0.4)
		FrenzyAuraData.Method.STRAND:
			material = _material(STRAND, 1.0)


func _material(sh: Shader, k: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("ink", data.ink)
	m.set_shader_parameter("main_color", data.main)
	m.set_shader_parameter("light_color", data.light)
	m.set_shader_parameter("strength", data.strength * k)
	m.set_shader_parameter("sparks", data.sparks)
	m.set_shader_parameter("flow", data.flow)
	m.set_shader_parameter("lean", data.lean)
	m.set_shader_parameter("streak", data.streak)
	m.set_shader_parameter("seconds", 0.0)
	m.set_shader_parameter("level", 0.0)
	_mats.append(m)
	return m


func _quad(sh: Shader, r: Rect2, k: float) -> void:
	var c := ColorRect.new()  # 칸 하나 = 그리기 호출 하나 (UV 0~1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = r.position
	c.size = r.size
	c.material = _material(sh, k)
	add_child(c)


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		return
	_clock += delta
	var level := smoothstep(0.0, 1.0, clampf(_clock / maxf(data.ramp, 0.01), 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("seconds", _clock)
		m.set_shader_parameter("level", level)
	if data.method == FrenzyAuraData.Method.STRAND:
		_step(delta)
		queue_redraw()


## 가닥: 발밑 둘레에서 번갈아 좌우로, 고르지 않게 솟는다.
func _step(delta: float) -> void:
	_list = _list.filter(func(s: Dictionary) -> bool: return _clock - float(s["born"]) < float(s["life"]))
	_next -= delta
	while _next <= 0.0:
		_next += data.strand_life / maxf(data.strands, 1.0) * VfxRng.range_f(0.6, 1.4)
		_side = -_side
		_list.append({"born": _clock, "life": data.strand_life * VfxRng.range_f(0.8, 1.3), "x": _side * sqrt(VfxRng.range_f(0.02, 1.0)),
			"h": VfxRng.range_f(0.6, 1.15), "w": VfxRng.range_f(data.strand_width.x, data.strand_width.y), "bend": VfxRng.range_f(-0.35, 0.35), "seed": VfxRng.range_f(0.0, 9.0)})


func _draw() -> void:
	if data == null or data.method != FrenzyAuraData.Method.STRAND or _list.is_empty():
		return
	var b := body_of(enemy)
	_strip.clear()
	for pass_i in 2:  # 먹을 넓게 깔고 그 위에 원소색
		for s in _list:
			_strand(s, b, 1.5 if pass_i == 0 else 0.85, data.ink if pass_i == 0 else data.main.lerp(data.light, float(s["seed"]) / 14.0))
	_strip.flush(self, InkNoise.texture())


func _strand(s: Dictionary, b: Vector2, wide: float, c: Color) -> void:
	var r := (_clock - float(s["born"])) / float(s["life"])
	var head := 1.0 - pow(1.0 - minf(r * 1.5, 1.0), 2.0)
	var tail := smoothstep(0.25, 1.0, r)
	_strip.cut()
	for i in NODES:
		var u := lerpf(tail, head, float(i) / (NODES - 1))
		var k := float(i) / (NODES - 1)
		var x := float(s["x"]) * b.x * data.size.x * 0.36 * (1.0 - 0.35 * u) + sin(u * 3.0 + float(s["seed"])) * float(s["bend"]) * b.x * 0.5 * u + data.lean * u * b.x
		var p := Vector2(x, -u * float(s["h"]) * b.y * data.size.y)
		var half := float(s["w"]) * b.x * wide * 0.5 * smoothstep(0.0, 0.45, k) * (1.0 - smoothstep(0.6, 1.0, k) * 0.95)
		_strip.pair(p - Vector2(half, 0), p + Vector2(half, 0), float(s["seed"]) + u * 0.6, Color(c, c.a * (1.0 - smoothstep(0.7, 1.0, r))), Color(c, c.a * (1.0 - smoothstep(0.7, 1.0, r))))
