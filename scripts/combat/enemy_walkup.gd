class_name EnemyWalkup
extends RefCounted
## 걸으며 하는 근접 예고(EnemyAttack.walkup_px)가 치기 EnemyAIData.walkup_lock초 전까지 영웅을 따라간다
## (사용자 결정 2026-12-02 안 '가'): 시작 때의 '도착 자리 ↔ 영웅' 거리만큼 영웅 앞에서 영웅 쪽으로 예고 자리를 다시 놓는다.
## 가만히 서서 밀어내거나 파고들어도 예고가 짧게 떨어지지 않는다. 남은 걸음 + walkup_bonus까지만 쫓아 달아나면 못 닿는다.
## 굳은 뒤엔 그대로 (반응 틈 = walkup_lock초). 예고 길이는 그대로. 몸은 EnemySteer.busy가 aim_dir로 걷는다.


static func track(a: EnemyAttack, self_pos: Vector2, hero: Vector2, velocity: Vector2 = Vector2.ZERO) -> void:
	var aim := hero
	if a.lead_k > 0.0 and a.data.windup >= a.lead_min_windup:  # 앞질러 겨누는 적은 치는 때의 자리를 겨눈 채 따라간다
		aim += (velocity * a.windup_left() * a.lead_k).limit_length(a.lead_max)
	var to_hero := aim - self_pos
	if to_hero.length_squared() > 0.01:
		a.aim_dir = to_hero.normalized()
	a.target_point = aim
	var reach := a.walkup_px / maxf(a.data.windup, 0.1) * maxf(a.windup_left(), 0.0) + a.walkup_bonus  # 남은 걸음 + 덤
	a.aim_origin = self_pos + a.aim_dir * clampf(to_hero.length() - a.walkup_stand, 0.0, reach)
