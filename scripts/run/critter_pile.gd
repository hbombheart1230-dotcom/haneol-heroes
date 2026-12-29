class_name CritterPile
extends RefCounted
## 사임당 '모아 터뜨리기' (12-24 사용자: 벌레 = 적장 한 방; 패 v4부터 갈래와 상관없이, 벌레 패 두 장부터): 풀벌레가 흩어지지 않고 가장 센 적 하나에 달라붙어 (쌓임),
## 매화(반격)를 내면 쌓인 것이 한꺼번에 날아올라 큰 나비 하나로 그 적에게 내리꽂힌다 (한 번, 큰 숫자 하나, 모은 수만큼 셈).
## 쌓임이 문턱(pile_need) 아래면 매화는 지금 그대로. 매화를 안 쓰면 지금보다 세지면 안 되므로 센 적은 focus_bite_k배로 천천히 문다 (횟수·한 입은 그대로).
## 값 = CritterPileData (data/heroes/critter_pile), 그림 = 아래 세 자리 (비어 있으면 매화 꽃잎 터짐을 크게). 그림 쪽이 채움:
##   on_stack.call(en: Enemy, n: int, need: int)                   STACK_EVERY틱마다 가장 많이 쌓인 적과 그 수 (문턱 표식: n >= need). 벌레가 없으면 안 부르고, en이 null일 수 있다
##   on_launch.call(ctx, en: Enemy, n: int, from: Array, secs: float)  날아오르는 순간 (from = 쌓인 벌레 자리들, secs초 뒤 on_slam)
##   on_slam.call(ctx, en: Enemy, n: int, damage: int)       큰 나비가 내리꽂히는 순간 (크기 = n)
##   on_boost.call(en: Enemy, secs: float)                   터진 뒤 secs초 동안 그 적에 붙는 벌레가 제 물기로 문다 (한눈에: 적 몸이 달아오름)

static var on_stack: Callable = HeadMark.on_pile  # 문턱 표식: 머리 위 보라 나비 (28)
const STACK_EVERY := 6  ## 쌓임을 세어 알리는 간격 (물리 틱)
static var _stack_at: int = -1000
static var on_launch: Callable = SaButterflyFx.launch  # 큰 나비 (28)
static var on_slam: Callable = SaButterflyFx.slam
static var on_boost: Callable
const BOOST := &"pile_boost"
## 한 놈 물기: 영웅에게서 이보다 멀어지면 놓고 가까운 적으로 (px).
const ONE_FAR := 700.0
const ONE := &"critter_one_target"


## 변형 (32): 물지 못하거나 털려 흩어진 나비의 입이 그 적에게 모인 힘으로 남는다 (HELD_FOR초, 매화를 내면 쓰고 비운다).
## 영웅 메타 {적 id: {ref, n, at, watch}}: 적마다 따로라, 대장이 숨은 사이 다른 적을 물어도 대장에게 모은 힘은 남는다.
const HELD := &"critter_held"
const HELD_FOR := 6.0


static func keep(player: Node, en: Enemy, bites: float) -> void:
	if player == null or not is_instance_valid(en):
		return
	if not player.has_meta(HELD):
		player.set_meta(HELD, {})
	var all: Dictionary = player.get_meta(HELD)
	for k: int in all.keys():
		if all[k]["ref"].get_ref() == null:
			all.erase(k)
	var id := en.get_instance_id()
	var n := held(player, en) + bites
	if not all.has(id):
		all[id] = {"ref": weakref(en), "watch": false}
	all[id]["n"] = n
	all[id]["at"] = EnemyAttack.now_sec()
	if not all[id]["watch"]:
		all[id]["watch"] = true
		_watch(player, id)


## 벌레가 다 털린 뒤에도 남은 힘이 있는 동안 문턱 표식과 매화 창을 이어 준다 (붙은 벌레가 하던 일). 적마다 하나만 돈다.
static func _watch(player: Node, id: int) -> void:
	TickDelay.after(player, 0.2, func() -> void:
		var all: Dictionary = player.get_meta(HELD, {})
		if not all.has(id):
			return
		var en := all[id]["ref"].get_ref() as Enemy
		if en and en.health.is_alive() and held(player, en) > 0.0:
			open_on_stagger(player, en)
			note_stack(player as Node2D)
			_watch(player, id)
		else:
			all.erase(id))


static func held(player: Node, en: Enemy) -> float:
	if player == null or en == null or not player.has_meta(HELD):
		return 0.0
	var h: Dictionary = (player.get_meta(HELD) as Dictionary).get(en.get_instance_id(), {})
	return float(h["n"]) if not h.is_empty() and h["ref"].get_ref() == en and EnemyAttack.now_sec() - float(h["at"]) <= HELD_FOR else 0.0


## 이 적에게 모인 힘 전부: 붙은 벌레 + 남은 입.
static func power(tree: SceneTree, player: Node2D, en: Enemy) -> float:
	return strength(on_body(tree, player, en), player) + held(player, en) / _base(player)


static func _base(player: Node2D) -> float:
	var c := (player as Player).hero.kit.tap as CritterSkill if player is Player and (player as Player).hero else null
	return maxf(c.bites_base if c else 4, 1.0)


## 이 영웅의 풀벌레 중 en에 붙어 있는(닿는 거리) 것들.
static func on_body(tree: SceneTree, player: Node2D, en: Enemy) -> Array[SummonCritter]:
	var out: Array[SummonCritter] = []
	if tree == null or en == null or not is_instance_valid(en):
		return out
	for n in tree.get_nodes_in_group(CritterSkill.GROUP):
		var c := n as SummonCritter
		if c == null or c.little or c.owner_node != player or c.is_queued_for_deletion() or c.target != en:
			continue
		if en.global_position.distance_to(c.global_position) <= c.touch_radius + en.body_radius + 12.0:
			out.append(c)
	return out


## 쌓임이 가장 많은 적 (없으면 null).
static func fullest(tree: SceneTree, player: Node2D) -> Enemy:
	var by: Dictionary = {}
	for n in tree.get_nodes_in_group(CritterSkill.GROUP):
		var c := n as SummonCritter
		if c != null and not c.little and c.owner_node == player and not c.is_queued_for_deletion() and is_instance_valid(c.target):
			by[c.target] = int(by.get(c.target, 0)) + 1
	var best: Enemy = null
	var best_n := 0
	for en: Enemy in by:
		if rank(en) < 1:
			continue  # 졸병에 붙은 것은 세지 않는다 (큰 나비는 정예부터)
		var k := on_body(tree, player, en).size()
		if k > best_n:
			best_n = k
			best = en
	for h: Dictionary in (player.get_meta(HELD) as Dictionary).values() if player and player.has_meta(HELD) else []:  # 남은 힘이 더 큰 적이 있으면 그쪽 (정예에 한 마리 붙었다고 대장에게 모은 힘을 잃지 않게)
		var en := h["ref"].get_ref() as Enemy
		if en and en != best and en.health.is_alive() and held(player, en) > 0.0 and not EnemyLeap.is_hidden(en) \
				and player.global_position.distance_to(en.global_position) <= ONE_FAR and (best == null or power(tree, player, en) > power(tree, player, best)):
			best = en
	return best


## 쌓임 수 알림 (붙은 벌레가 부름, STACK_EVERY틱마다 한 번만 센다): 가장 많이 쌓인 적과 그 수를 on_stack에. 규칙이 없으면 아무것도 안 함.
static func note_stack(player: Node2D) -> void:
	var now := Engine.get_physics_frames()
	if absi(now - _stack_at) < STACK_EVERY or not on_stack.is_valid() or player == null or not player.is_inside_tree() or rule(player) == null:
		return
	_stack_at = now
	var tree := player.get_tree()
	var en := fullest(tree, player)
	on_stack.call(en, floori(power(tree, player, en)) if en else 0, rule(player).pile_need)


## 쌓임 순위: 대장 3 > 중장(boss_feel) 2 > 정예 1 > 졸병 0 (벌레가 이 순서로 한 적에 몰린다).
static func rank(en: Enemy) -> int:
	if en == null or en.data == null:
		return 0
	if en.data.is_boss:
		return 3
	if en.data.boss_feel != null or en.data.super_armor:
		return 2
	return 1 if en.data.is_elite else 0


## 이 영웅의 모으기 값 (없으면 null): 풀벌레 기술이 가진 것 (CritterSkill.pile). 갈래·짝과 상관없이,
## 벌레 패가 cards_need장 이상일 때 켜진다 (그 아래는 26처럼 흩어져 문다, 메인 12-24).
## player를 안 주면 지금 판의 고른 영웅. 같이 싸우러 온 영웅에는 없다.
static func rule(player: Variant = null) -> CritterPileData:
	if typeof(player) == TYPE_OBJECT and not is_instance_valid(player):
		return null  # 영웅이 먼저 지워지고 벌레만 남은 틀
	var p := player as Player
	if player == null and Feedback.instance:
		p = Feedback.instance.player
	if p == null or p.hero == null or p.hero.kit == null or p.has_meta(&"ally_hero"):
		return null
	var c := p.hero.kit.tap as CritterSkill
	return c.pile if c and c.pile and c.worm_cards() >= c.pile.cards_need else null


## 모인 힘 = 붙은 벌레들의 입을 모두 더해 패 없는 벌레 몇 마리 몫인지 (한 입 더 고른 벌레는 1마리보다 크게 센다). 문턱·나비 세기·크기가 이것으로.
## 센 적은 벌레가 다 물기 전에 털어 내므로, 늘어난 입이 나비로 돌아온다.
static func strength(pile: Array[SummonCritter], player: Node2D) -> float:
	var bites := 0
	for s in pile:
		bites += s.pile_bites if s.pile_bites > 0 else s.bites
	return float(bites) / _base(player)


## 붙은 벌레의 물기 빠르기 배율: 센 적은 천천히, 그만큼 오래 문다 (SummonCritter.bite_gap). 값이 없으면 1.
static func bite_k(t: Enemy, player: Variant = null) -> float:
	var r := rule(player)
	if r == null or not r.focus or rank(t) < 2:
		return 1.0
	return r.boost_bite_k if t.has_meta(BOOST) else r.focus_bite_k


## '한 놈 물기' (패 v4 변형, CritterSkill.one_target): 영웅의 벌레가 모두 무는 적 하나. 살아 있는 동안 그 적, 쓰러지거나 ONE_FAR 밖·화면 밖으로 나가면 pick으로 바꾼다.
static func one_target(player: Variant, pick: Enemy) -> Enemy:
	if not is_instance_valid(player):
		return pick
	var held: Variant = player.get_meta(ONE) if player.has_meta(ONE) else null  # get_meta의 기본값이 null이면 오류를 적는다
	if is_instance_valid(held) and (held as Enemy).health.is_alive() and player.global_position.distance_to((held as Enemy).global_position) <= ONE_FAR and StrongestFoe.seen(held) and (pick == null or rank(held) >= rank(pick)):
		return held
	if pick:
		player.set_meta(ONE, pick)
	return pick


## 쌓인 적이 휘청(경직)이면 매화 창을 잠깐 연다 (12-24: 피하지 않아도 그 틈에 큰 나비를 낼 수 있게). 쌓임이 문턱 아래거나 규칙이 없으면 아무것도 안 함. 반환: 열었나 (시험).
static func open_on_stagger(player: Node, en: Enemy) -> bool:
	var r := rule(player)
	if r == null or player == null or en == null or not is_instance_valid(en) or en.reaction == null or not en.reaction.is_staggered() or rank(en) < 2:
		return false
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	if caster == null or caster.is_counter_open() or power(player.get_tree(), player, en) < r.pile_need:
		return false
	caster.open_counter(r.stagger_open)
	return true


## 한 방 상한 (순수, 시험용): 그 적의 실제 최대 체력 × 대장 cap_boss / 그 밖 cap_mid.
static func cap_of(r: CritterPileData, max_hp: int, boss: bool) -> int:
	return maxi(roundi(float(max_hp) * (r.cap_boss if boss else r.cap_mid)), 1)


## 한 방 피해 (순수, 시험용): 모인 힘(strength, 상한 pile_cap) × 한 입 피해 × slam_k. 문턱 아래면 0, pile_full보다 적게 모았으면 모자란 만큼 더 약하다
## (넷 = 여덟의 ¼: 패 없이도 나오되 모을수록 훨씬 크게).
static func slam_damage(r: CritterPileData, n: float, per_bite: float) -> int:
	if r == null or n < r.pile_need:
		return 0
	return roundi(minf(n, r.pile_cap) * per_bite * r.slam_k * minf(n / maxf(r.pile_full, 1.0), 1.0))


## 매화를 낼 때: 문턱을 넘은 쌓임이 있으면 터뜨린다. 반환: 준 피해 (0 = 터지지 않음, 매화는 지금 그대로).
static func slam(ctx: SkillContext, beats: int = 0) -> int:
	var r := rule(ctx.player) if ctx and ctx.player else null
	if r == null or not ctx.player.is_inside_tree():
		return 0
	var tree := ctx.player.get_tree()
	var en := fullest(tree, ctx.player)
	if en == null:
		return 0
	var pile := on_body(tree, ctx.player, en)
	var per := 0.0
	var full := power(tree, ctx.player, en)
	var n := mini(floori(full), r.pile_cap)  # 그림 크기
	for c in pile:
		per += float(c.damage) * c.bite_scale
	var tap := ctx.player.hero.kit.tap as CritterSkill
	per = per / pile.size() if not pile.is_empty() else tap.damage * tap.bite_scale  # 다 털리고 남은 힘만으로도
	if tap.finished() and CritterSwat.is_boss_tier(en):
		per *= tap.full_slam_k
	if rank(en) >= 3:
		per *= r.boss_k_focus if tap.one_target else r.boss_k
	var dmg := slam_damage(r, full, per)
	if dmg <= 0:
		return 0
	var cap := cap_of(r, en.health.max, rank(en) >= 3)
	if tap.one_target and rank(en) >= 3:
		cap = roundi(cap * r.cap_focus_k)
	dmg = mini(dmg, cap)
	var from: Array = []
	for i in mini(pile.size(), r.pile_cap):
		from.append(pile[i].global_position + pile[i]._sit)  # 보이는 자리에서 날아오른다
		pile[i].queue_free()
	if held(ctx.player, en) > 0.0:
		(ctx.player.get_meta(HELD) as Dictionary)[en.get_instance_id()]["n"] = 0.0
		for i in range(from.size(), mini(n, 5)):  # 남은 힘은 그 적 둘레에서 날아오른다
			from.append(en.global_position + Vector2.from_angle(TAU * i / 5.0) * (en.body_radius * en.size_mult + 30.0))
	if on_launch.is_valid():
		on_launch.call(ctx, en, n, from, r.slam_delay)
	var ref: WeakRef = weakref(en)  # 기다리는 사이 적이 지워진다: 람다가 노드를 쥐면 오류 줄 (끝없는 싸움 10분에 79줄)
	var land := func() -> void:  # 큰 나비가 내리꽂는 순간 (날아오른 slam_delay 뒤). 그사이 적이 쓰러졌으면 피해도 on_slam도 없다.
		var to := ref.get_ref() as Enemy
		if to == null or not to.health.is_alive():
			return
		_land(ctx, r, to, n, dmg, cap, beats)
	if r.slam_delay > 0.0:
		TickDelay.after(ctx.player, r.slam_delay, land)
	else:
		land.call()
	return dmg


static func _land(ctx: SkillContext, r: CritterPileData, en: Enemy, n: int, dmg: int, cap: int, beats: int) -> void:
	var ref: WeakRef = weakref(en)
	_butterfly(ctx, en, n, dmg)
	ctx.hit(en, dmg)
	if r.boost_time > 0.0:  # 터진 뒤 잠깐 그 적에 붙는 벌레는 제 물기로
		en.set_meta(BOOST, true)
		if on_boost.is_valid():
			on_boost.call(en, r.boost_time)
		TickDelay.after(ctx.player, r.boost_time, func() -> void:
			var to := ref.get_ref() as Enemy
			if to:
				to.remove_meta(BOOST))
	if r.second_beats > 0 and beats >= r.second_beats:  # 거듭 꽃잎: 큰 나비 한 번 더 (절반)
		var again := mini(maxi(roundi(dmg * r.second_share), 1), cap - dmg)  # 합쳐 상한 안
		TickDelay.after(ctx.player, r.second_delay, func() -> void:
			var to := ref.get_ref() as Enemy
			if again > 0 and to and to.health.is_alive():
				_butterfly(ctx, to, n, again)
				ctx.hit(to, again, false))


static func _butterfly(ctx: SkillContext, en: Enemy, n: int, damage: int) -> void:
	if on_slam.is_valid():
		on_slam.call(ctx, en, n, damage)
	else:  # 그림 자리가 비어 있으면: 쌓인 수만큼 큰 매화 꽃잎 터짐
		ctx.impact(en.global_position, Vector2.ZERO, 70.0 + 10.0 * n, 90.0 + 10.0 * n)
