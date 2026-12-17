class_name GuardIcon
extends Sprite2D
## 머리 위 막힘 방패 (GuardIconData, 12-17): 막는 동안 보이고 막힌 타에 뛴다. 판정은 건드리지 않는다 (그림만).
## 막는 동안 = 우두머리: 세운 것(군기)이 살아 막는 상태(BossFrame.guard) 또는 단계 무적(phase_invuln),
##             정예 이상: 정면 막기 행동(front_guard·세운 방패)이 지금 영웅 쪽을 막음 (받는 배율과 같은 판정).
## 시뮬(GameTime.clock)엔 붙이지 않는다.

const NAME := &"GuardIcon"

var _e: Enemy
var _a := 0.0
var _pulse := 0.0
var _ms := -1


## 적이 생길 때 (EnemySprite.setup): 받을 수 있는 적에게만 하나 붙인다.
static func attach(e: Enemy) -> void:
	if not GuardIconData.enabled() or GameTime.clock.is_valid() or not eligible(e):
		return
	var g := GuardIcon.new()
	g.name = NAME
	g._e = e
	g.texture = GuardIconData.get_default().texture
	g.z_index = 6
	g.visible = false
	e.add_child(g)


static func eligible(e: Enemy) -> bool:
	if e == null or e.data == null:
		return false
	if e.data.is_boss:
		return true
	var d := GuardIconData.get_default()
	var rank := TierLookData.tier(e.data) >= d.min_tier or (d.heavies and e.data.super_armor)  # 정예 이상 · 중장(슈퍼아머)
	return rank and _front_guard(e)


static func _front_guard(e: Enemy) -> bool:
	var b := e.data.behaviour
	return b != null and (b.front_guard_deg > 0.0 or b.hold_facing)


## 지금 막는 중인가 (그림 판단만).
static func guarding(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
		return false
	if e.data.is_boss:
		var f := BossFrame.of(e)
		if e.phase_invuln > 0.0 or (f and not BossBreak.broken(e) and BossFrame.guard(e, f) < 1.0):
			return true
	if not _front_guard(e) or e.brain == null:
		return false
	var to := EnemySteer.dir_to_target(e)  # 받는 배율(EnemyDamage.update_mult)과 같은 앞쪽
	return e.brain.guarded(e.attack, ShieldBlock.facing(e, e.attack.aim_dir if e.attack and e.attack.is_busy() else to), to)


static func of(e: Enemy) -> GuardIcon:
	return e.get_node_or_null(NodePath(NAME)) as GuardIcon if e and is_instance_valid(e) else null


## 이 적은 머리 위 방패로 막힘을 보이나 (몸 위 표시를 끌지).
static func shows(e: Enemy) -> bool:
	return of(e) != null


## 피해 글자에 띄울 깃발: 방패가 있는 적은 '막힘' 글자를 빼고 방패가 뛴다.
static func label_bonus(e: Enemy, bonus: int) -> int:
	return bonus & ~HitBonus.GUARD if shows(e) else bonus


## 막힌 타 한 번 (BossFrame.on_hit, EnemyDamage GUARD).
static func pulse(e: Enemy) -> void:
	var g := of(e)
	if g == null:
		return
	g._pulse = GuardIconData.get_default().pulse_time
	g._a = maxf(g._a, 0.6)  # 막 막기 시작한 타도 바로 보이게


## 방패 자리 (적 기준): 그림 머리 위. 그림 칸 위 끝(텍스처 높이 × 배율, 빈 둘레 몫 head_trim만큼 깎음) — 3D 대장 그림처럼
## 몸 반지름보다 훨씬 큰 그림도 머리 위로 (몸 반지름만 쓰면 큰 대장 어깨에 걸렸다, 12-17 낱장). 그림이 없으면 반지름으로.
static func head_y(e: Enemy, d: GuardIconData) -> float:
	var top := -e.body_radius * EnemySprite.look(e) * 3.0
	var s := e.sprite
	if s and s.sprite_frames and s.sprite_frames.has_animation(s.animation):
		var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame)
		if tex:
			top = s.position.y - tex.get_height() * 0.5 * absf(s.scale.y) * d.head_trim
	return top - d.gap_px - d.size_px * 0.5


## 방패 자리 (화면 좌표) — 군기 줄 끝.
static func global_at(e: Enemy) -> Vector2:
	return e.global_position + Vector2(0, head_y(e, GuardIconData.get_default()))


func _process(_delta: float) -> void:
	if _e == null or not is_instance_valid(_e):
		return
	var d := GuardIconData.get_default()
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _ms) / 1000.0, 0.0, 0.1) if _ms >= 0 else 0.0  # 실제 시간 (멈춤·느려짐에 안 늘어남)
	_ms = now
	var want := 1.0 if guarding(_e) and not _e.has_meta(EnemyDeathPose.META) and not EnemyLeap.is_hidden(_e) else 0.0
	if want == 0.0 and _pulse > 0.0:
		want = 1.0  # 뛰는 동안은 남김 (막힌 그 타가 마지막이어도 보이게)
	_a = move_toward(_a, want, dt / maxf(d.fade_time, 0.01))
	_pulse = maxf(_pulse - dt, 0.0)
	visible = _a > 0.01
	if not visible:
		return
	var k := sin(PI * (1.0 - _pulse / maxf(d.pulse_time, 0.01))) if _pulse > 0.0 else 0.0
	var s := d.size_px / maxf(float(texture.get_width()), 1.0) * (1.0 + (d.pulse_scale - 1.0) * k)
	scale = Vector2(s, s) / _e.global_scale.abs().max(Vector2(0.01, 0.01))
	position = Vector2(0, head_y(_e, d)) / _e.global_scale.abs().max(Vector2(0.01, 0.01))
	var b := 1.0 + (d.pulse_bright - 1.0) * k
	modulate = Color(b, b, b, d.alpha * _a)
