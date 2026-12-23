class_name BossFlingView
extends Node2D
## 오이당 배 튕기기 그림 (BossFling, 27): 예고 동안 온몸이 위에서 꾹꾹 세 번 눌리고 (갈수록 깊고 짧게), 끝 HOLD초는 꽉 눌린 채 멈춘다 — 그 멈춤이 신호.
## 치는 순간 위로 늘어나며 배로 들이받고 두 번 출렁이며 돌아온다. 발은 땅에 붙어 있다 (EnemySprite.pose가 발 기준으로 누름).
## 눌릴 때마다 발밑 이끼 먼지가 붓결로 양옆에 밀려나고, 치면 겨눈 쪽으로 바람 줄기가 뻗는다. 고리도 덧그린 것도 없다.
## 먼지·바람은 셰이더 하나씩 (먼지는 눌린 뒤에만, 바람은 친 뒤에만 그린다), 꼭짓점은 처음 한 번, 틀마다 값만.

const BODY := &"boss_fling_body"  # 우두머리 meta: 친 때 (-1 = 눌리는 중)
const GUST := preload("res://shaders/belly_gust.gdshader")
const DUST := preload("res://shaders/press_dust.gdshader")
const LIFE := 0.8  ## 출렁임이 다 가라앉는 때 (초)
const HOLD := 0.15  ## 치기 직전 꽉 눌린 채 멈추는 시간 (초)
const PRESS: Array[Vector2] = [Vector2(0.44, 0.55), Vector2(0.33, 0.78), Vector2(0.23, 1.0)]  ## 누름마다 (걸리는 몫, 깊이)
const EASE_UP := 0.68  ## 누름 사이에 되오르는 몫 (깊이 가운데)
const WIDE := Vector2(0.2, 0.1)  ## 가로: 다 눌렸을 때 퍼짐 · 다 늘어났을 때 좁아짐
const TALL := Vector2(0.3, 0.17)  ## 세로: 눌림 · 늘어남
const BUMP := 74.0  ## 들이받으며 앞으로 나가는 거리 (px, 그림만)
const DUST_LIFE := 0.55

var boss: WeakRef
var _serial := 0
var _hit := -1.0
var _t := 0.0
var _r := 400.0
var _half := 1.0
var _aim := Vector2.DOWN
var _gust: Node2D
var _dust: Node2D
var _total := 1.2
var _pressed := 0  # 지금까지 눌린 수
var _puffed := -9.0  # 마지막 먼지가 난 때


static func make(e: Enemy) -> BossFlingView:
	var host := e.get_parent()
	var b := e.attack.data.debuff
	if host == null or b.palette == null:
		return null
	var v := BossFlingView.new()
	v.boss = weakref(e)
	v._serial = e.attack.windup_serial
	v._r = e.attack.data.radius
	v._half = deg_to_rad(e.attack.data.angle_degrees) * 0.5
	v._gust = _quad(v, b.palette.material(GUST), v._r + BossDebuffData.at(b.fling_px, e.difficulty_mode) + 30.0)
	v._dust = _quad(v, b.palette.material(DUST), 440.0)
	v._total = e.attack.windup_left()
	host.add_child(v)
	v.global_position = e.global_position
	v._dust.visible = false
	v._dust.z_as_relative = false
	v._dust.z_index = 6  # 거인 발밑 그늘 위, 발 앞으로 (그늘 밑에 깔려 안 보였다)
	v._gust.visible = false
	v._gust.z_as_relative = false
	v._gust.z_index = 6
	e.set_meta(BODY, -1.0)
	EnemySprite.show_pose(e, &"idle", e.attack.windup_left() + 4.0)  # 마주 선 채 몸만 눌린다 (휘두르는 동작은 몸을 돌린다). 회복이 끝나면 스스로 거둔다
	return v


static func _quad(v: Node2D, m: ShaderMaterial, h: float) -> Node2D:
	var n := Node2D.new()
	n.material = m
	n.draw.connect(func() -> void:
		var q := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
		n.draw_polygon(q, PackedColorArray([Color.WHITE]), q, InkNoise.texture()))
	v.add_child(n)
	return n


## 튕겼다: 영웅이 맞았으면 뒤로 길 한 획.
func strike(p: Player, way: Vector2, px: float) -> void:
	_burst()
	var from := p.global_position.distance_to(global_position)
	(_gust.material as ShaderMaterial).set_shader_parameter("hero", Vector2(way.angle(), from + px))
	if Feedback.instance:
		Feedback.instance.add_trauma(0.5, way)


func miss(_at: Vector2) -> void:
	_burst()


func land(_broken: bool) -> void:
	pass


func _burst() -> void:
	var e := boss.get_ref() as Enemy
	if e == null or _hit >= 0.0:
		return
	_hit = _t
	_aim = e.attack.aim_dir
	e.set_meta(BODY, EnemyAttack.now_sec())
	_puff(1.35)
	_gust.visible = true
	(_gust.material as ShaderMaterial).set_shader_parameter("aim", _aim.angle())
	(_gust.material as ShaderMaterial).set_shader_parameter("half_a", _half)
	(_gust.material as ShaderMaterial).set_shader_parameter("reach", _r)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_buk", 0.0, 0.62)
		fb.play(&"mat_water", 0.0, 0.7)
		fb.add_trauma(0.35, _aim)


## 발밑 먼지 한 번 (세기 k): 먼저 난 것은 이어서 밀려나는 새것으로 바뀐다.
func _puff(k: float) -> void:
	_puffed = _t
	_dust.visible = true
	(_dust.material as ShaderMaterial).set_shader_parameter("power", k)
	(_dust.material as ShaderMaterial).set_shader_parameter("turn", float(_pressed))


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy
	var a := e.attack if e else null
	var mine := a != null and a.windup_serial == _serial
	var since := _t - _hit if _hit >= 0.0 else -1.0
	var over := a == null or (_hit < 0.0 and _t > 0.05 and not (mine and a.state == EnemyAttack.State.WINDUP)) \
		or (since > LIFE and (not mine or a.state != EnemyAttack.State.RECOVER or since > 3.0))
	if over:
		queue_free()
		return
	global_position = e.global_position
	if not mine or e.is_stunned() or BossBreak.broken(e):  # 다른 수·비틀거림이 이어짐: 자세는 놓아 주고 출렁임만 마저
		_let_go(e)
	elif since <= LIFE:
		var rig := EnemySprite3D.rig_of(e)
		if rig:
			rig.play_body("idle", false, 0.0, 0.0)  # 숨 쉬는 동작이 몸을 돌리지 않게
	if _hit < 0.0:
		var n := presses(a.windup_ratio(), _total)
		if n > _pressed:
			_pressed = n
			_puff(PRESS[n - 1].y)
			if Feedback.instance:
				Feedback.instance.play(&"thud", 0.0, 1.15 - 0.15 * n)
				Feedback.instance.add_trauma(0.07 * n)
	else:
		(_gust.material as ShaderMaterial).set_shader_parameter("t", since)
		_gust.visible = since < 0.5
	_dust.visible = _t - _puffed < DUST_LIFE
	(_dust.material as ShaderMaterial).set_shader_parameter("t", _t - _puffed)


func _let_go(e: Enemy) -> void:
	var p: Array = e.get_meta(&"pose", [])
	if p.size() > 0 and p[0] == "idle":
		e.remove_meta(&"pose")


func _exit_tree() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e and (MetaRef.live(e, BossDebuff.VIEW) == self or MetaRef.live(e, BossDebuff.VIEW) == null):  # 새 예고가 이미 제 그림을 걸었으면 그대로
		e.remove_meta(BODY)
		_let_go(e)


## 순수: 예고 진행 k(0~1)에서 멈춤 앞까지의 몫 (total = 예고 초).
static func _before_hold(k: float, total: float) -> float:
	return clampf(k / maxf(1.0 - HOLD / maxf(total, HOLD * 2.0), 0.01), 0.0, 1.0)


## 순수: 지금까지 바닥까지 눌린 수 (0~3).
static func presses(k: float, total: float) -> int:
	var u := _before_hold(k, total)
	var from := 0.0
	var n := 0
	for i in PRESS.size():
		if u >= from + PRESS[i].x * (0.5 if i < PRESS.size() - 1 else 0.85):
			n += 1
		from += PRESS[i].x
	return n


## 순수: 눌린 정도 0~1. 누름마다 빠르게 내려갔다 조금 되오르고, 마지막은 내려간 채 멈춘다. 끊기는 데가 없다.
static func squeeze(k: float, total: float) -> float:
	var u := _before_hold(k, total)
	var at := 0.0
	var from := 0.0
	for i in PRESS.size():
		var deep := PRESS[i].y
		var last := i == PRESS.size() - 1
		var v := (u - from) / PRESS[i].x
		if v < 1.0 or last:
			var down := 0.9 if last else 0.5
			if v <= down:
				return lerpf(at, deep, smoothstep(0.0, 1.0, v / down))
			return deep if last else lerpf(deep, deep * (1.0 - EASE_UP), smoothstep(0.0, 1.0, (v - down) / (1.0 - down)))
		at = deep * (1.0 - EASE_UP)
		from += PRESS[i].x
	return 1.0


## 순수: 친 뒤 t초의 몸 (-1 = 꽉 눌림, 1 = 다 늘어남): 0.08초에 튀어 오르고 두 번 출렁이다 0.
static func spring(t: float) -> float:
	if t < 0.08:
		return lerpf(-1.0, 1.0, sin(clampf(t / 0.08, 0.0, 1.0) * PI * 0.5))
	var u := t - 0.08
	return exp(-4.2 * u) * cos(u * TAU / 0.3) * (1.0 - smoothstep(0.5, LIFE - 0.08, u))


## 순수: 친 뒤 t초에 앞으로 나간 몫 0~1.
static func bump(t: float) -> float:
	return sin(clampf(t / 0.09, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.12, 0.5, t))


## 몸 그림: [눌림 배율, 그림 옮김] — BossMotion.pose와 같은 자리에 들어간다.
static func body(e: Enemy) -> Array:
	var at := float(e.get_meta(BODY))
	var a := e.attack
	if at < 0.0:
		var s := squeeze(a.windup_ratio(), a.windup_left() / maxf(1.0 - a.windup_ratio(), 0.01)) if a and a.state == EnemyAttack.State.WINDUP else 0.0
		return [shape(-s), Vector2.ZERO]
	var t := maxf(EnemyAttack.now_sec() - at, 0.0)
	return [shape(spring(t)), (a.aim_dir if a else Vector2.DOWN) * BUMP * bump(t)]


static func shape(v: float) -> Vector2:
	return Vector2(1.0 - WIDE.x * v, 1.0 + TALL.x * v) if v < 0.0 else Vector2(1.0 - WIDE.y * v, 1.0 + TALL.y * v)
