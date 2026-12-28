class_name FrenzyAuraFx
extends Node2D
## 광폭 기운 (FrenzyAuraData, 12-23): 몸 윤곽에서 나와 몸 뒤로 솟는다. 뿌리 = 그 틀의 몸 그림(3D 화면) 윤곽이라 자세가 바뀌어도 틈이 없다.
## 그리기 호출 3: 뿌리 지도(작은 화면) + 몸 뒤 기운 + 몸 앞 가는 획. 틀마다 하는 일은 셰이더 값 넣기뿐 (꼭짓점을 새로 만들지 않는다).
## 무적(광폭 외침·단계 무적)인 동안 두껍게 감싸고, 칠 때마다 붓 획이 튕겨 나가고, 풀리는 순간 위로 확 걷혀 얇아진다 — "이제 박힌다" (사용자 12-23).
## 크기는 그려진 몸(스프라이트 칸 × 배율)에서 — 사람 몸도 거인도 같은 길. 시뮬(GameTime.clock)에는 붙지 않는다.

const NAME := "FrenzyAuraFx"
const RISE := preload("res://shaders/frenzy_rise.gdshader")
const FIELD := preload("res://shaders/frenzy_field.gdshader")
## 뿌리 지도의 크기 (작은 화면 하나, 몸 윤곽에서 오른 만큼).
const FIELD_SIZE := Vector2i(96, 144)
## 스프라이트 칸에서 몸이 차지하는 몫 (너비, 키)과 칸 가운데에서 발까지.
const BODY := Vector2(0.42, 0.72)
const FEET := 0.36
## 결 크기의 기준 몸 키 (와키, 세계 px): 거인은 결을 촘촘히.
const REF_H := 245.0
## 몸 키가 기준의 이 배(시작, 다 됨)면 거인: 솟는 키가 더 들쭉날쭉하고 빠르게, 덜 높게.
const GIANT := Vector2(1.35, 1.7)
const GIANT_STRENGTH := 0.85
const GIANT_JAG := 0.85
const GIANT_FLOW := 1.5
## 윤곽에서 솟는 거리 (몸 키의 몫: 사람, 거인), 칸 너비 (스프라이트 칸의 몫)와 그 상한(세계 px, 세로 화면 너비 660쯤).
const REACH := Vector2(0.95, 0.6)
const WIDE := 1.2
const MAX_W := 560.0
## 끌림: 움직이는 빠르기 × 이 초만큼 끝이 뒤로 휜다 (솟는 거리의 TRAIL_MAX까지), 따라가는 빠르기(1/초 — 두세 틀 늦게).
const TRAIL_SEC := 0.2
const TRAIL_MAX := 0.6
const TRAIL_RATE := 18.0

## 켜고 끄기 (프로젝트 설정 hh/fx/frenzy_aura): 2 = 다, 1 = 가벼운 길 (잡음 읽기 하나 줄임, 눈으로 구별 안 됨), 0 = 끔 (S20 견주기용).
const SWITCH := "hh/fx/frenzy_aura"

var enemy: Enemy
var data: FrenzyAuraData
var _el: FrenzyElementData  # 몸빛 (FrenzyBodyLight)
var _hush := 1.0  # 몸빛 몫 (필살 금빛 동안 낮춤)
var shell := 0.0
var burst := 0.0
var _clock := 0.0
var _body := Vector2.ZERO
var _reach := 100.0
var _rect := Rect2()
var _trail := Vector2.ZERO
var _was := Vector2.ZERO
var _field: SubViewport
var _root_mat: ShaderMaterial
var _mats: Array[ShaderMaterial] = []
var _over: Node2D
var _hips: Live3DBonePoints
var _back: ColorRect
var _front: ColorRect
var _bounced := -1.0
var _turn := 0
## 빠져나감 (BossRelease): 전체 초 (0 = 늘 타는 광폭 기운), 솟는 거리의 배.
var _leave := 0.0
var _tall := 1.0
## 누운 몸이 안 잘리게 3D 칸을 넓힌 배 (Live3DRig.widen): 그만큼 칸에서 몸이 작다.
var _wide := 1.0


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


## 몸에서 한 번 크게 피어올랐다가 사라진다 (쓰러짐·기꺾, BossRelease). 쓰러진 몸에도 붙는다.
static func release(e: Enemy, d: FrenzyAuraData, secs: float, tall: float, wide: float = 1.0) -> FrenzyAuraFx:
	var n := attach(e, d)
	if n:
		n.name = NAME + "Leave"
		n._leave = secs
		n._tall = tall
		n._wide = maxf(wide / float(e.get_meta(EnemySprite.ROOM, 1.0)), 1.0)  # body_of가 늘 넓은 칸 몫은 이미 뺐다
		n._fit()
	return n


## 빠져나가는 진하기 (순수): 확 피어나 머물다 끝 45%에 걷힌다.
static func leaving(t: float, secs: float) -> float:
	return smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(secs * 0.55, secs, t))


static func mode() -> int:
	return int(ProjectSettings.get_setting(SWITCH, 2))


## 거인인 정도 (0 사람 ~ 1 거인, 순수 계산).
static func giant_of(body_h: float) -> float:
	return smoothstep(GIANT.x, GIANT.y, body_h / REF_H)


## 그려진 몸: 너비·키 (세계 px). 맞을 때 눌리는 배율은 빼고 쉬는 크기로.
static func body_of(e: Enemy) -> Vector2:
	var s := e.sprite
	var t := s.sprite_frames.get_frame_texture(s.animation, 0) if s.sprite_frames and s.sprite_frames.has_animation(s.animation) else null
	var cell := (t.get_size().y if t else 224.0) * EnemySprite.base_scale(e) / float(e.get_meta(EnemySprite.ROOM, 1.0))
	return BODY * cell


## 지금 쳐도 안 박히는가 (BossHitTier.BOUNCE와 같은 조건).
static func guarded(e: Enemy) -> bool:
	return e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e)


func _build() -> void:
	_field = SubViewport.new()
	_field.size = FIELD_SIZE
	_field.disable_3d = true
	_field.gui_disable_input = true
	_field.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_field)
	var fr := ColorRect.new()
	fr.size = FIELD_SIZE
	_root_mat = ShaderMaterial.new()
	_root_mat.shader = FIELD
	fr.material = _root_mat
	_field.add_child(fr)
	_el = BossFrenzyAura.element_of(enemy)
	_back = _quad(self)
	_over = Node2D.new()  # 몸 그림 바로 위: 가는 획 (무적 동안은 허리 아래를 더 감싼다)
	enemy.add_child(_over)
	enemy.move_child(_over, enemy.sprite.get_index() + 1)
	tree_exiting.connect(func() -> void:
		_dark()
		if is_instance_valid(_over):
			_over.queue_free())
	_front = _quad(_over)
	(_front.material as ShaderMaterial).set_shader_parameter("front", true)
	_hips = Live3DBonePoints.new(MetaRef.live(enemy, EnemySprite3D.META), PackedStringArray(["Hips"]))
	_fit()
	_was = _hip()
	_follow(0.0)
	shell = 1.0 if guarded(enemy) else 0.0
	if not enemy.health.damaged.is_connected(_on_hit):
		enemy.health.damaged.connect(_on_hit)


## 지금 몸 크기에 맞춘다: 붙을 때와 몸이 바뀔 때 (모용희 얼음 거인 변신 등).
func _fit() -> void:
	_body = body_of(enemy) / _wide
	var b := _body
	var g := giant_of(b.y)
	_reach = b.y * lerpf(REACH.x, REACH.y, g) * _tall
	var cell := b.y / BODY.y
	var w := minf(cell * WIDE, MAX_W)
	_rect = Rect2(-w * 0.5, -b.y * 1.12 - _reach, w, b.y * 1.24 + _reach)  # 발이 0
	for c: ColorRect in [_back, _front]:
		c.position = _rect.position
		c.size = _rect.size
	for m in _mats:
		m.set_shader_parameter("span", _rect.size / _reach)
		m.set_shader_parameter("jag", lerpf(data.jag, GIANT_JAG, g))
		m.set_shader_parameter("strength", data.strength * lerpf(1.0, GIANT_STRENGTH, g))
		m.set_shader_parameter("flow", lerpf(data.flow, GIANT_FLOW, g))
		m.set_shader_parameter("cells", lerpf(1.0, 1.35, g))
		m.set_shader_parameter("foot", _body.x * 0.78 / w)
	_root_mat.set_shader_parameter("reach", _reach / _rect.size.y)
	_root_mat.set_shader_parameter("soft", _reach * 0.06 / w)


func _quad(host: Node) -> ColorRect:
	var m := ShaderMaterial.new()
	m.shader = RISE
	m.set_shader_parameter("field", _field.get_texture())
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
	if _leave > 0.0 and is_instance_valid(enemy):
		_step_leave(delta)
		return
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		_dark()
		if is_instance_valid(_front):
			_front.visible = false
		return
	_clock += delta
	if absf(body_of(enemy).y / maxf(_body.y, 1.0) - 1.0) > 0.03:
		_fit()
	_follow(delta)
	step(delta, guarded(enemy))
	var level := smoothstep(0.0, 1.0, clampf(_clock / maxf(data.ramp, 0.01), 0.0, 1.0))
	for m in _mats:
		m.set_shader_parameter("seconds", _clock)
		m.set_shader_parameter("level", level)
		m.set_shader_parameter("shell", shell)
		m.set_shader_parameter("burst", burst)
	if _el:
		_hush = move_toward(_hush, _el.body_quiet if PilsalBodyGold.on(enemy) else 1.0, delta * 5.0)
	FrenzyBodyLight.step(enemy, _el, level * _hush, _clock)
	visible = enemy.sprite.visible
	_front.visible = visible


## 몸빛 끔 (쓰러짐·기운이 걷힘).
func _dark() -> void:
	if is_instance_valid(enemy):
		FrenzyBodyLight.step(enemy, _el, 0.0, 1.0)


## 빠져나가는 동안 몸 뒤 바닥의 먹 그늘: 밝은 바닥에서도 원소가 또렷하게 (기운보다 뒤에 그려진다, 그리기 하나).
func _draw() -> void:
	if _leave > 0.0:
		var a := leaving(_clock, _leave)
		InkPaint.wash(self, Vector2(0, -_body.y * 0.55), _body.y * 0.95, Color(0.03, 0.03, 0.05, 0.36 * a))


func _step_leave(delta: float) -> void:
	_clock += delta
	queue_redraw()
	if _clock >= _leave:
		queue_free()
		return
	_follow(delta)
	for m in _mats:
		m.set_shader_parameter("seconds", _clock)
		m.set_shader_parameter("level", leaving(_clock, _leave))
		m.set_shader_parameter("shell", 0.25)  # 껍질은 혀를 뭉개 휘장처럼 만든다: 조금만
		m.set_shader_parameter("rest", 1.0)
		m.set_shader_parameter("flow", data.flow * 1.7)  # 빨려 올라가듯
		m.set_shader_parameter("burst", 0.6 * maxf(1.0 - _clock / 0.25, 0.0))  # 피어나는 순간만 확 밝게 (오래 두면 빛이 바랜다)


## 몸 그림에 붙는다: 칸 자리, 칸 → 몸 그림 자리, 끌림. 몸은 늘 지금 자리 (늦는 것은 기운의 끝뿐).
func _follow(delta: float) -> void:
	var sp := enemy.sprite
	var hip := _hip()
	var feet := Vector2(hip.x, sp.position.y + _body.y / BODY.y * FEET)
	global_position = enemy.global_position + feet
	_over.position = feet
	var now := enemy.global_position + hip
	if delta > 0.0:
		var v := (now - _was) / delta
		var want := (-v * TRAIL_SEC).limit_length(_reach * TRAIL_MAX)
		_trail = _trail.lerp(want, 1.0 - exp(-delta * TRAIL_RATE))
	_was = now
	var tex := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame) if sp.sprite_frames and sp.sprite_frames.has_animation(sp.animation) else null
	if tex == null:
		return
	var region := Vector4(0, 0, 1, 1)
	var src := tex
	var at := tex as AtlasTexture
	if at and at.atlas:
		var full := at.atlas.get_size()
		region = Vector4(at.region.position.x / full.x, at.region.position.y / full.y, at.region.size.x / full.x, at.region.size.y / full.y)
		src = at.atlas
	var inv := sp.global_transform.affine_inverse() * Transform2D(0.0, global_position + _rect.position)
	var ts := tex.get_size()
	var o := _uv(inv * Vector2.ZERO, ts, sp)
	_root_mat.set_shader_parameter("body_tex", src)
	_root_mat.set_shader_parameter("region", region)
	_root_mat.set_shader_parameter("o", o)
	_root_mat.set_shader_parameter("mx", _uv(inv * Vector2(_rect.size.x, 0), ts, sp) - o)
	_root_mat.set_shader_parameter("my", _uv(inv * Vector2(0, _rect.size.y), ts, sp) - o)
	_root_mat.set_shader_parameter("trail", _trail / _rect.size)
	var foot_y := -_rect.position.y / _rect.size.y
	for m in _mats:
		m.set_shader_parameter("trail", _trail / _rect.size)
		m.set_shader_parameter("torso", Vector3(foot_y - _body.y / _rect.size.y, foot_y, 0.5))


## 스프라이트 안 자리 → 그림 자리 (0~1, 뒤집힘 포함).
static func _uv(local: Vector2, ts: Vector2, sp: AnimatedSprite2D) -> Vector2:
	var u := (local - sp.offset) / ts + (Vector2(0.5, 0.5) if sp.centered else Vector2.ZERO)
	return Vector2(1.0 - u.x, u.y) if sp.flip_h else u


## 재기용 (tools/shots/aura_root_probe): 몸 앞에 그리는 칸, 기운 뿌리의 세계 x.
func parts() -> Array:
	return [_over] if is_instance_valid(_over) else []


func root_x() -> float:
	return global_position.x


func _hip_x() -> float:
	return _hip().x


## 그려진 몸의 가운데 (적 원점에서): 3D 자세는 원점에서 비껴 서서 골반 뼈를 따른다. 3D가 아니면 그림 가운데.
func _hip() -> Vector2:
	if not _hips.ready() or _hips.ids[0] < 0:
		return Vector2(0, enemy.sprite.position.y)
	var h := _hips.to_node(enemy, enemy, _hips.px(0))
	return Vector2(clampf(h.x, -_body.x, _body.x), h.y)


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
