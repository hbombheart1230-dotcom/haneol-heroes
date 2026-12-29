class_name BossFlingView
extends Node2D
## 오이당 배 튕기기 그림 (BossFling, 27·29): 예고 동안 온몸이 위에서 꾹꾹 세 번 눌리고 (갈수록 깊고 짧게) 그만큼 배가 불룩해진다. 끝 press_hold초는 그대로 멈춘다 — 그 멈춤이 신호.
## 치기 THRUST초 앞에 몸을 날려, 맞는 바로 그 틀에 배가 영웅에게 닿아 있다 (타격 멈춤도 그 자세로 멈춘다). 그 뒤 두 번 출렁이며 돌아온다. 닿은 곳(배와 영웅 사이)에서 김이 퍼지고, 날아가는 몸 뒤에 바람 줄이 남는다.
## 눌릴 때마다 발밑 이끼 먼지. 고리도 발밑 흰 줄기도 없다 (29: 가시로 읽혔다). 먼지는 셰이더 하나, 김·바람 줄은 있는 그림 (그리기 둘).

const THRUST := 0.07  ## 들이받기에 걸리는 초 (예고의 맨 끝)
const BURST_FROM := 0.22  ## 맞는 틀에 이미 퍼져 있는 몫 (37: 0이면 첫 틀의 획이 영웅 몸에 다 가린다)
const BURST := 0.3  ## 바깥으로 터지는 획이 사는 초
const GUT := 42.0  ## 배 가운데에서 살가죽까지 (px)
const BODY := &"boss_fling_body"  # 우두머리 meta: 친 때 (-1 = 눌리는 중)
const DUST := preload("res://shaders/press_dust.gdshader")

var boss: WeakRef
var look: BossDebuffData
var _serial := 0
var _hit := -1.0
var _t := 0.0
var _aim := Vector2.DOWN
var _hero: WeakRef
var _legs: LassoLegs
var _wind := FlingWind.new()
var _strand := RopeStrand.new()
var _steam: Node2D
var _met := Vector2.ZERO  # 배와 영웅이 닿은 곳
var _lunge := Vector2.ZERO  # 배가 영웅에게 닿으려면 몸이 옮겨 갈 만큼
var _dust: Node2D
var _total := 1.2
var _warned := false
var _pressed := 0  # 지금까지 눌린 수
var _puffed := -9.0  # 마지막 먼지가 난 때


static func make(e: Enemy) -> BossFlingView:
	var host := e.get_parent()
	var b := e.attack.data.debuff
	if host == null or b.palette == null:
		return null
	var v := BossFlingView.new()
	v.boss = weakref(e)
	v.look = b
	v._serial = e.attack.windup_serial
	v.z_index = 6
	v._legs = LassoLegs.new(e)
	v._dust = _quad(v, b.palette.material(DUST), 440.0)
	v._total = e.attack.windup_left()
	host.add_child(v)
	v.global_position = e.global_position
	v._dust.visible = false
	v._dust.z_as_relative = false
	v._dust.z_index = 6  # 거인 발밑 그늘 위, 발 앞으로 (그늘 밑에 깔려 안 보였다)
	v._steam = Node2D.new()
	v._steam.material = RopeStrand.material()
	v._steam.draw.connect(v._draw_steam)
	v.add_child(v._steam)
	e.set_meta(BODY, -1.0)
	EnemySprite.show_pose(e, &"idle", e.attack.windup_left() + 4.0)  # 마주 선 채 몸만 눌린다 (휘두르는 동작은 몸을 돌린다). 회복이 끝나면 스스로 거둔다
	return v


## 셰이더가 다 칠하는 바탕 네모 (모양을 그리는 것이 아니다): 자리(px)를 UV로 넘기려고 한 번만 그린다.
static func _quad(v: Node2D, m: ShaderMaterial, h: float) -> Node2D:
	var n := Node2D.new()
	n.material = m
	n.draw.connect(func() -> void:
		var q := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
		n.draw_polygon(q, PackedColorArray([Color.WHITE]), q, InkNoise.texture()))
	v.add_child(n)
	return n


## 튕겼다: 배가 영웅에게 닿을 만큼 들이받는다 (그림만).
func strike(p: Player, way: Vector2, _px: float) -> void:
	_burst()
	_hero = weakref(p)
	_aim = way
	_met = _legs.waist(p) - way * 18.0
	queue_redraw()  # 맞는 틀부터 (다음 틀을 기다리면 멈칫하는 동안 비어 있다, 37)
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
	var over := a == null or e.health.is_dead() or (_hit < 0.0 and _t > 0.05 and not (mine and a.state == EnemyAttack.State.WINDUP)) \
		or (since > look.spring_time and (not mine or a.state != EnemyAttack.State.RECOVER or since > 3.0))
	if over:
		if _warned and _hit < 0.0 and e:  # 예고가 끊겼다: 오지 않을 공격의 글을 걷는다
			BigBeatCueView.fold(e, look.word, 0.15)
		queue_free()
		return
	global_position = e.global_position
	if not mine or e.is_stunned() or BossBreak.broken(e):  # 다른 수·비틀거림이 이어짐: 자세는 놓아 주고 출렁임만 마저
		_let_go(e)
	elif since <= look.spring_time:
		var rig := EnemySprite3D.rig_of(e)
		if rig:
			rig.play_body("idle", false, 0.0, 0.0)  # 숨 쉬는 동작이 몸을 돌리지 않게
			rig.set_belly(belly(a.windup_ratio(), _total, a.windup_left(), since, look))
	if _hit < 0.0:
		_lunge = _toward(e, a)
		if not _warned and a.windup_left() <= look.word_lead:
			_warned = true
			BossDebuff.warn(e, look, a.windup_left() + 0.3)
		var n := presses(a.windup_ratio(), _total, look)
		if n > _pressed:
			_pressed = n
			_puff(look.press[n - 1].y)
			if Feedback.instance:
				Feedback.instance.play(&"thud", 0.0, 1.15 - 0.15 * n)
				Feedback.instance.add_trauma(0.07 * n)
	else:
		var p := _hero.get_ref() as Player if _hero else null
		if p and p.hinder and p.hinder.active():
			_wind.follow(_legs.waist(p))
		else:
			_wind.fade(delta)
		queue_redraw()
		_steam.queue_redraw()
	_dust.visible = _t - _puffed < look.dust_time
	(_dust.material as ShaderMaterial).set_shader_parameter("t", _t - _puffed)


## 배 가운데가 영웅 허리에 닿는 만큼 (판정 안에 있을 때). 밖이면 겨눈 쪽으로 조금만.
func _toward(e: Enemy, a: EnemyAttack) -> Vector2:
	var p := MetaRef.valid(e.target) as Player
	if p == null or not a.contains(p.global_position):
		return a.aim_dir * look.bump_px
	var gut := e.global_position + Vector2(0, -absf(e.data.sprite_offset.y) * EnemySprite.look(e) * look.belly_high)
	var to := _legs.waist(p) - gut
	return (to - to.normalized() * GUT).limit_length(look.bump_max)


func _draw() -> void:
	_wind.draw(self, Color(look.palette.hot, 0.85), global_position)
	_draw_burst()


## 배가 밀어낸 힘 (33: 처음 보는 눈이 "끌려가 붙었다"로 거꾸로 읽었다): 배 모양으로 부푼 붓 초승달 둘이 영웅 쪽으로 밀려 나가고, 그 사이로 바깥 획.
## 부채로 고르게 편 굵은 획 일곱은 풀잎으로 읽혔다.
func _draw_burst() -> void:
	var u := lerpf(BURST_FROM, 1.0, (_t - _hit) / BURST) if _hit >= 0.0 and _hero and look.burst_strokes > 0 else 1.0
	if u >= 1.0:
		return
	var from := _met - global_position
	var ang := _aim.angle()
	for i in look.burst_strokes:
		var s := (i / maxf(look.burst_strokes - 1.0, 1.0)) * 2.0 - 1.0
		var long := 120.0 * (1.0 + 0.35 * sin(i * 2.9)) * lerpf(0.5, 1.0, ease(u, 0.3))
		var out := Vector2.from_angle(ang + s * 0.5)
		InkPaint.stamp(self, InkPaint.STROKE, from + out * (lerpf(30.0, 130.0, ease(u, 0.4)) + long * 0.5), out.angle(), Vector2(long, 20.0 * (1.0 - 0.6 * u)), Color(look.palette.core, 0.85 * (1.0 - u * u)))
	for wave in 2:  # 뒤엣것이 작고 늦다
		var k := clampf(u * 1.25 - 0.25 * wave, 0.0, 1.0)
		var size := lerpf(150.0, 290.0, ease(k, 0.35)) * (1.0 - 0.3 * wave)
		var at := from + _aim * lerpf(6.0, 96.0, ease(k, 0.35)) * (1.0 - 0.45 * wave)
		var a := 1.0 - k * k
		InkPaint.stamp(self, InkPaint.CRESCENT, at - _aim * 7.0, ang, Vector2(size * 0.62, size * 1.06), Color(look.palette.deep, 0.9 * a))
		InkPaint.stamp(self, InkPaint.CRESCENT, at, ang, Vector2(size * 0.55, size), Color(look.palette.core if wave == 0 else look.palette.hot, a))


## 닿은 곳의 김: 날아가는 쪽에 가로로 눌려 퍼졌다 옅어진다.
func _draw_steam() -> void:
	var k := (_t - _hit) / look.steam_time if _hit >= 0.0 and _hero else 1.0
	if k >= 1.0:
		return
	var side := _aim.orthogonal()
	var out := ease(k, 0.3)
	_strand.clear()
	for i in 9:
		var u := (i - 4) / 4.0
		var at := _met - global_position + side * u * lerpf(24.0, 104.0, out) - _aim * absf(u) * 34.0 * out + Vector2(0, 7.0 * sin(i * 2.3))
		var col := look.palette.hot if i % 2 == 0 else look.palette.core
		_strand.puff(at, lerpf(84.0, 128.0, out) * (1.0 - 0.35 * absf(u)), Color(col, 0.9 * (1.0 - k * k)))
	_strand.flush(_steam)


func _let_go(e: Enemy) -> void:
	var rig := EnemySprite3D.rig_of(e)
	if rig:
		rig.set_belly(0.0)
	var p: Array = e.get_meta(&"pose", [])
	if p.size() > 0 and p[0] == "idle":
		e.remove_meta(&"pose")


func _exit_tree() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e and (MetaRef.live(e, BossDebuff.VIEW) == self or MetaRef.live(e, BossDebuff.VIEW) == null):  # 새 예고가 이미 제 그림을 걸었으면 그대로
		e.remove_meta(BODY)
		if e.health.is_dead() and e.sprite and _hit >= 0.0:  # 쓰러지면 그림 자리를 더는 안 고치니 들이받은 만큼 되돌린다
			e.sprite.position -= _lunge * back(_t - _hit, look.recoil)
		_let_go(e)


## 순수: 예고 진행 k(0~1)에서 멈춤 앞까지의 몫 (total = 예고 초).
static func _before_hold(k: float, total: float, d: BossDebuffData) -> float:
	return clampf(k / maxf(1.0 - d.press_hold / maxf(total, d.press_hold * 2.0), 0.01), 0.0, 1.0)


## 순수: 지금까지 바닥까지 눌린 수 (0~3).
static func presses(k: float, total: float, d: BossDebuffData) -> int:
	var u := _before_hold(k, total, d)
	var from := 0.0
	var n := 0
	for i in d.press.size():
		if u >= from + d.press[i].x * (0.5 if i < d.press.size() - 1 else 0.85):
			n += 1
		from += d.press[i].x
	return n


## 순수: 눌린 정도 0~1. 누름마다 빠르게 내려갔다 조금 되오르고, 마지막은 내려간 채 멈춘다. 끊기는 데가 없다.
static func squeeze(k: float, total: float, d: BossDebuffData) -> float:
	var u := _before_hold(k, total, d)
	var at := 0.0
	var from := 0.0
	for i in d.press.size():
		var deep := d.press[i].y
		var last := i == d.press.size() - 1
		var v := (u - from) / d.press[i].x
		if v < 1.0 or last:
			var down := 0.9 if last else 0.5
			if v <= down:
				return lerpf(at, deep, smoothstep(0.0, 1.0, v / down))
			return deep if last else lerpf(deep, deep * (1.0 - d.press_up), smoothstep(0.0, 1.0, (v - down) / (1.0 - down)))
		at = deep * (1.0 - d.press_up)
		from += d.press[i].x
	return 1.0


## 순수: 친 뒤 t초의 몸 (-1 = 꽉 눌림, 1 = 다 늘어남): 0.08초에 튀어 오르고 두 번 출렁이다 0.
static func spring(t: float, d: BossDebuffData) -> float:
	if t < 0.08:
		return lerpf(-1.0, 1.0, sin(clampf(t / 0.08, 0.0, 1.0) * PI * 0.5))
	var u := t - 0.08
	return exp(-4.2 * u) * cos(u * TAU / 0.3) * (1.0 - smoothstep(0.5, d.spring_time - 0.08, u))


## 순수: 배가 부푼 정도 — 눌린 만큼 불룩, 들이받을 때 가장 크게 튀어나왔다가 출렁이며 돌아온다. left = 칠 때까지 초, since = 친 뒤 초 (-1 = 예고).
static func belly(k: float, total: float, left_s: float, since: float, d: BossDebuffData) -> float:
	if since < 0.0:
		return lerpf(squeeze(k, total, d) * d.belly.x, d.belly.y, thrust(left_s))
	return maxf(d.belly.y * (1.0 - smoothstep(0.1, d.spring_time, since)) * (0.85 + 0.15 * cos(since * TAU / 0.3)), 0.0)


## 순수: 들이받는 진행 0~1 (칠 때까지 left_s초).
static func thrust(left_s: float) -> float:
	return sin(clampf(1.0 - left_s / THRUST, 0.0, 1.0) * PI * 0.5)


## 순수: 친 뒤 t초에 아직 앞으로 나가 있는 몫 1~0.
static func back(t: float, span: Vector2 = Vector2(0.05, 0.5)) -> float:
	return 1.0 - smoothstep(span.x, span.y, t)


## 몸 그림: [눌림 배율, 그림 옮김] — BossMotion.pose와 같은 자리에 들어간다.
static func body(e: Enemy) -> Array:
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossFlingView
	if v == null or v.look == null:
		return [Vector2.ONE, Vector2.ZERO]
	var at := float(e.get_meta(BODY))
	var a := e.attack
	if at < 0.0:
		var s := squeeze(a.windup_ratio(), a.windup_left() / maxf(1.0 - a.windup_ratio(), 0.01), v.look) if a and a.state == EnemyAttack.State.WINDUP else 0.0
		var f := thrust(a.windup_left()) if a and a.state == EnemyAttack.State.WINDUP else 0.0
		return [shape(-s if f <= 0.0 else spring(f * 0.08, v.look), v.look), v._lunge * f]
	var t := maxf(EnemyAttack.now_sec() - at, 0.0)
	return [shape(spring(t + 0.08, v.look), v.look), v._lunge * back(t, v.look.recoil)]


## 순수: v -1(다 눌림) ~ 1(다 늘어남)의 가로·세로 배율.
static func shape(v: float, d: BossDebuffData) -> Vector2:
	var k := d.press_shape if v < 0.0 else d.spring_shape
	return Vector2(1.0 - k.x * v, 1.0 + k.y * v)
