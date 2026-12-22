class_name BossShake
extends RefCounted
## 우두머리 떨쳐내기 (BossBreakData shake_*, 사용자 12-08 "정음진·지진·풀벌레가 보스를 계속 가리면 보스가 아예 캔슬"):
## 무력화가 아닌 우두머리급(대장·중장)은 몸에 걸린 영웅 기술을 shake_delay초 뒤 짧게 떨쳐 깬다 — 먹 튐 + 그 기술 그림·효과를 지움.
##   글자 고리 (OrbitGlyphs, 세종 정음진): 우두머리를 따라다니거나 우두머리 위에 펼쳐진 것.
##   풀벌레 (SummonCritter, 사임당): 우두머리 몸 둘레에 붙은 것 (CritterSwat 털기와 같은 '쳐 없앰' 그림).
## 졸병에 걸린 같은 기술은 그대로. 깨진 기술 하나마다 무력화 게이지를 shake_chip만큼 깎는다 (기술의 쓸모가 남게).
## BossStaging이 매 틱 부른다.

const DATA := preload("res://data/combat/boss_break.tres")
## 떨쳐낸 수 (시험·시뮬 기록).
const COUNT := &"boss_shakes"
## 붙은 풀벌레를 처음 본 시각 (instance id → 판 시각): shake_delay를 재려고.
static var _seen: Dictionary = {}


static func reset() -> void:
	_seen.clear()


static func tick(e: Enemy, d: BossBreakData = DATA) -> void:
	# 우두머리급 = 대장 + 중장(boss_feel) — 사용자 12-22 "대장한테 둘러져서": 둘 다 쳐 낸다 (무력화 동안은 그대로 먹고, 풀리면 같이 부서짐)
	if d == null or d.shake_delay < 0.0 or not (BossBreak.applies(e, d) or (d.enabled and CritterSwat.is_boss_tier(e))) \
			or BossBreak.broken(e) or not e.is_inside_tree():
		return
	var tree := e.get_tree()
	var at := e.global_position
	var body := e.body_radius * e.size_mult
	var n := 0
	for node in tree.get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := node as OrbitGlyphs
		if o == null or o.is_queued_for_deletion() or o.age() < d.shake_delay:
			continue
		var owner_ok := o.follow == e or not is_instance_valid(o.follow)  # 다른 이(졸병·영웅)를 따라가는 고리는 건드리지 않는다 (검토 12-08)
		if owner_ok and (o.follow == e or o.global_position.distance_to(at) <= body + o.radius * d.shake_ring_k):
			o.shatter()
			n += 1
	var now := EnemyAttack.now_sec()
	if _seen.size() > 256:  # 다른 데로 날아가 사라진 풀벌레 기록이 쌓이지 않게
		_seen.clear()
	if tree.has_group(CritterSkill.GROUP):
		for node in tree.get_nodes_in_group(CritterSkill.GROUP):
			var c := node as SummonCritter
			if c == null or c.is_queued_for_deletion():
				continue
			var id := c.get_instance_id()
			if c.target != e or c.global_position.distance_to(at) > body + c.shake_margin:  # 이 우두머리를 무는 풀벌레만 (지나가거나 졸병을 무는 것은 그대로)
				_seen.erase(id)  # 벗어나면 다시 들어올 때 0.25초부터
				continue
			if not _seen.has(id):
				_seen[id] = now
			elif now - float(_seen[id]) >= d.shake_delay:
				_seen.erase(id)
				c.swatted()
				n += 1
	if n <= 0:
		return
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + n)
	if BossBreak.applies(e, d):  # 게이지는 대장만
		BossBreak.chip(e, d.shake_chip * n * e.poise.gauge_max * BossBreak.cc_mult(e), d)
	if e.reaction and e.sprite:  # 짧은 떨쳐내기 몸짓 (맞은 몸짓 한 박자)
		e.reaction.anim_left = minf(e.reaction.data.hit_anim_time, 0.25)
		EnemySprite.start_hit(e)
	Feedback.poise_broken(at, false)  # 먹 튐
