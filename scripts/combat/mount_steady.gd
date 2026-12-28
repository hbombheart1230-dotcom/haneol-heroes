class_name MountSteady
extends RefCounted
## 네 발 몸은 그림째 기울지 않는다 (35, 사용자 12-28 "중장급인데 무슨 종이말처럼 휘청거리든데"): 맞음·출발·멈춤·밀림의 기울기는 두 발 사람에게 맞춘 값이라
## 넓은 말 그림이 발 한 점을 축으로 기우뚱했다. 말은 버티고 기수의 윗몸과 말 목만 뼈로 움찔한다 (EnemyHitLean, BodyBend). 큰 타에는 발굽 밑 흙.
## 상한은 EnemyMotionData (mount_tilt_deg·mount_squash_min), 거는 데는 EnemySprite.pose 한 곳. 판정·멈춤·밀림 거리는 그대로.

## 버틴 발굽 밑의 흙 (*_PATH로 두면 말이 없는 판도 데운다 → FxWarmup이 말 탄 적이 나오는 판에서만).
const BRACE := "res://data/vfx/hit/mount_brace.tres"
const DUST_AT := &"mount_dust_at"
const DUST_GAP := 0.3  ## 큰 타가 이어져도 흙은 이만큼(초)마다 한 번


static func on(e: Enemy) -> bool:
	return EnemyMotionData.get_default().mount_tilt_deg >= 0.0 and MountStride.is_mount(e)


## 그림째 도는 각의 상한 (라디안, 순수).
static func turn(rad: float, d: EnemyMotionData) -> float:
	var top := deg_to_rad(d.mount_tilt_deg)
	return clampf(rad, -top, top)


## 눌림·늘어남의 상한 (순수).
static func squash(sq: Vector2, d: EnemyMotionData) -> Vector2:
	var low := Vector2.ONE * d.mount_squash_min
	return sq.clamp(low, Vector2.ONE * 2.0 - low)


## 큰 타를 받아 냄 (EnemyDamage): 버틴 네 발 밑에서 흙이 튄다.
static func on_hit(e: Enemy) -> void:
	if not on(e) or not (e.heavy_pending or e.hit_power == HitReaction.Power.BIG) or GameTime.clock.is_valid():
		return
	var now := EnemyAttack.now_sec()
	if now - float(e.get_meta(DUST_AT, -9.0)) < DUST_GAP:
		return
	e.set_meta(DUST_AT, now)
	BossHitFx.play(load(BRACE) as BossHitData, e.global_position + Vector2(0.0, e.body_radius * 0.4), e.body_radius * EnemySprite.look(e) * 1.5)
