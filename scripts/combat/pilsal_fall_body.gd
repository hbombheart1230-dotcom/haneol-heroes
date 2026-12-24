class_name PilsalFallBody
extends RefCounted
## 침을 삼킨 오이당의 3D 몸 (27): 꿀꺽 → 배탈로 두 걸음 뒷걸음 → 버팀 → 뒤로 넘어가 쿵 → 튕김·출렁 → 버둥 → 굴러 일어남. 그림만 — 자리·판정은 그대로다.
## EnemySprite3D.sync가 drive를, EnemySprite.pose가 PilsalLobAnswer.body → squash를 부른다. 시각은 모두 EnemyAttack.now_sec. 수치는 PilsalFallData.

const BODY := &"pilsal_lob_body"  # 삼킨 때
const FLIP := &"pilsal_lob_flip"  # 넘어가기 시작한 때 (무력화가 열린 때)
const UP := &"pilsal_lob_up"  # 일어나기 시작한 때
const DONE := &"pilsal_lob_beats"  # 지금까지 울린 소리·먼지 수
const WIDE := &"pilsal_lob_wide"


## 몸 자세 하나.
class Pose:
	var angle := 0.0  # 뒤로 누운 각
	var slide := 0.0  # 뒤로 물러난 거리(m)
	var lift := 0.0  # 튕김 높이(m)
	var roll := 0.0
	var twist := 0.0
	var bend := 0.0
	var knee := 0.0
	var spread := 0.0
	var walk := -1.0  # 0 이상 = 걷기 동작의 그 시각


## 순수: 넘어지기 전 t초 (꿀꺽 · 뒷걸음 · 버팀).
static func before(t: float, d: PilsalFallData) -> Pose:
	var p := Pose.new()
	var s := clampf((t - d.gulp) / d.steps, 0.0, 1.0)
	var u := s * 2.0
	var step := (floorf(u) + smoothstep(0.0, 0.75, u - floorf(u))) * 0.5 if s < 1.0 else 1.0  # 걸음마다 디디고 멈칫
	p.slide = -d.back_step * step
	p.bend = d.fold * smoothstep(d.gulp * 0.5, d.gulp, t)
	p.knee = p.bend * 0.8
	if t < d.gulp:
		p.angle = 0.1 * sin(PI * t / d.gulp)  # 고개를 젖혀 삼킴
	elif s < 1.0:
		p.roll = d.sway * sin(TAU * s)
		p.walk = d.walk_secs * (1.0 - step)
	else:
		var k := clampf((t - d.gulp - d.steps) / d.teeter, 0.0, 1.0)
		p.angle = d.lean * sin(PI * 0.5 * k)
		p.bend *= 1.0 - k
		p.spread = d.spread * k
		p.knee *= 1.0 - k
	return p


## 순수: 넘어가기 시작한 뒤 f초. from = 그때의 자세.
static func down(f: float, from: Pose, d: PilsalFallData) -> Pose:
	var p := Pose.new()
	var k := clampf(f / d.fall, 0.0, 1.0)
	p.angle = lerpf(from.angle, PI * 0.5, pow(k, 2.2))  # 갈수록 빨라져 부딪힌다
	p.slide = lerpf(from.slide, 0.0, smoothstep(0.0, 1.0, k))  # 발이 앞으로 미끄러진다
	p.spread = lerpf(from.spread, d.spread, k)
	p.bend = lerpf(from.bend, 0.0, k)
	p.knee = lerpf(from.knee, 0.0, k)
	var a := f - d.fall
	if a <= 0.0:
		return p
	var second := d.bounce_time * 0.65
	if a < d.bounce_time:
		p.lift = d.bounce * 4.0 * (a / d.bounce_time) * (1.0 - a / d.bounce_time)
	elif a < d.bounce_time + second:
		var b := (a - d.bounce_time) / second
		p.lift = d.bounce * d.bounce_again * 4.0 * b * (1.0 - b)
	p.angle += p.lift * 0.45  # 튕길 때 머리가 먼저 처진다
	var w := maxf(a - d.bounce_time, 0.0)
	var kick := smoothstep(0.0, 0.3, w)
	w *= TAU * d.kick_hz
	p.twist = d.kick_twist * sin(w) * kick
	p.knee = d.kick_knee * sin(w) * kick
	p.roll = d.kick_roll * sin(w) * kick
	p.spread = d.spread - 0.2 * kick * (0.5 - 0.5 * cos(w))
	return p


## 순수: 굴러 일어나는 u (0~1).
static func rising(u: float, d: PilsalFallData) -> Pose:
	var p := Pose.new()
	var hump := sin(PI * u)
	p.angle = PI * 0.5 * (1.0 - smoothstep(0.45, 1.0, u))
	p.roll = d.roll * sin(PI * clampf(u * 1.1, 0.0, 1.0))
	p.bend = 0.5 * hump
	p.knee = 0.5 * hump
	p.spread = d.spread * (1.0 - u)
	return p


## 순수: 등이 닿은 뒤 a초의 출렁임 (가로·세로 배율). 닿기 전이면 1.
static func squash(a: float, d: PilsalFallData) -> Vector2:
	if a < 0.0:
		return Vector2.ONE
	var j := d.jiggle * exp(-d.settle * a) * cos(a * 24.0)
	return Vector2(1.0 + j, 1.0 - j)


static func lying(e: Enemy) -> bool:
	return e != null and e.has_meta(FLIP)


## 지금 때 매기기: 무력화가 열리면 넘어가고, 끝날 무렵 일어난다. 다 일어났으면 거두고 false. 그림이 구운 것이어도 같다.
static func step(e: Enemy, d: PilsalFallData) -> bool:
	var now := EnemyAttack.now_sec()
	if not e.has_meta(FLIP):
		if BossBreak.broken(e):
			e.set_meta(FLIP, now)
			_look_up(float(e.get_meta(BossBreak.UNTIL, now)) - now, d)
		elif now - float(e.get_meta(BODY)) > 3.0:  # 무력화가 안 열렸다 (죽음 등)
			finish(e)
			return false
		return true
	if not e.has_meta(UP):
		if now >= float(e.get_meta(BossBreak.UNTIL, -INF)) - d.rise_before and now - float(e.get_meta(FLIP)) > d.fall:
			e.set_meta(UP, now)
		return true
	if now - float(e.get_meta(UP)) >= d.rise:
		finish(e)
		return false
	return true


static func finish(e: Enemy) -> void:
	for m: StringName in [BODY, FLIP, UP, DONE]:
		if e.has_meta(m):
			e.remove_meta(m)
	var rig := EnemySprite3D.rig_of(e)
	if rig:
		rig.set_fall(0.0, 0.0)
		rig.set_body(Vector2.ZERO, 0.0, 0.0, 0.0)
		_widen(e, rig, 1.0)


## EnemySprite3D.sync: 이 몸이면 자세를 놓고 true (다른 동작은 안 튼다).
static func drive(e: Enemy, rig: Node, d: PilsalFallData = null) -> bool:
	if not e.has_meta(BODY):
		return false
	d = d if d else PilsalFallData.get_default()
	if not step(e, d):
		return false
	_widen(e, rig, d.wide)
	var now := EnemyAttack.now_sec()
	var p := before(float(e.get_meta(FLIP, now)) - float(e.get_meta(BODY)), d)
	if e.has_meta(UP):
		p = rising((now - float(e.get_meta(UP))) / d.rise, d)
	elif e.has_meta(FLIP):
		p = down(now - float(e.get_meta(FLIP)), p, d)
	if not e.has_meta(UP):  # 앞을 보고 똑바로 뒤로: 비스듬하면 거인의 머리가 화면 옆으로 나간다. 넘어가는 동안에도 마저 돈다
		rig.set_facing(d.face, e.get_physics_process_delta_time() * d.turn)
	rig.play_body("run" if p.walk >= 0.0 else "idle", false, maxf(p.walk, 0.0), 0.0)
	rig.set_fall(p.angle, d.back, p.lift, p.roll, p.slide)
	rig.set_body(Vector2.ZERO, p.twist, p.bend, p.knee, p.spread)
	PilsalFallThud.beats(e, now, d)
	return true


## 누운 머리가 화면 위 막대에 가리지 않게 카메라가 조금 위를 본다 (그림만: 판정 화면은 offset을 빼고 본다). 정해진 시간 뒤 스스로 돌아와,
## 누운 채 쓰러져도 화면이 올라간 채 남지 않는다.
static func _look_up(hold: float, d: PilsalFallData) -> void:
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or d.look_up <= 0.0:
		return
	var tw := fb.create_tween()
	tw.tween_property(fb, "look", Vector2(0.0, -d.look_up), d.fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(hold - d.fall - d.rise_before, 0.0))
	tw.tween_property(fb, "look", Vector2.ZERO, d.rise).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## 넘어진 몸이 3D 칸 밖으로 잘리지 않게. 스프라이트는 화면 크기가 바뀐 것을 모른다 → 칸을 다시 단다 (EnemyDeathPose와 같음).
static func _widen(e: Enemy, rig: Node, k: float) -> void:
	if is_equal_approx(float(e.get_meta(WIDE, 1.0)), k):
		return
	e.set_meta(WIDE, k)
	rig.widen(k)
	if e.sprite:
		var an := e.sprite.animation
		e.sprite.sprite_frames = EnemySprite3D.PV3D.single_frames(e.data.sprite_sheet, rig.texture())
		e.sprite.play(an)
