class_name HeroBlow
extends RefCounted
## 맞은 영웅의 몸이 어느 쪽으로 어떻게 움직이나 (순수 계산, 사용자 12-23 "날리면 날아가고 날아가는 방향, 내려찍으면 넘어지고 짜부라지고"):
## 쓸기 = 칼이 가는 쪽, 돌진 = 돌진하는 쪽 + 서 있던 옆쪽, 찌르기 = 줄을 따라 뒤로, 그 밖(내려찍기·충격파·폭발) = 친 적 반대쪽.
## 큰 한 방(HeroKnock)과 평타의 작은 움찔(HeroCcReact)이 같은 규칙을 쓴다. 값은 HeroKnockData.

## 작은 움찔의 꼴 (HurtBeat.style): PLAIN = 예전 그대로 (졸병·화살·장판).
enum Style { PLAIN, SWEEP, THRUST, SLAM, RISE }


## 이 공격이 쓸기처럼 옆으로 미나 (칼 가는 쪽을 아는 것).
static func sweeps(d: EnemyAttackData) -> bool:
	return d != null and d.sweep_side != 0 and d.kind != EnemyAttackData.Kind.CHARGE


## 칼이 영웅 자리에서 가는 쪽: 적 둘레의 접선. side 1 = 적의 왼쪽 → 오른쪽 (EnemyAttackData.sweep_side와 같은 약속).
static func blade_dir(away: Vector2, side: int) -> Vector2:
	return -away.normalized().orthogonal() * float(side)


## 밀리는 쪽 (단위 벡터). away = 친 적 → 영웅, aim = 공격이 겨눈 쪽, side_px = 영웅이 돌진 줄에서 옆으로 벗어난 px (오른손 쪽이 +).
static func dir_for(d: EnemyAttackData, away: Vector2, aim: Vector2, k: HeroKnockData) -> Vector2:
	var out := away.normalized() if away.length_squared() > 1.0 else (aim.normalized() if aim.length_squared() > 0.0001 else Vector2.DOWN)
	if d == null:
		return out
	if sweeps(d):
		return (out * (1.0 - k.sweep_weight) + blade_dir(out, d.sweep_side) * k.sweep_weight).normalized()
	var line := aim.normalized()
	if line == Vector2.ZERO:
		return out
	if d.kind == EnemyAttackData.Kind.CHARGE:
		var lat := line.orthogonal()
		var off := clampf(away.dot(lat) / maxf(d.width * 0.5, 1.0), -1.0, 1.0)
		return (line + lat * off * k.charge_side).normalized()
	if d.kind == EnemyAttackData.Kind.THRUST:
		return line
	return out


## 큰 한 방에 공중에서 도는 꼴: 쓸기 = 옆으로 빙글, 돌진·솟구침·폭발 = 뒤로 재주, 내려찍기·찌르기 = 안 돎.
static func turn_for(d: EnemyAttackData, knock: int) -> int:
	if knock == HeroKnockData.Knock.LAUNCH:
		return HeroKnock.Turn.FLIP
	if knock != HeroKnockData.Knock.FLY:
		return HeroKnock.Turn.NONE
	return HeroKnock.Turn.SPIN if sweeps(d) else HeroKnock.Turn.FLIP


## 작은 움찔의 꼴: 적장(대장·중장·정예)이 예고하고 친 것만. mark = 위에서 떨어진 것(포탄·돌)인지는 부르는 쪽이 안다.
static func small_style(src: Object, cause: StringName, from_above: bool) -> int:
	if cause == &"mark":
		return Style.SLAM if from_above else Style.PLAIN
	var e := src as Enemy
	if cause != &"attack" or e == null or not is_instance_valid(e) or e.attack == null or e.attack.data == null or not BigHit.applies_to(e):
		return Style.PLAIN
	if e.attack.windup_left() > 0.0:  # 지금 치는 그 공격이 아니다 (그림자 분신·몸통 닿기가 같은 적 이름으로 친 것)
		return Style.PLAIN
	if e.attack.data.hurt_style != Style.PLAIN:
		return e.attack.data.hurt_style
	if sweeps(e.attack.data):
		return Style.SWEEP
	match e.attack.data.kind:
		EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST:
			return Style.THRUST  # 칼 가는 쪽을 모르는 부채꼴도 곧게 뒤로
		EnemyAttackData.Kind.SLAM:
			return Style.SLAM
		EnemyAttackData.Kind.SHOCKWAVE:
			return Style.RISE
	return Style.PLAIN
