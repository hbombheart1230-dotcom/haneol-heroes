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
## 몸 키가 기준의 이 배(시작, 다 됨)면 거인: 들쭉날쭉한 봉우리에 칸도 더 넓고 높게, 더 빠르게.
const GIANT := Vector2(1.35, 1.7)
const GIANT_SIZE := Vector2(2.1, 1.45)
## 거인 진하기 ×, 무적이 풀린 뒤 남는 키: 화면 절반을 덮어 불바닥·예고가 묻히지 않게 (메인 12-23). 1.3 × 0.68은 몸보다 낮아 광폭이 안 보였다: 풀린 뒤에도 머리 위로 남게 (1.45 × 0.82 = 1.19).
const GIANT_STRENGTH := 0.8
const GIANT_REST := 0.82
## 칸 너비는 이 px(세계)를 안 넘는다: 세로 화면 너비가 660쯤이라 양옆 바닥이 남게.
const MAX_W := 480.0
const GIANT_FLOW := 1.5

## 켜고 끄기 (프로젝트 설정 hh/fx/frenzy_aura): 2 = 다, 1 = 가벼운 길 (잡음 읽기 하나 줄임, 눈으로 구별 안 됨), 0 = 끔 (S20 견주기용).
const SWITCH := "hh/fx/frenzy_aura"

var enemy: Enemy
var data: FrenzyAuraData
var shell := 0.0
var burst := 0.0
var _clock := 0.0
var _body := Vector2.ZERO
var _feet := Vector2.ZERO
var _mats: Array[ShaderMaterial] = []
var _pool: ColorRect
var _over: Node2D
var _hips: Live3DBonePoints
var _back: ColorRect
var _front: ColorRect
var _bounced := -1.0
var _turn := 0


static func attach(e: Enemy, d: FrenzyAuraData) -> FrenzyAuraFx:
	if e == null or d == null or e.sprite == null or GameTime.clock.is_valid() or mode() <= 0:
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


static func mode() -> int:
	return int(ProjectSettings.get_setting(SWITCH, 2))


## 거인인 정도 (0 사람 ~ 1 거인, 순수 계산).
static func giant_of(body_h: float) -> float:
	return smoothstep(GIANT.x, GIANT.y, body_h / REF_H)


## 그려진 몸: 너비·키 (세계 px). 맞을 때 눌리는 배율은 빼고 쉬는 크기로.
static func body_of(e: Enemy) -> Vector2:
	var s := e.sprite
	var t := s.sprite_frames.get_frame_texture(s.animation, 0) if s.sprite_frames and s.sprite_frames.has_animation(s.animation) else null
	var cell := (t.get_size().y if t else 224.0) * EnemySprite.base_scale(e)
	return BODY * cell


## 지금 쳐도 안 박히는가 (BossHitTier.BOUNCE와 같은 조건).
static func guarded(e: Enemy) -> bool:
	return e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e)


func _build() -> void:
	if data.floor_glow > 0.0:
		_pool = _quad(self, POOL)
		(_pool.material as ShaderMaterial).set_shader_parameter("strength", data.floor_glow)
	_back = _quad(self, RISE)
	_over = Node2D.new()  # 무적 껍질: 몸 그림 바로 위
	enemy.add_child(_over)
	enemy.move_child(_over, enemy.sprite.get_index() + 1)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(_over):
			_over.queue_free())
	_front = _quad(_over, RISE)
	(_front.material as ShaderMaterial).set_shader_parameter("front", true)
	_hips = Live3DBonePoints.new(MetaRef.live(enemy, EnemySprite3D.META), PackedStringArray(["Hips"]))
	_fit()
	_feet.x = _hip_x()
	shell = 1.0 if guarded(enemy) else 0.0
	if not enemy.health.damaged.is_connected(_on_hit):
		enemy.health.damaged.connect(_on_hit)


## 지금 몸 크기에 맞춘다: 붙을 때와 몸이 바뀔 때 (모용희 얼음 거인 변신 등).
func _fit() -> void:
	_body = body_of(enemy)
	var b := _body
	var g := giant_of(b.y)
	_feet = Vector2(_feet.x, enemy.sprite.position.y + b.y / BODY.y * FEET)
	global_position = enemy.global_position + _feet
	_over.position = _feet
	if _pool:
		_pool.position = Vector2(-b.x * 2.2, -b.x * 0.9)
		_pool.size = Vector2(b.x * 4.4, b.x * 1.8)
	var size := data.size.lerp(GIANT_SIZE, g)
	size.x = minf(size.x, MAX_W / b.x)
	for c: ColorRect in [_back, _front]:
		c.position = Vector2(-b.x * size.x * 0.5, -b.y * size.y)
		c.size = Vector2(b.x * size.x, b.y * (size.y + 0.08))
		c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
	for m in _mats:
		m.set_shader_parameter("jag", g)
		m.set_shader_parameter("strength", data.strength * lerpf(1.0, GIANT_STRENGTH, g))
		m.set_shader_parameter("rest", lerpf(data.rest, GIANT_REST, g))
		m.set_shader_parameter("flow", lerpf(data.flow, GIANT_FLOW, g))
		m.set_shader_parameter("cells", clampf(pow(b.y / REF_H, 0.6), 0.8, 3.0))


func _quad(host: Node, sh: Shader) -> ColorRect:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("ink", data.ink)
	m.set_shader_parameter("deep_color", data.deep)
	m.set_shader_parameter("main_color", data.main)
	m.set_shader_parameter("light_color", data.light)
	m.set_shader_parameter("strength", data.strength)
	m.set_shader_parameter("sparks", data.sparks)
	m.set_shader_parameter("thin", mode() == 1)
	m.set_shader_parameter("lean", data.lean)
	m.set_shader_parameter("streak", data.streak)
	m.set_shader_parameter("tongue", data.tongue)
	m.set_shader_parameter("rest", data.rest)
	m.set_shader_parameter("level", 0.0)
	_mats.append(m)
	var c := ColorRect.new()  # 칸 하나 = 그리기 호출 하나 (UV 0~1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = m
	host.add_child(c)
	return c


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		if is_instance_valid(_front):
			_front.visible = false
		return
	_clock += delta
	if absf(body_of(enemy).y / maxf(_body.y, 1.0) - 1.0) > 0.03:
		_fit()
	_feet.x = lerpf(_feet.x, _hip_x(), 1.0 - exp(-delta * 9.0))
	global_position = enemy.global_position + _feet
	_over.position = _feet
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


## 재기용 (tools/shots/aura_root_probe): 몸 앞에 그리는 칸, 기운 뿌리의 세계 x.
func parts() -> Array:
	return [_over] if is_instance_valid(_over) else []


func root_x() -> float:
	return global_position.x


## 그려진 몸의 가운데 (원점에서 옆으로 몇 px): 3D 자세는 원점에서 비껴 서서 (구루시마) 골반 뼈를 따라간다. 3D가 아니면 0.
func _hip_x() -> float:
	if not _hips.ready() or _hips.ids[0] < 0:
		return 0.0
	return clampf(_hips.to_node(enemy, enemy, _hips.px(0)).x, -_body.x, _body.x)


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
