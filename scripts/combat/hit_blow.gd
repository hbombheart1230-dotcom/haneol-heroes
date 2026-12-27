class_name HitBlow
extends RefCounted
## 영웅의 이번 타가 어느 쪽으로 지나가나 (12-23): 때리는 쪽이 피해 직전에 넣고 바로 지운다 (HitLog.cur과 같은 방식).
## 맞은 적장의 몸(EnemyHitLean)과 쓰러진 잡몹 그림이 읽는다 (그림만). 모르면 예전처럼 영웅 반대쪽.

## 쪽 값 (BasicAttackData.step_blows · SkillDef.blow): 1 = 치는 쪽에서 왼쪽 → 오른쪽, -1 = 반대, 0 = 곧게 (찌르기·모름), DOWN = 내려침.
const DOWN := 2

static var side := 0
## 날아온·그어진 쪽 (글자·줄 기술). ZERO = 없음.
static var flight := Vector2.ZERO
## 치는 쪽의 자리 (영웅·불려 온 영웅·남은 그림자). INF = 모름 (맞은 적이 노리던 영웅으로 셈).
static var from := Vector2.INF
## 이 타를 맞는 적 (instance id, 0 = 누구든). 그 안에서 옆 적에게 번진 피해(번짐·갈래·옮겨붙음)는 이 쪽을 물려받지 않고 영웅 반대쪽.
static var target := 0


static func set_side(s: int, at: Vector2 = Vector2.INF, en: Object = null) -> void:
	side = s
	flight = Vector2.ZERO
	from = at
	target = en.get_instance_id() if en else 0


static func set_flight(v: Vector2, at: Vector2 = Vector2.INF, en: Object = null) -> void:
	side = 0
	flight = v
	from = at
	target = en.get_instance_id() if en else 0


## 지금 타가 이 적을 친 것인가.
static func mine(e: Enemy) -> bool:
	if e.has_meta(EnemyDamage.BLOW):  # 아군 장면의 쓸기에 맞음: 영웅이 친 자리·쪽 기억이 아니라 민 쪽으로 (기병이 오른쪽으로 쳐도 위로 뜨던 까닭)
		return false
	return target == 0 or target == e.get_instance_id()


static func clear() -> void:
	side = 0
	flight = Vector2.ZERO
	from = Vector2.INF
	target = 0


## 치는 쪽 → pos. 치는 자리를 모르면 fallback.
static func away_of(pos: Vector2, fallback: Vector2) -> Vector2:
	var d := pos - from if from != Vector2.INF else Vector2.ZERO
	return d.normalized() if d.length_squared() > 1.0 else fallback


## 평타 연계 step타의 쪽.
static func of_step(d: BasicAttackData, step: int) -> int:
	return d.step_blows[step - 1] if d != null and step >= 1 and step <= d.step_blows.size() else 0


## 기술 한 타: 그 기술이 정한 쪽(ctx.blow_*)이 먼저, 없으면 기술 자료(SkillDef.blow).
static func from_skill(ctx: SkillContext, en: Enemy = null) -> void:
	var at := ctx.from_pos() if ctx.player else Vector2.INF
	if ctx.blow_flight != Vector2.ZERO:
		set_flight(ctx.blow_flight, at, en)
	else:
		set_side(ctx.blow_side if ctx.blow_side != 0 else (ctx.skill.blow if ctx.skill else 0), at, en)


static func down() -> bool:
	return side == DOWN and flight == Vector2.ZERO


## 몸이 밀리는 쪽 (단위 벡터): away = 치는 쪽 → 맞은 적, weight = 칼 가는 쪽을 섞는 몫.
static func body_dir(away: Vector2, weight: float) -> Vector2:
	var out := away.normalized() if away.length_squared() > 0.0001 else Vector2.ZERO
	if flight != Vector2.ZERO:
		var f := flight.normalized()
		if f.dot(out) < 0.0:  # 치는 쪽으로 되돌아오는 줄: 잡아당기듯 보이지 않게 옆으로 가는 몫만
			f -= out * f.dot(out)
		return (out * (1.0 - weight) + f * weight).normalized()
	if absi(side) != 1 or out == Vector2.ZERO:
		return out
	return (out * (1.0 - weight) + HeroBlow.blade_dir(out, side) * weight).normalized()


## 이번 타에 쓰러진 잡몹의 그림(날아가는 시체·먹 튐)이 가는 쪽: 칼 쪽을 섞는다. 산 적의 밀림·날림과, 길의 산 적을 치는 처치 날림(EnemyFling)은
## 예전처럼 영웅 반대쪽 — 싸움이 바뀌지 않게 (메인 12-23).
static func corpse_dir(e: Enemy) -> Vector2:
	var out := e.last_hit_dir()
	if not mine(e) or (side == 0 and flight == Vector2.ZERO) or e.reaction == null or e.reaction.tier != HitReaction.Tier.TRASH:
		return out
	return body_dir(away_of(e.global_position, out), HitLeanData.get_default().trash_weight)
