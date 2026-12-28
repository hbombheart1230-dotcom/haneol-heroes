class_name CommanderSpacing
extends RefCounted
## 적장끼리 겹치지 않기 (사용자 19.1.1 12-10 "중장 셋이 겹쳐 몰매"): 값은 CommanderSpacingData.
##   몸 간격: 정예·중간 우두머리는 다른 적장(우두머리 포함)과 몸 반지름 합 + body_margin 안이면 밀려난다.
##   각도 나누기: 영웅 arc_radius 안의 적장끼리 영웅 둘레 각이 arc_deg보다 가까우면 옆으로 돈다 (한쪽에 몰리지 않게).
##   차례 엇갈림: 다른 적장이 치는 순간과 strike_gap초 안에 겹칠 새 예고는 시작을 미룬다 (이어치기·우두머리는 그대로).
## 위협은 그대로 (피해·예고 길이·공격 수 안 바뀜), 미룸은 상대 예고가 남은 만큼뿐 — 묶어 두기(pin-lock) 없음. 졸병은 그대로.

const PATH := "res://data/combat/commander_spacing.tres"

static var override: CommanderSpacingData = null
static var _data: CommanderSpacingData = null


static func data() -> CommanderSpacingData:
	if override:
		return override
	if _data == null:
		_data = load(PATH) as CommanderSpacingData
		if OS.get_environment("HH_BOSS_RANKS") == "0" and _data:
			_data.rank_on = false  # 시뮬 짝 '전' (12-29 대장전 대형 끔)
		if OS.get_environment("HH_GIANT") == "0" and _data:
			_data = _data.duplicate()
			_data.giants = []
		if OS.get_environment("HH_CMD_FORM") == "0" and _data:
			_data.form_on = false  # 시뮬 짝 '전' (12-25 대형·차례 끔 = 12-10 간격 그대로)
	return _data


## 간격 두는 적 (우두머리·정예·boss_feel 포함) — CommanderBrain.is_commander(적장 등급 CommanderKit)와 다른 뜻이라 이름을 나눴다 (12-20).
static func spaces(e: Enemy) -> bool:
	return e != null and e.data != null and (e.data.is_boss or e.data.is_elite or e.data.boss_feel != null)


## 큰 몸: 적장 + 무사·중장·방패병 (EnemyData.big_body). 이름이 아니라 몸으로 간격·차례를 받는다 (12-28).
static func is_big(e: Enemy) -> bool:
	return spaces(e) or (e != null and e.data != null and e.data.big_body and TellTurn.data().on)


## 밀리고 기다리는 쪽: 우두머리 아닌 적장.
static func yields(e: Enemy) -> bool:
	return spaces(e) and not e.data.is_boss


## 겹치면 비키는 쪽: 우두머리 아닌 큰 몸.
static func gives_way(e: Enemy) -> bool:
	return is_big(e) and not e.data.is_boss


## 살아 있는 적장 목록. 틀마다 담아 두지 않는다: 같은 틀 안에서 풀린 적·시험의 손 틱(틀 번호 그대로)에 낡은 목록이 남던 것 (12-10).
## 적장만 부르므로 (몇 마리) 무리 한 바퀴는 싸다.
static func commanders(tree: SceneTree) -> Array[Enemy]:
	return _alive(tree, spaces)


## 살아 있는 큰 몸 (적장 포함).
static func bigs(tree: SceneTree) -> Array[Enemy]:
	return _alive(tree, is_big)


static func _alive(tree: SceneTree, fits: Callable) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in tree.get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o and is_instance_valid(o) and fits.call(o) and o.health and not o.health.is_dead():
			out.append(o)
	return out


## 화면에 그려진 몸: 너비·높이·발 자리 (중심 아래, px). 잰 값 (bodies) × 지금 크기.
static func drawn(e: Enemy) -> Vector3:
	var d := data()
	var b: Vector4 = d.bodies.get(e.data.id, d.body_default)
	return Vector3(b.x, b.y, b.z) * (e.size_mult / maxf(b.w, 0.01))


## EnemySteer.chase: 이동 방향(길이 1 기준)에 더할 밀어내기. 우두머리 아닌 적장만, 꺼져 있으면 ZERO.
static func push(e: Enemy) -> Vector2:
	var d := data()
	if not d.spread_on or d.form_on or not yields(e) or not e.is_inside_tree():  # 대형이 켜지면 CommanderFormation.part가 맨 끝에 건다
		return Vector2.ZERO
	var hero := e.target.global_position if e.target and is_instance_valid(e.target) else Vector2.INF
	var out := Vector2.ZERO
	for o in commanders(e.get_tree()):
		if o == e:
			continue
		out += body_push(e.global_position, o.global_position, e.body_radius * e.size_mult + o.body_radius * o.size_mult + d.body_margin) * d.body_push
		if hero != Vector2.INF:
			out += arc_push(e.global_position, o.global_position, hero, d.arc_radius, d.arc_deg, e._seed_id() < o._seed_id()) * d.arc_push
	return out


## 순수: 간격 gap 안이면 멀어지는 쪽으로 (가까울수록 셈, 0~1). 같은 자리면 옆으로.
static func body_push(me: Vector2, other: Vector2, gap: float) -> Vector2:
	var off := me - other
	var dist := off.length()
	if dist >= gap or gap <= 0.0:
		return Vector2.ZERO
	var dir := off / dist if dist > 0.001 else Vector2.RIGHT
	return dir * (1.0 - dist / gap)


## 순수: 둘 다 영웅 radius 안이고 영웅 둘레 각이 arc_deg보다 가까우면 각이 벌어지는 쪽 둘레 방향 (0~1).
## 같은 각이면 tie(씨앗 작은 쪽)가 한쪽, 상대가 반대쪽으로.
static func arc_push(me: Vector2, other: Vector2, hero: Vector2, radius: float, arc_deg: float, tie: bool) -> Vector2:
	var a := me - hero
	var b := other - hero
	if a.length() > radius or b.length() > radius or a.length() < 1.0 or b.length() < 1.0:
		return Vector2.ZERO
	var diff := b.angle_to(a)  # 상대에서 나까지 각 (부호 = 내가 있는 쪽)
	var lim := deg_to_rad(arc_deg)
	if absf(diff) >= lim:
		return Vector2.ZERO
	var side := signf(diff) if absf(diff) > 0.01 else (1.0 if tie else -1.0)
	return a.normalized().orthogonal() * -side * (1.0 - absf(diff) / lim)


## hush_hold에 덧붙는 문: 우두머리 아닌 적장이 새 예고를 시작하면 다른 적장의 치는 순간과 strike_gap초 안에 겹치면 true (미룸).
static func holds(e: Enemy) -> bool:
	var d := data()
	if not d.stagger_on or not yields(e) or e.attack == null or not e.is_inside_tree():
		return false
	if d.form_on:
		return CommanderTurn.holds(e)
	var mine := strike_in_new(e.attack)
	for o in commanders(e.get_tree()):
		if o != e and o.attack and o.attack.state == EnemyAttack.State.WINDUP and clashes(mine, strike_in(o.attack), d.strike_gap):
			return true
	return false


## 지금 새 예고를 시작하면 몇 초 뒤 치나: 보이는 예고 길이 + 늦게 치기 (사격·이어치기 아님, EnemyAttack.strike_progress와 같은 규칙, 검토 12-10).
static func strike_in_new(a: EnemyAttack) -> float:
	var hold := a.late_hold if a.late_hold > 0.0 and not a.is_shoot() else 0.0
	return TellShowData.get_default().windup_for(a.data, a.tell_level) + hold


## 예고 중인 공격이 몇 초 뒤 치나: 늦게 치기 머묾 중이면 _timer가 남은 머묾, 아니면 남은 예고 + (늦게 치기가 붙으면) 머묾.
static func strike_in(a: EnemyAttack) -> float:
	if a._holding:
		return a._timer
	var hold := a.late_hold if a.late_hold > 0.0 and not a._chain_hit and not a.is_shoot() else 0.0
	return a._timer + hold


## 순수: 지금 시작하면 mine초 뒤 치고, 상대는 theirs초 뒤 친다 — gap 안이면 겹침.
static func clashes(mine: float, theirs: float, gap: float) -> bool:
	return absf(mine - theirs) < gap
