class_name HitBlow
extends RefCounted
## 영웅의 이번 타가 어느 쪽으로 지나가나 (12-23): 때리는 쪽이 피해 직전에 넣고 바로 지운다 (HitLog.cur과 같은 방식).
## 맞은 적장의 몸(EnemyHitLean)과 잡몹이 날아가는 쪽이 읽는다. 모르면 예전처럼 영웅 반대쪽.

## 쪽 값 (BasicAttackData.step_blows · SkillDef.blow): 1 = 치는 쪽에서 왼쪽 → 오른쪽, -1 = 반대, 0 = 곧게 (찌르기·모름), DOWN = 내려침.
const DOWN := 2

static var side := 0
## 날아온·그어진 쪽 (글자·줄 기술). ZERO = 없음.
static var flight := Vector2.ZERO


static func set_side(s: int) -> void:
	side = s
	flight = Vector2.ZERO


static func set_flight(v: Vector2) -> void:
	side = 0
	flight = v


static func clear() -> void:
	side = 0
	flight = Vector2.ZERO


## 평타 연계 step타의 쪽.
static func of_step(d: BasicAttackData, step: int) -> int:
	return d.step_blows[step - 1] if d != null and step >= 1 and step <= d.step_blows.size() else 0


## 기술 한 타: 그 기술이 정한 쪽(ctx.blow_*)이 먼저, 없으면 기술 자료(SkillDef.blow).
static func from_skill(ctx: SkillContext) -> void:
	if ctx.blow_flight != Vector2.ZERO:
		set_flight(ctx.blow_flight)
	else:
		set_side(ctx.blow_side if ctx.blow_side != 0 else (ctx.skill.blow if ctx.skill else 0))


static func down() -> bool:
	return side == DOWN and flight == Vector2.ZERO


## 몸이 밀리는 쪽 (단위 벡터): away = 치는 쪽 → 맞은 적, weight = 칼 가는 쪽을 섞는 몫.
static func body_dir(away: Vector2, weight: float) -> Vector2:
	var out := away.normalized() if away.length_squared() > 0.0001 else Vector2.ZERO
	if flight != Vector2.ZERO:
		return flight.normalized()
	if absi(side) != 1 or out == Vector2.ZERO:
		return out
	return (out * (1.0 - weight) + HeroBlow.blade_dir(out, side) * weight).normalized()


## 잡몹을 이번 타가 막 바깥으로 날렸으면 그 쪽만 칼 쪽으로 튼다 (거리·시간 그대로). 끌어당기기·이미 날던 몸은 그대로.
static func bend_launch(en: Enemy, from: Vector2) -> void:
	if (side == 0 and flight == Vector2.ZERO) or en == null or en.launch == null or not en.launch.fresh() \
			or en.reaction == null or en.reaction.tier != HitReaction.Tier.TRASH:
		return
	var away := en.global_position - from
	if away.length_squared() < 1.0 or en.launch.dir().dot(away.normalized()) < 0.7:
		return
	en.launch.turn(body_dir(away, HitLeanData.get_default().trash_weight))
