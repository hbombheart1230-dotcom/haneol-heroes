class_name CritterAim
extends RefCounted
## 풀벌레가 어느 적에게 갈지 (SummonCritter의 규칙을 나눈 것): 고르기, 옆 졸병으로 옮겨 앉기, 같은 주인의 벌레끼리 나눠 맡기.

## 적 → 그 적을 맡은 풀벌레 (퍼짐 켠 풀벌레끼리 나눠 갖는 표, 한 번 만들어 계속 씀: 틱마다 무리를 훑지 않는다).
static var _claims: Dictionary = {}


## 다음 목표 (가장 가까운 산 적). 없으면 null.
static func pick(c: SummonCritter) -> Enemy:
	if c.ctx == null:
		return null
	var best: Enemy = null
	var best_d := c.seek_radius
	var any: Enemy = null  # 남는 적이 없을 때: 그냥 가장 가까운 적
	var any_d := c.seek_radius
	var foes := c.ctx.enemies_in_radius(c.global_position, c.seek_radius)
	if c.one and is_instance_valid(c.owner_node):  # 한 놈 물기 (변형): 새로 고를 때는 영웅 둘레, 화면 안의 적만
		foes = StrongestFoe.fair(foes, c.owner_node.global_position)
	if c.troops_first:  # 번지는 나비: 화면 안에 졸병이 있으면 졸병만 (숨은 적·목책 같은 세움 것은 졸병으로 치지 않는다)
		var troops := foes.filter(func(e: Enemy) -> bool: return CritterPile.rank(e) == 0 and CritterForms.open(e) and StrongestFoe.seen(e))
		if not troops.is_empty():
			foes = troops
	var seats := {}  # 대장급에 앉은 벌레 수 (이 함수가 끝날 때까지 아무 벌레도 목표를 바꾸지 않는다)
	var top_tier: Enemy = null  # shy: 다른 적이 하나도 없을 때만
	for en in foes:
		if en.health.is_alive():
			var d := en.global_position.distance_to(c.global_position)
			if CritterBossRules.seated_out(c, en, seats):
				continue
			if c.shy and CritterSwat.is_boss_tier(en):
				top_tier = en
				continue
			if d < any_d:
				any_d = d
				any = en
			if d < best_d and not (c.spread and taken_by_other(c, en)):
				best_d = d
				best = en
	var got := best if best else (any if any else top_tier)
	var rule := CritterPile.rule(c.owner_node)
	if rule != null and rule.focus and not c.roam:  # 모으기: 대장 > 중장 > 정예가 보이면 그 적 하나에 몰림 (졸병뿐이면 예전 그대로 — 흩어진 떼에서 세지지 않게)
		var top := 0
		var focus_pick: Enemy = null
		for en in foes:
			var rk := CritterPile.rank(en)
			if en.health.is_alive() and rk >= 1 and (rk > top or (rk == top and en.global_position.distance_to(c.global_position) < focus_pick.global_position.distance_to(c.global_position))) \
					and not CritterBossRules.seated_out(c, en, seats):
				top = rk
				focus_pick = en
		if focus_pick != null:
			got = focus_pick
	if c.one:
		got = CritterPile.one_target(c.owner_node, got)
	if c.spread and got != c.target:
		release(c)
		if got and not taken_by_other(c, got):
			_claims[got] = c
	c.target = got
	return c.target


## 문 졸병 t에서 hop 안의 옆 졸병으로 옮겨 앉는다 (다른 벌레가 안 맡은 적부터, 가까운 순). 반환: 옮길 데가 있었나.
static func hop_on(c: SummonCritter, t: Enemy) -> bool:
	if c.hop <= 0.0 or CritterPile.rank(t) > 0:
		return false
	var best: Enemy = null
	var best_d := INF
	for en in c.ctx.enemies_in_radius(t.global_position, c.hop):
		if en == t or not en.health.is_alive() or CritterPile.rank(en) > 0 or (c.one and not StrongestFoe.seen(en)):
			continue
		var d := en.global_position.distance_to(t.global_position) + (1000.0 if taken_by_other(c, en) else 0.0)
		if d < best_d:
			best_d = d
			best = en
	if best == null:
		return false
	release(c)
	c.target = best
	if c.spread and not taken_by_other(c, best):
		_claims[best] = c
	return true


## 같은 주인의 다른 (살아 있는) 풀벌레가 이 적을 맡았는지.
static func taken_by_other(c: SummonCritter, en: Enemy) -> bool:
	var who: Variant = _claims.get(en)
	if who == null or not is_instance_valid(who) or who == c:
		return false
	var o := who as SummonCritter
	return o.owner_node == c.owner_node and not o.is_queued_for_deletion() and o.target == en


static func release(c: SummonCritter) -> void:
	if is_instance_valid(c.target) and _claims.get(c.target) == c:
		_claims.erase(c.target)


## 풀린 적 열쇠를 지운다 (적이 먼저 지워짐).
static func sweep() -> void:
	for k in _claims.keys().filter(func(x: Variant) -> bool: return not is_instance_valid(x)):
		_claims.erase(k)
