class_name BotLift
extends RefCounted
## 모으는 손가락 (12-26 astra 검토 1번): 게임에서는 손짓으로 기를 모으는 동안 튕겨도 내닫지 않는다 (TouchController._aim_only,
## data/input/touch_move.tres charge_flick_dashes = false). 봇은 Player.request_dash를 곧장 불러 모으는 중에도 내달았다.
## 여기는 그 일이 얼마나 되나 세기만 한다 ([bot] 줄 lift). 난수를 안 쓰고 판을 안 바꾼다.

## all 모으는 중 내달은 수, in 그 가운데 맞을 예고 안에 서 있던 것, tight 그 예고가 0.17초 안쪽에 남았던 것 (손을 뗐다 다시 대면 늦었을 것),
## pressed 모으기가 시작되기 전 누른 채 내달은 것 (게임에서도 된다).
static var c := {"all": 0, "in": 0, "tight": 0, "pressed": 0}


static func reset() -> void:
	c = {"all": 0, "in": 0, "tight": 0, "pressed": 0}


## 내닫기가 시작된 그 순간 (Player.dash_started: 봇이 모으기를 거두기 전). live = 예고 중인 공격 → [이름, 적].
static func on_dash(caster: SkillCaster, live: Dictionary, pos: Vector2) -> void:
	if not caster.is_gesture_charging():
		c["pressed"] += 1 if caster.input.is_down() else 0
		return
	c["all"] += 1
	var left := INF
	for a: EnemyAttack in live.keys():
		if a.state == EnemyAttack.State.WINDUP and a.contains(pos):
			left = minf(left, a.windup_left())
	c["in"] += 1 if left < INF else 0
	c["tight"] += 1 if left < 0.17 else 0


## [bot] 줄: 셈 + 모으기를 시작한 수.
static func report(bot: BossSim) -> Dictionary:
	var d := c.duplicate()
	d["casts"] = bot.charge.casts if bot else 0
	return d
