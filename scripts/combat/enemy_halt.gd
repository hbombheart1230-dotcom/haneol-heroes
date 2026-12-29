class_name EnemyHalt
extends RefCounted
## 적이 스스로 못 움직이는 동안 (모든 적 공통): 개별 멈춤 떨림 (Enemy.freeze·bite)과 기절·넘어짐 밀림.
## 상태 값(_freeze_left·_bite_px·knockback·launch)은 Enemy에 그대로, 여기는 그 동안의 한 프레임.
## enemy.gd에서 나눔 (400줄, 동작 같음).


## 멈춤 중: 움직이지 않고 동작도 멈춘 채 좌우로 떤다. 넉백은 멈춤이 끝나면 그대로 이어진다.
static func tick_freeze(e: Enemy, delta: float) -> void:
	e._freeze_left = maxf(e._freeze_left - delta, 0.0)
	e._flash = maxf(e._flash - delta, 0.0)
	BossRanks.shove(e, delta)
	CommanderEngage.tick_frozen(e, delta)  # 적장: 맞아 멈춘 동안에도 공격 쉬는 시계는 간다 (12-21 '붙어서 안 침')
	if e.sprite:
		e.sprite.speed_scale = 0.0 if e._freeze_left > 0.0 else 1.0
		var px := HitReaction.shake_px(Feedback.feel_data().hit_shake_px, e._freeze_left, e._freeze_total)
		if e._bite_px > 0.0:  # 칼이 박힌 멈춤: 줄지 않는 잔떨림, 풀리면 끝
			px = e._bite_px if e._freeze_left > 0.0 else 0.0
			if e._freeze_left <= 0.0:
				e._bite_px = 0.0
		EnemySprite.pose(e, px if Engine.get_physics_frames() % 2 == 0 else -px)
	e.queue_redraw()


## 우두머리·중간 우두머리가 예고 중이고 '예고 중엔 안 멈춤'이 켜져 있나 (EnemyAIData.boss_windup_keeps_going).
## 정예도 예고 중엔 버틴다 (CommanderThreatData.elite_windup_brace, Brace.elite).
static func keeps_going(e: Enemy) -> bool:
	if e.attack == null or e.attack.state != EnemyAttack.State.WINDUP:
		return false
	if Brace.elite(e):
		return CommanderKit.data().elite_windup_brace
	if not CritterSwat.is_boss_tier(e):
		return false
	return Enemy.ai_data().boss_windup_keeps_going


## 개별 멈춤 길이 배수: 우두머리급은 EnemyAIData.boss_freeze_scale (이어지는 멈춤이 패턴을 가리지 않게), 나머지 1.
## 정예는 CommanderThreatData.elite_freeze_scale (Brace.elite).
static func freeze_scale(e: Enemy) -> float:
	if Brace.elite(e):
		return CommanderKit.data().elite_freeze_scale
	if not CritterSwat.is_boss_tier(e):
		return 1.0
	if e.data.is_boss:
		return Enemy.ai_data().boss_freeze_scale
	var k := HardHit.mid_freeze_of(MetaRef.valid(e.target) as Player)  # 영웅 무게 (광개토, HardHitData.mid_freeze_scale)
	return k if k >= 0.0 else Enemy.ai_data().mid_freeze_scale


## 멈추지 않는 떨림을 건다 (더 긴 쪽 유지): 개별 멈춤 대신.
static func shake(e: Enemy, seconds: float) -> void:
	if seconds > e._shake_left:
		e._shake_total = seconds
	e._shake_left = maxf(e._shake_left, seconds)


## 지금 떨림 폭(px, 좌우 번갈아): EnemySprite.pose가 더한다.
static func shake_px(e: Enemy) -> float:
	if e._shake_left <= 0.0:
		return 0.0
	var px := HitReaction.shake_px(Feedback.feel_data().hit_shake_px, e._shake_left, e._shake_total)
	return px if Engine.get_process_frames() % 2 == 0 else -px  # 그리기 프레임마다 좌우 (한 프레임에 물리 걸음이 여럿이어도 떨림이 보이게)


## 기절·넘어짐: 쫓지도 치지도 않고 넉백·크게 날리기만 받는다 (기절시키는 큰 기술도 바로 날아간다).
static func drift(e: Enemy, delta: float) -> void:
	e._update_damage_mult()
	e.velocity = AirJuggle.air_velocity(e, e.knockback, e.launch.tick(delta))  # 띄워 묶인 몸은 바깥으로 안 감 (12-17, AirJuggleData.air_drift)
	e.knockback = e.knockback.move_toward(Vector2.ZERO, e.knockback.length() * e.knockback_damping * delta + 1.0)
	var was := e.global_position
	e.move_and_slide()
	WalkArea.keep_enemy(e)  # 밀려나도 걸을 수 있는 곳 안
	BossRanks.shove(e, delta)
	TellDrift.note(e, e.global_position - was)
	e._flash = maxf(e._flash - delta, 0.0)
	if e.sprite:
		EnemySprite.update(e, false)
		e.sprite_lively = true  # 풀린 첫 걸음에 공격 자세로 바로 돌아가게
	e.queue_redraw()


## 맞은 적만 seconds초 멈추고 떨린다 (Enemy.freeze, Smash식 개별 히트스톱). 더 긴 쪽 유지.
static func freeze(e: Enemy, seconds: float) -> void:
	if keeps_going(e):  # 우두머리 예고 중: 멈추지 않고 떨림만
		shake(e, seconds)
		return
	var k := freeze_scale(e)  # 우두머리 0 (떨림만), 중간 우두머리 짧게
	if k <= 0.0:
		shake(e, seconds)
		return
	seconds *= k
	if seconds > e._freeze_left:
		e._freeze_total = seconds
	e._freeze_left = maxf(e._freeze_left, seconds)


## 칼이 박힌 멈춤 (Enemy.bite, BladeBite): 적어도 seconds초 멈추고 (피해 멈춤이 더 길면 그쪽: 짧게 덮으면 정예가 일찍 풀려 다시 밀고 온다,
## 한산 seed 11 접촉 패배) px만큼 고르게 떨다가, 풀리면 넉백·날리기가 이어진다.
static func bite(e: Enemy, seconds: float, px: float) -> void:
	e.freeze(seconds)
	if e._freeze_left > 0.0:
		e._bite_px = px


## 기술이 거는 붙잡기 (Enemy.hold, 광개토 내려앉기 등): 잡몹은 멈춤 그대로, 우두머리급은 기절 규칙으로 (EnemyStatus: 짧게·점점 짧게·휘청 게이지).
static func hold(e: Enemy, seconds: float) -> void:
	if CritterSwat.is_boss_tier(e) or (e.data and e.data.is_elite):
		EnemyStatus.stun(e, seconds)
	else:
		e.freeze(seconds)
