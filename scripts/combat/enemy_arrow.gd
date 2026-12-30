class_name EnemyArrow
extends Node2D
## 궁수 화살. 플레이어 피격 판정(Player.apply_hit)을 거치므로 대시·회피 무적이 적용된다.
## 대시로 화살을 뚫고 지나가면 회피 성공: 탄이 쏜 적에게 되날아간다 (ArrowDeflect, 반격 시간은 근접 회피에만). 체력 애드온의 HitBox는 무적을 거치지 않아 쓰지 않는다.

var target: Player
var direction: Vector2 = Vector2.RIGHT
var speed: float = 520.0
var max_range: float = 650.0
## 참이면 max_range 뒤에도 화면 안이면 화면 끝까지 난다 (EnemyAttackData.projectile_to_edge, ScreenCull).
var to_edge: bool = true
var damage: int = 12
var radius: float = 14.0
## 플레이어 몸 반지름 (판정에 더함).
var player_radius: float = 22.0

var traveled: float = 0.0
var evaded: bool = false
## 일제 사격 열쇠 (VolleyBeat.key_for, "" = 아님): 같은 열쇠 탄이 상한만큼 맞혔으면 이 탄은 지나간다.
var volley_key: String = ""
## 겉모습 (null = 화살, 조총은 납탄 + 불빛 꼬리).
var look: ShotLookData
## 그림 배율 (쏜 적 EnemyData.shot_scale, 판정은 그대로).
var visual_scale: float = 1.0
## 뒤로 끌리는 전장 원소 붓털의 색 (ShotTrailData.streak_of, 알파 0 = 없음). 그림만.
var streak := Color(0, 0, 0, 0)
## 맞으면 느리게 (발 묶는 화살): 배율·시간, 쏜 적 (버팀 CcGuard 출처).
var slow: float = 1.0
var slow_time: float = 0.0
var shooter: Object
## 0보다 크면 이만큼 날아가 빗나간 채면 그 자리에 꽂힌다 (EnemyAttackData.stick_on_miss, StuckBlade).
var stick_at: float = -1.0
## 필살 답 탄 (PilsalReflectAnswer): 영웅이 쏜 대장에게서 이만큼 물러나 있거나 거기서 내닫기 시작했을 때만 낮게 날아 닿는다 (맞고, 되받는다).
## 아니면 높이 떠서 영웅 위로 지나간다. 0 = 늘 낮음.
var low_from: float = 0.0
const HIGH_PX := 120.0
const SINK_SEC := 0.12
var _up := 0.0  # 뜬 몫 0~1 (답 탄)
## 그림만 줄에서 벗어난 만큼 (무기 끝 − 태어난 자리)과 줄에 합류하는 거리 (ShotLine). 판정은 늘 global_position.
var _aside := Vector2.ZERO
var _join := 0.0


func setup(p_target: Player, origin: Vector2, data: EnemyAttackData) -> void:
	target = p_target
	global_position = origin
	speed = data.projectile_speed
	max_range = data.projectile_range
	to_edge = data.projectile_to_edge
	damage = data.damage
	radius = data.projectile_radius
	look = data.shot_look
	slow = data.hit_slow
	slow_time = data.hit_slow_time


## 예고 줄 위에서 나게 (ShotLine): setup이 적의 자리에 둔 탄을 무기 끝 tip이 줄에 내린 자리로 옮기고, 그림은 tip에서 합류한다.
## 끝까지 거리는 예고 줄 끝 그대로 (줄도 적의 자리부터 잰다).
func start_on_line(tip: Vector2) -> void:
	var from := global_position
	var t := ShotTrailData.default()
	var reach := radius + player_radius
	var gap := ShotLine.gap(from, direction, target, reach)
	var ahead := ShotLine.ahead(from, direction, tip, gap, reach, t.start_margin)
	global_position = from + direction * ahead
	max_range = maxf(max_range - ahead, 1.0)
	_aside = tip - global_position
	_join = ShotLine.join(gap - ahead, reach, t.join_px)


## 지금 그림이 판정 자리에서 벗어난 만큼 (전장 좌표).
func aside() -> Vector2:
	return _aside * ShotLine.off(traveled, _join)


## 합류하는 동안 그림의 기울기: 옆으로 미끄러지지 않고 가는 쪽을 본다.
func tilt() -> float:
	return ShotLine.tilt(_aside.rotated(-direction.angle()).y, traveled, _join, deg_to_rad(ShotTrailData.default().join_tilt_deg))


func _ready() -> void:
	rotation = direction.angle()
	if ShotTrailData.default().enabled:  # 기술 효과에 묻히지 않게, 자취·그림자는 전장 층 (ShotTrailData)
		z_as_relative = false
		z_index = ShotTrailLayer.shot_z()
		ShotTrailLayer.ensure(self)


## 반환: 화살이 사라져야 하면 true.
func step(delta: float) -> bool:
	var move := direction * speed * delta
	global_position += move
	if traveled < _join:
		queue_redraw()  # 그림이 줄로 합류하는 동안만
	traveled += move.length()
	var answer := has_meta(BossPilsalAnswer.SHOT)  # 답 탄은 제 방패·졸병에 막히지 않는다 (12-23: 되받을 것이 안 와서 아는 손도 39%)
	var low := true
	if low_from > 0.0 and is_instance_valid(target):
		low = PilsalReflectAnswer.in_place(shooter, target, low_from)
		_up = move_toward(_up, 0.0 if low else 1.0, delta / SINK_SEC)
		queue_redraw()
		PilsalReflectAnswer.watch(self, low)
	if has_meta(PilsalReflectAnswer.DUD):  # 불 꺼진 답 화살 (지옥): 맞아도 안 다치고, 내달아 받으면 재만 남는다
		if low and is_instance_valid(target) and _dashing() and _gap() <= radius + player_radius + _catch():
			PilsalReflectAnswer.snuff(self)
			return true
		return ScreenCull.done(self, global_position, traveled, max_range, to_edge)
	if not answer and is_inside_tree() and ShotCover.blocks(get_tree(), global_position, radius):
		return true  # 방패 뒤로 숨음 (엄폐)
	if low and target and is_instance_valid(target) and not target.is_dead() \
			and _gap() <= radius + player_radius + _catch():
		if _dashing():
			if not evaded:
				evaded = true
				target.register_evade(false, true)  # 원거리 회피: 반격 시간·둘레 휘청 없음 (사용자 2026-12-05 '다')
				ArrowDeflect.spawn(self)  # 대신 그 탄이 붓 획으로 쏜 적에게 되날아간다
				return true
		elif VolleyBeat.can_hit(volley_key) and _hit(target):
			VolleyBeat.note_hit(volley_key)
			on_hit()
			if answer:
				PilsalReflectAnswer.stood(self)
			return true
	if not answer and FriendlyFire.check(self):  # 적끼리 맞기: 날아가다 다른 적 몸에 닿으면 (FriendlyFireData)
		return true
	if stick_at > 0.0 and traveled >= stick_at:
		StuckBlade.plant(MetaRef.valid(shooter) as Enemy, global_position, direction, get_parent())
		return true
	return ScreenCull.done(self, global_position, traveled, max_range, to_edge)


## 영웅 맞히기 (Player.apply_hit). 맞은 기록에 쏜 적을 남긴다 (동작 같음).
func _hit(t: Player) -> bool:
	HitLog.cur = shooter if is_instance_valid(shooter) else null
	var ok := t.apply_hit(damage, &"arrow")
	HitLog.cur = null
	return ok


## 맞은 뒤: 발 묶는 화살이면 느리게 (버팀 CcGuard 따름).
func on_hit() -> void:
	if slow < 1.0 and slow_time > 0.0 and target:
		target.apply_slow_control(shooter if is_instance_valid(shooter) else null, slow_time, slow)  # 쏜 적이 먼저 쓰러졌어도 화살은 날아간다


func _physics_process(delta: float) -> void:
	if step(delta):
		queue_free()


## 그림 한 장 (쇠 화살촉·나무 대·양쪽 깃털·먹 꼬리, InkPaint.ARROW). 촉 끝이 옛 그림 끝(+20)과 비슷하게 오고 몸통은 뒤로 길다. 판정(radius)과는 별개로 겉모습만.
func _draw() -> void:
	var up := Vector2.UP.rotated(-rotation) * lift() + aside().rotated(-rotation)
	var turn := tilt()
	if up != Vector2.ZERO:
		draw_set_transform(up, turn)
	if not is_equal_approx(visual_scale, 1.0):  # 탄 자리(그림 오른쪽 끝)를 기준으로 키운다
		var tip_x := look.texture_rect().end.x if look and not has_meta(PilsalReflectAnswer.DUD) else 24.0  # 촉 끝은 제자리, 몸통만 뒤로 늘어난다
		draw_set_transform(up + Vector2(tip_x * (1.0 - visual_scale), 0.0).rotated(turn), turn, Vector2.ONE * visual_scale)
	if look and not has_meta(PilsalReflectAnswer.DUD):  # 조총 탄: 불빛 꼬리 + 납탄 한 장 (ShotLookData.texture, 화살처럼 그림 한 장)
		draw_texture_rect(look.texture(), look.texture_rect(), false)
		return
	draw_texture_rect(InkPaint.ARROW, Rect2(-96.0, -15.0, 120.0, 30.0), false)


## 지금 뜬 높이 (px): 영웅이 물러난 자리에 있으면 낮게 (0 = 지금 되받을 수 있다).
func lift() -> float:
	return HIGH_PX * _up if low_from > 0.0 else 0.0


## 영웅과의 사이. 답 탄은 내닫는 중이면 내닫기 시작한 자리로도 잰다: 코앞에서 뒤로 내달으면 한 틱에 닿는 거리 밖으로 나가 버린다.
func _gap() -> float:
	var g := global_position.distance_to(target.global_position)
	return minf(g, global_position.distance_to(target.dash_start_position())) if low_from > 0.0 and _dashing() else g


## 내닫는 중인가 (답 탄은 막 끝난 내닫기도).
func _dashing() -> bool:
	return target.in_dash_link(PilsalReflectAnswer.AFTER_DASH) if low_from > 0.0 else target.is_dashing()


## 내닫는 영웅이면 닿는 거리 덤 (ArrowDeflectData.dash_catch_px, 12-09 A · 답 탄은 PilsalReflectAnswer.CATCH_PX).
func _catch() -> float:
	if target == null or not is_instance_valid(target) or not _dashing():
		return 0.0
	return PilsalReflectAnswer.CATCH_PX if low_from > 0.0 else ArrowDeflect.catch_px()
