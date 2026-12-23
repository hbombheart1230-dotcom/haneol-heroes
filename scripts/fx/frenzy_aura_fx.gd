class_name FrenzyAuraFx
extends Node2D
## 광폭 기운 (FrenzyAuraData, 12-23): 몸 그림 뒤에 그린다. 그리기 호출 1 (바닥 빛을 켜면 +1, 무적 동안 몸 앞 껍질 +1).
## 무적(광폭 외침·단계 무적)인 동안 두껍게 감싸고, 칠 때마다 붓 획이 튕겨 나가고, 풀리는 순간 위로 확 걷혀 얇아진다 — "이제 박힌다" (사용자 12-23).
## 크기는 그려진 몸(스프라이트 칸 × 배율)에서 — 사람 몸도 거인도 같은 길. 시뮬(GameTime.clock)에는 붙지 않는다.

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
var shell := 0.0
var burst := 0.0
var _clock := 0.0
var _body := Vector2.ZERO
var _feet := Vector2.ZERO
var _mats: Array[ShaderMaterial] = []
var _back: ColorRect
var _front: ColorRect
var _bounced := -1.0
var _turn := 0


static func attach(e: Enemy, d: FrenzyAuraData) -> FrenzyAuraFx:
	if e == null or d == null or e.sprite == null or GameTime.clock.is_valid():
		return null
	var n := FrenzyAuraFx.new()
	n.name = NAME
	n.enemy = e
	n.data = d
	# 광폭 고리와 같은 층(무대 장치: 바닥 위·모든 몸 아래)에서 대장을 따라간다 — 큰 기운이 뒤에 선 졸병을 가리지 않게.
	# (z -1은 사람 몸 대장에서 바닥 밑으로 들어간다.) 그 층이 없으면 (시험) 몸 바로 뒤.
	var host := e.get_tree().get_first_node_in_group(StageHazards.GROUP) if e.is_inside_tree() else null
	if host:
		host.add_child(n)
		e.tree_exiting.connect(n.queue_free)
	else:
		e.add_child(n)
		e.move_child(n, 0)
	n._build()
	return n


## 그려진 몸: 너비·키 (세계 px).
static func body_of(e: Enemy) -> Vector2:
	var s := e.sprite
	var t := s.sprite_frames.get_frame_texture(s.animation, 0) if s.sprite_frames and s.sprite_frames.has_animation(s.animation) else null
	var cell := (t.get_size().y if t else 224.0) * absf(s.scale.y)
	return BODY * cell


## 지금 쳐도 안 박히는가 (BossHitTier.BOUNCE와 같은 조건).
static func guarded(e: Enemy) -> bool:
	return e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e)


func _build() -> void:
	_body = body_of(enemy)
	var b := _body
	_feet = Vector2(0, enemy.sprite.position.y + b.y / BODY.y * FEET)
	global_position = enemy.global_position + _feet
	if data.floor_glow > 0.0:
		_quad(self, POOL, Rect2(-b.x * 2.2, -b.x * 0.9, b.x * 4.4, b.x * 1.8)).set_shader_parameter("strength", data.floor_glow)
	var r := Rect2(-b.x * data.size.x * 0.5, -b.y * data.size.y, b.x * data.size.x, b.y * (data.size.y + 0.08))
	_quad(self, RISE, r)
	_back = get_child(-1)
	_back.pivot_offset = Vector2(r.size.x * 0.5, r.size.y)
	var over := Node2D.new()  # 무적 껍질: 몸 그림 바로 위
	over.position = _feet
	enemy.add_child(over)
	enemy.move_child(over, enemy.sprite.get_index() + 1)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(over):
			over.queue_free())
	_quad(over, RISE, r).set_shader_parameter("front", true)
	_front = over.get_child(0)
	_front.pivot_offset = _back.pivot_offset
	shell = 1.0 if guarded(enemy) else 0.0
	if not enemy.health.damaged.is_connected(_on_hit):
		enemy.health.damaged.connect(_on_hit)


func _quad(host: Node, sh: Shader, r: Rect2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("ink", data.ink)
	m.set_shader_parameter("deep_color", data.deep)
	m.set_shader_parameter("main_color", data.main)
	m.set_shader_parameter("light_color", data.light)
	m.set_shader_parameter("strength", data.strength)
	m.set_shader_parameter("sparks", data.sparks)
	m.set_shader_parameter("thin", light)
	m.set_shader_parameter("cells", clampf(pow(_body.y / REF_H, 0.6), 0.8, 3.0))
	m.set_shader_parameter("flow", data.flow)
	m.set_shader_parameter("lean", data.lean)
	m.set_shader_parameter("streak", data.streak)
	m.set_shader_parameter("level", 0.0)
	_mats.append(m)
	var c := ColorRect.new()  # 칸 하나 = 그리기 호출 하나 (UV 0~1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = r.position
	c.size = r.size
	c.material = m
	host.add_child(c)
	return m


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		if is_instance_valid(_front):
			_front.visible = false
		return
	_clock += delta
	global_position = enemy.global_position + _feet
	step(delta, guarded(enemy))
	var level := smoothstep(0.0, 1.0, clampf(_clock / maxf(data.ramp, 0.01), 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("seconds", _clock)
		m.set_shader_parameter("level", level)
		m.set_shader_parameter("shell", shell)
		m.set_shader_parameter("burst", burst)
	_back.scale = Vector2(1.0 + 0.25 * burst, 1.0 + 0.3 * burst)
	_front.scale = Vector2(1.0 + 0.5 * (1.0 - burst) * float(burst > 0.0), 1.0 + 0.8 * (1.0 - burst) * float(burst > 0.0))
	_front.visible = shell > 0.01 or burst > 0.01


## 껍질: 무적이면 빠르게 차고, 풀리는 순간 걷힘(burst)이 1에서 0으로.
func step(delta: float, guard: bool) -> void:
	if not guard and shell > 0.5 and burst <= 0.0:
		burst = 1.0
		shell = 0.0
	burst = maxf(burst - delta / maxf(data.burst_time, 0.01), 0.0)
	shell = move_toward(shell, 1.0 if guard else 0.0, delta * 5.0)


## 무적인 대장을 쳤다 (damaged는 피해 0이어도 온다): 맞은 쪽에서 붓 획이 비껴 튕긴다. 숫자·소리·멈칫은 BossHitTier 몫.
func _on_hit(_e: Node, _t: HealthActionType.Enum, _a: int, _i: int, _m: float, _applied: int) -> void:
	var fb := Feedback.instance
	if shell < 0.5 or _clock - _bounced < data.bounce_gap or fb == null or fb.fx == null:
		return
	_bounced = _clock
	_turn += 1
	var hero := MetaRef.valid(enemy.target) as Node2D
	var out := (hero.global_position - enemy.global_position).normalized() if hero else Vector2.DOWN
	var at := enemy.global_position + Vector2(0, -_body.y * 0.3) + out * _body.x * 0.55
	for i in data.bounce_strokes:
		var side := (float(i) - (data.bounce_strokes - 1) * 0.5) * 0.75 + (0.3 if _turn % 2 == 0 else -0.3)
		fb.fx.add_brush(InkPaint.STROKE, at, out.rotated(side), data.bounce_px * (1.0 - 0.2 * (i % 2)), 17.0, 0.2, data.light if i % 2 == 0 else data.main)
