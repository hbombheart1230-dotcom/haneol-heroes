class_name BossShake
extends RefCounted
## 우두머리 떨쳐내기 (BossBreakData shake_*, 사용자 12-08 "정음진·지진·풀벌레가 보스를 계속 가리면 보스가 아예 캔슬"):
## 무력화가 아닌 우두머리급(대장·중장)은 몸에 걸린 영웅 기술을 shake_delay초 뒤 짧게 떨쳐 깬다 — 먹 튐 + 그 기술 그림·효과를 지움.
##   글자 고리 (OrbitGlyphs, 세종 정음진): 우두머리를 따라다니거나 우두머리 위에 펼쳐진 것.
##   깊은 옥새 (DeepSealFx, 광개토): 땅에 박힌 중장이 shake_delay초 뒤 떨치고 올라선다 (대장은 애초에 안 묶인다).
##   풀벌레 (SummonCritter, 사임당): 우두머리 몸 둘레에 붙은 것 (CritterSwat 털기와 같은 '쳐 없앰' 그림).
## 졸병에 걸렸어도 우두머리 몸을 덮으면 같이 깨고(12-22), 안 덮는 것은 그대로. 깨진 기술 하나마다 무력화 게이지를 shake_chip만큼 깎는다 (기술의 쓸모가 남게).
## BossStaging이 매 틱 부른다.

const DATA := preload("res://data/combat/boss_break.tres")
## 떨쳐낸 수 (시험·시뮬 기록).
const COUNT := &"boss_shakes"
const FELT := &"boss_shake_felt"  # 마지막으로 흔들림·소리를 낸 판 시각
## 옆 고리가 대장급마다 처음 친 때 (고리의 메타: 적 id → [born, 나이]).
const SPENT := &"shake_spent"
## 몸 위에 있는 고리·풀벌레를 처음 본 시각 ([우두머리 id, 것 id] → 판 시각): shake_delay를 재려고. 우두머리마다 따로 (여럿이면 서로 안 지움).
static var _seen: Dictionary = {}


static func reset() -> void:
	_seen.clear()


## id([우두머리, 것])가 delay초 넘게 머물렀나 (처음 보면 시각을 적는다).
static func _dwelt(id: Array, now: float, delay: float) -> bool:
	if not _seen.has(id):
		_seen[id] = now
		return false
	if now - float(_seen[id]) < delay:
		return false
	_seen.erase(id)
	return true


static func tick(e: Enemy, d: BossBreakData = DATA) -> void:
	# 우두머리급 = 대장 + 중장(boss_feel) — 사용자 12-22 "대장한테 둘러져서": 둘 다 쳐 낸다 (무력화 동안은 그대로 먹고, 풀리면 같이 부서짐)
	if d == null or d.shake_delay < 0.0 or not (BossBreak.applies(e, d) or (d.enabled and CritterSwat.is_boss_tier(e))) \
			or BossBreak.broken(e) or not e.is_inside_tree():
		return
	var tree := e.get_tree()
	var at := e.global_position
	var body := e.body_radius * e.size_mult
	var n := 0
	var now := EnemyAttack.now_sec()
	if _seen.size() > 256:  # 다른 데로 날아가 사라진 기록이 쌓이지 않게
		_seen.clear()
	for node in tree.get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := node as OrbitGlyphs
		if o == null or o.is_queued_for_deletion():
			continue
		var on_me := is_instance_valid(o.follow) and o.follow == e
		if is_instance_valid(o.follow) and o.follow is Player:  # 영웅 몸을 따라다니는 고리는 그대로 (대장에게 붙으면 늘 깨지니까)
			continue
		if on_me:
			if o.age() >= d.shake_delay:
				o.shatter(e)
				n += 1
		elif o.global_position.distance_to(at) <= body + o.radius * d.shake_ring_k:  # 누구에게 붙었든 대장 몸을 덮으면 (실측 12-22)
			if _dwelt([e.get_instance_id(), o.get_instance_id()], now, d.shake_delay):
				o.shatter(e)
				n += 1
		else:
			_seen.erase([e.get_instance_id(), o.get_instance_id()])
	if tree.has_group(CritterSkill.GROUP):
		for node in tree.get_nodes_in_group(CritterSkill.GROUP):
			var c := node as SummonCritter
			if c == null or c.is_queued_for_deletion():
				continue
			var id := [e.get_instance_id(), c.get_instance_id()]
			if c.global_position.distance_to(at) > body + c.shake_margin:  # 몸 위에 머무는 것만 (졸병을 무는 것도, 12-22), 지나가는 것은 그대로
				_seen.erase(id)  # 벗어나면 다시 들어올 때 0.25초부터
			elif _dwelt(id, now, d.shake_delay):
				n += 0 if c.spilled or c.little or c.scattered else 1  # 작은 나비·이미 흩어진 벌레도 (31). 화접도에서 갈라진 나비는 게이지 몫이 없다 (한 번 부름에 세 배로 깎이던 것, 검토 30)
				c.shaken(e)
	var seal := MetaRef.live(e, DeepSealFx.META) as DeepSealFx
	if seal and seal.bound() >= d.shake_delay:
		seal.shake_off()
		n += 1
	if n <= 0:
		return
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + n)
	if BossBreak.applies(e, d):  # 게이지는 대장만
		BossBreak.chip(e, d.shake_chip * n * e.poise.gauge_max * BossBreak.cc_mult(e), d)
	if e.reaction and e.sprite:  # 짧은 떨쳐내기 몸짓 (맞은 몸짓 한 박자)
		e.reaction.anim_left = minf(e.reaction.data.hit_anim_time, 0.25)
		EnemySprite.start_hit(e)
	if _feel_due(e, now, d.shake_feel_gap):
		Feedback.poise_broken(at, false)


## 고리 o가 이 대장·중장을 더 못 치나 (37): 옆 적에게(빈 자리에) 걸린 고리는 치는 거리가 떨치는 거리보다 길어, 몸을 안 덮어도 끝까지 때렸다.
## 고리는 깨지 않고 (졸병은 계속 맞는다) 이 적만 처음 맞은 지 shake_delay초 뒤부터 안 맞는다. 휘청 동안은 맞고, 이어 준 고리(born)는 새로 센다.
## 보통의 중장은 예전처럼 끝까지 맞는다 (side_ring_mid_from).
static func spent(o: OrbitGlyphs, e: Enemy, d: BossBreakData = DATA) -> bool:
	if d == null or not d.enabled or d.shake_delay < 0.0 or not CritterSwat.is_boss_tier(e) or BossBreak.broken(e):
		return false
	if not e.data.is_boss and e.difficulty_mode < d.side_ring_mid_from:
		return false
	if is_instance_valid(o.follow) and (o.follow == e or o.follow is Player):  # 제게 걸린 고리는 tick이 깨고, 영웅 몸의 고리는 그대로
		return false
	var seen: Dictionary = o.get_meta(SPENT, {})
	var id := e.get_instance_id()
	var was: Array = seen.get(id, [])
	if was.is_empty() or int(was[0]) != o.born:
		seen[id] = [o.born, o._age]
		o.set_meta(SPENT, seen)
		return false
	return o._age - float(was[1]) >= d.shake_delay


## 이번 털기에 흔들림·소리·진동을 낼 때인가: 대장마다 gap초에 한 번 (정음진마다 1.08초 간격으로 한 판 60번 흔들렸다, 12-24). 규칙은 매번 그대로.
static func _feel_due(e: Enemy, now: float, gap: float) -> bool:
	var last := float(e.get_meta(FELT, -INF))
	if gap > 0.0 and now >= last and now - last < gap:
		return false
	e.set_meta(FELT, now)
	return true
