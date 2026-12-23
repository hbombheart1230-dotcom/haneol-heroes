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
## 맞으면 느리게 (발 묶는 화살): 배율·시간, 쏜 적 (버팀 CcGuard 출처).
var slow: float = 1.0
var slow_time: float = 0.0
var shooter: Object
## 0보다 크면 이만큼 날아가 빗나간 채면 그 자리에 꽂힌다 (EnemyAttackData.stick_on_miss, StuckBlade).
var stick_at: float = -1.0
## 필살 답 탄 (PilsalReflectAnswer): 이만큼 날 때까지는 높이 떠서 영웅 위로 지나간다 (못 맞히고 못 되받음). 0 = 처음부터 낮음.
var low_from: float = 0.0
const HIGH_PX := 120.0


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
	traveled += move.length()
	var answer := has_meta(BossPilsalAnswer.SHOT)  # 답 탄은 제 방패·졸병에 막히지 않는다 (12-23: 되받을 것이 안 와서 아는 손도 39%)
	if low_from > 0.0:
		queue_redraw()
		if traveled < low_from and is_instance_valid(target):
			PilsalReflectAnswer.passes_over(self)
	if not answer and is_inside_tree() and ShotCover.blocks(get_tree(), global_position, radius):
		return true  # 방패 뒤로 숨음 (엄폐)
	if traveled >= low_from and target and is_instance_valid(target) and not target.is_dead() \
			and global_position.distance_to(target.global_position) <= radius + player_radius + _catch():
		if target.is_dashing():
			if not evaded:
				evaded = true
				target.register_evade(false, true)  # 원거리 회피: 반격 시간·둘레 휘청 없음 (사용자 2026-12-05 '다')
				ArrowDeflect.spawn(self)  # 대신 그 탄이 붓 획으로 쏜 적에게 되날아간다
				return true
		elif VolleyBeat.can_hit(volley_key) and _hit(target):
			VolleyBeat.note_hit(volley_key)
			on_hit()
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
	var up := Vector2.UP.rotated(-rotation) * lift()
	if up != Vector2.ZERO:
		draw_set_transform(up)
	if not is_equal_approx(visual_scale, 1.0):  # 탄 자리(그림 오른쪽 끝)를 기준으로 키운다
		var tip_x := look.texture_rect().end.x if look else 24.0  # 촉 끝은 제자리, 몸통만 뒤로 늘어난다
		draw_set_transform(up + Vector2(tip_x * (1.0 - visual_scale), 0.0), 0.0, Vector2.ONE * visual_scale)
	var now_ok := low_from > 0.0 and traveled >= low_from  # 필살 답 불화살: 내달아 받을 수 있는 높이 → 환하게 (메인 12-24)
	if now_ok:
		InkPaint.along(self, InkPaint.STROKE, Vector2(-104, 0), Vector2(14, 0), 40.0, Color(1.0, 0.86, 0.45, 0.75))
		InkPaint.along(self, InkPaint.STROKE, Vector2(-90, 0), Vector2(10, 0), 20.0, Color(1.0, 0.98, 0.88, 0.95))
	if look:  # 조총 탄: 불빛 꼬리 + 납탄 한 장 (ShotLookData.texture, 화살처럼 그림 한 장)
		draw_texture_rect(look.texture(), look.texture_rect(), false)
		return
	draw_texture_rect(InkPaint.ARROW, Rect2(-96.0, -15.0, 120.0, 30.0), false)


## 지금 뜬 높이 (px): low_from까지 서서히 내려온다.
func lift() -> float:
	return HIGH_PX * (1.0 - clampf(traveled / low_from, 0.0, 1.0)) if low_from > 0.0 else 0.0


## 내닫는 영웅이면 닿는 거리 덤 (ArrowDeflectData.dash_catch_px, 12-09 A).
func _catch() -> float:
	return ArrowDeflect.catch_px() if target and is_instance_valid(target) and target.is_dashing() else 0.0
