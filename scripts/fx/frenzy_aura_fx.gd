class_name FrenzyAuraFx
extends Node2D
## 광폭 기운 (FrenzyAuraData, 12-23): 몸 그림 뒤에 그린다. 방법마다 그리기 호출 — 피어오름 1 · 바닥+공기 2.
## 붙는 자리는 몸 그림의 발밑 가운데, 크기는 그려진 몸(스프라이트 칸 × 배율)에서 — 사람 몸도 거인도 같은 길.
## 시뮬(GameTime.clock)에는 붙지 않는다. 그림 난수는 VfxRng만.

const NAME := "FrenzyAuraFx"
const RISE := preload("res://shaders/frenzy_rise.gdshader")
const POOL := preload("res://shaders/frenzy_pool.gdshader")
## 스프라이트 칸에서 몸이 차지하는 몫 (너비, 키)과 칸 가운데에서 발까지.
const BODY := Vector2(0.42, 0.72)
const FEET := 0.36
## 결 크기의 기준 몸 키 (와키, 세계 px): 거인은 결을 촘촘히 해 나무 둥치처럼 늘어나지 않게.
const REF_H := 245.0

## 가벼운 길 (잡음 읽기 하나 줄임): 지금은 "낮음" 화질 설정이 게임에 없어 꺼져 있다 — 생기면 여기를 켠다.
static var light := false

var enemy: Enemy
var data: FrenzyAuraData
var _clock := 0.0
var _mats: Array[ShaderMaterial] = []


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
			_quad(POOL, Rect2(-b.x * 2.2, -b.x * 0.9, b.x * 4.4, b.x * 1.8), 0.8)
			_quad(RISE, Rect2(-b.x * data.size.x * 0.55, -b.y * data.size.y * 0.62, b.x * data.size.x * 1.1, b.y * data.size.y * 0.68), 0.8).set_shader_parameter("gap", 0.0)


func _material(sh: Shader, k: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("ink", data.ink)
	m.set_shader_parameter("main_color", data.main)
	m.set_shader_parameter("light_color", data.light)
	m.set_shader_parameter("strength", data.strength * k)
	m.set_shader_parameter("sparks", data.sparks)
	m.set_shader_parameter("smoke", data.smoke)
	m.set_shader_parameter("thin", light)
	m.set_shader_parameter("cells", clampf(pow(body_of(enemy).y / REF_H, 0.75), 0.8, 3.0))
	m.set_shader_parameter("flow", data.flow)
	m.set_shader_parameter("lean", data.lean)
	m.set_shader_parameter("streak", data.streak)
	m.set_shader_parameter("seconds", 0.0)
	m.set_shader_parameter("level", 0.0)
	_mats.append(m)
	return m


func _quad(sh: Shader, r: Rect2, k: float) -> ShaderMaterial:
	var c := ColorRect.new()  # 칸 하나 = 그리기 호출 하나 (UV 0~1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = r.position
	c.size = r.size
	var m := _material(sh, k)
	c.material = m
	add_child(c)
	return m


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		return
	_clock += delta
	var level := smoothstep(0.0, 1.0, clampf(_clock / maxf(data.ramp, 0.01), 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("seconds", _clock)
		m.set_shader_parameter("level", level)
