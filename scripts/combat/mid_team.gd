class_name MidTeam
extends RefCounted
## 지옥 '함께 싸우기' — 정예·중간 우두머리 합 (EnemyData.team_play, 메인 12-05 '가', 노트 hell_mid_team_plan_2026-12-05.md).
## 무리 하나(첫 놈)가 영웅에게 예고를 걸면, 쉬던 다른 하나(둘째)의 쉬는 시간을 delay로 당기고, 둘째 예고는 영웅이 피할 쪽
## (첫 놈→영웅 줄의 옆 side_px)에 건다. 두 예고 밖에 빠질 길이 하나도 없으면 옮기지 않는다 (늘 하나는 남김, escape_left).
## 계기는 '첫 예고 시작' (영웅 행동을 안 봄) — 규칙 지옥 칸 '호위와 합'·'반 박자 늦춤'. 숫자·예고 길이 그대로. 지옥(고른 난이도 2)만.

const CUE := &"mid_team_cue"
const NEXT := &"mid_team_next"
## 측정용 끄개 (같은 러너 짝 비교: ApVariants team_off). 게임에선 늘 켬.
static var enabled := true
## 판 전체에서 다음 합을 부를 수 있는 시각 — 한 번에 한 짝(둘)만 (이어치기 둘째 발이 또 짝을 불러 셋이 맞물리던 것, 검토 09c16187).
static var _next_call := 0.0


## 지옥 무리 합을 쓰는 적인가.
static func active(e: Enemy) -> bool:
	return enabled and e != null and e.data != null and e.data.team_play and e.difficulty_mode >= 2


## EnemyActions.on_windup 맨 앞: 둘째면 자리를 옮기고, 첫 놈이면 짝을 부른다.
static func on_windup(e: Enemy) -> void:
	if not active(e) or e.attack == null:
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return
	var d := MidTeamData.get_default()
	var now := EnemyAttack.now_sec()
	if e.has_meta(CUE):
		var cue: Array = e.get_meta(CUE)
		e.remove_meta(CUE)
		if now - float(cue[0]) <= d.cue_window:
			_retarget(e, p, cue[1] as Array, d)
		return
	if e.attack.is_chaining() or now < _next_call:  # 이어치기 다음 발·다른 짝이 도는 중엔 부르지 않는다
		return
	var partner := _partner(e, p, d, now)
	if partner == null:
		return
	_next_call = now + d.pair_gap
	partner.set_meta(CUE, [now, region_of(e) if modeled(e.attack) else []])
	partner.set_meta(NEXT, now + d.pair_gap)
	partner.attack.hurry(d.delay)


## 둘째를 고른다: 같은 합 무리, 살아 있고 준비, 이어치기 중 아님, 첫 놈에서 partner_range 안, 쉬는 간격 지남 — 영웅에 가장 가까운 것.
static func _partner(e: Enemy, p: Player, d: MidTeamData, now: float) -> Enemy:
	var best: Enemy = null
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o == e or not active(o) or o.health.is_dead() or o.attack == null:
			continue
		if o.attack.state != EnemyAttack.State.READY or o.attack.is_chaining() or now < float(o.get_meta(NEXT, 0.0)):
			continue
		if o.global_position.distance_to(e.global_position) > d.partner_range:
			continue
		if best == null or o.global_position.distance_squared_to(p.global_position) < best.global_position.distance_squared_to(p.global_position):
			best = o
	return best


## 둘째 예고를 옆 자리로: 양쪽 가운데 빠질 길이 남는 쪽 (영웅이 걷는 쪽 먼저). 둘 다 막히면 그대로 둔다.
static func _retarget(e: Enemy, p: Player, first: Array, d: MidTeamData) -> void:
	if first.is_empty() or not movable(e.attack):
		return  # 첫 예고를 다 그리지 못하는 꼴(뛰기·표식·부채)이거나 둘째가 못 옮기는 꼴이면 박자만 맞춘다 (빈 배열을 읽기 전에, 통합 12-06)
	var to := p.global_position - Vector2(first[1])
	if to.length_squared() < 1.0:
		to = p.global_position - e.global_position
	var side := to.normalized().orthogonal()
	var lead := 1.0 if p.velocity.dot(side) >= 0.0 else -1.0
	for s in [lead, -lead]:
		var spot: Vector2 = p.global_position + side * s * d.side_px
		var mine := region_at(e, spot)
		if mine.is_empty():
			return  # 옮길 수 없는 꼴 (제자리 충격파 등): 박자만 맞춘다
		if escape_left(p.global_position, [first, mine], d, p.walk_area):
			_aim(e, spot)
			return


## 예고를 spot으로 (내려치기·뛰어내리기 = 자리, 사격·돌진 = 방향).
static func _aim(e: Enemy, spot: Vector2) -> void:
	var a := e.attack
	var dir := spot - a.aim_origin
	if dir.length_squared() > 1.0:
		a.aim_dir = dir.normalized()
	a.target_point = spot


## 둘째 자리를 옮겨도 맞는 곳이 따라 옮겨지는 공격: 뛰기(그림자가 영웅을 따라감)·표식(화살 비 등 따로 깔림)·부채 화살은 빼고.
static func movable(a: EnemyAttack) -> bool:
	return modeled(a) and a.data.kind in [EnemyAttackData.Kind.SLAM, EnemyAttackData.Kind.SHOOT, EnemyAttackData.Kind.CHARGE]


## 영역 하나로 다 그려지는 공격인가 (빠질 길 확인이 믿을 만한가).
static func modeled(a: EnemyAttack) -> bool:
	return a != null and a.data != null and not a.data.leap and a.data.marks == null and a.fan_count <= 1 		and not a.data.land_behind and not a.data.strike_at_self and a.data.aim_frac >= 1.0  # v05: 제 자리·벽 뒤·사이를 치는 공격은 그대로


## 지금 예고 영역 [꼴, 기준점, 방향, 반지름(또는 길이), 반폭·반각]. 꼴: 0 원, 1 부채꼴, 2 띠.
static func region_of(e: Enemy) -> Array:
	return _region(e.attack, e.global_position, e.attack.target_point, e.attack.aim_dir)


## 둘째가 spot을 겨눴을 때의 영역 (옮길 수 없는 꼴이면 빈 배열).
static func region_at(e: Enemy, spot: Vector2) -> Array:
	var a := e.attack
	var dir := (spot - a.aim_origin).normalized() if spot.distance_squared_to(a.aim_origin) > 1.0 else a.aim_dir
	match a.data.kind:
		EnemyAttackData.Kind.SLAM, EnemyAttackData.Kind.SHOOT, EnemyAttackData.Kind.CHARGE:
			return _region(a, e.global_position, spot, dir)
	return []


static func _region(a: EnemyAttack, self_pos: Vector2, target: Vector2, dir: Vector2) -> Array:
	var dd := a.data
	match dd.kind:
		EnemyAttackData.Kind.SLAM:
			return [0, target, dir, dd.radius, 0.0]
		EnemyAttackData.Kind.SHOCKWAVE:
			return [0, self_pos, dir, dd.radius, 0.0]
		EnemyAttackData.Kind.CONE:
			return [1, self_pos, dir, dd.radius, deg_to_rad(dd.angle_degrees * 0.5)]
		EnemyAttackData.Kind.SHOOT:
			return [2, a.aim_origin, dir, dd.projectile_range, dd.projectile_radius]
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST:
			return [2, a.aim_origin, dir, dd.length, dd.width * 0.5]  # EnemyAttackHit과 같은 띠 (길이·폭)
	return [0, target, dir, dd.radius, 0.0]


## pt(몸 반지름 r)가 영역 안인가 (순수).
static func inside(reg: Array, pt: Vector2, r: float) -> bool:
	var o: Vector2 = reg[1]
	var dir: Vector2 = reg[2]
	match int(reg[0]):
		0:
			return pt.distance_to(o) <= float(reg[3]) + r
		1:
			var off := pt - o
			return off.length() <= float(reg[3]) + r and (off.length() < 1.0 or absf(dir.angle_to(off)) <= float(reg[4]))
		2:
			var q := Geometry2D.get_closest_point_to_segment(pt, o, o + dir * float(reg[3]))
			return pt.distance_to(q) <= float(reg[4]) + r
	return false


## 빠질 길이 남는가 (순수): 제자리 또는 둘레 escape_dirs 방향 escape_reach 가운데 한 곳이라도 모든 영역 밖이면 true.
## area(걸을 수 있는 곳 다각형)가 있으면 그 밖의 자리는 빠질 곳으로 치지 않는다 (벽에 몰린 영웅).
static func escape_left(hero: Vector2, regions: Array, d: MidTeamData, area := PackedVector2Array()) -> bool:
	var spots: Array[Vector2] = [hero]
	for i in d.escape_dirs:
		spots.append(hero + Vector2.from_angle(TAU * i / maxf(d.escape_dirs, 1)) * d.escape_reach)
	for s in spots:
		if area.size() >= 3 and not Geometry2D.is_point_in_polygon(s, area):
			continue
		var free := true
		for reg in regions:
			if inside(reg, s, d.hero_radius):
				free = false
				break
		if free:
			return true
	return false
