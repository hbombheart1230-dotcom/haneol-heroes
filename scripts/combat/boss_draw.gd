class_name BossDraw
extends RefCounted
## 우두머리 무작위 기술 뽑기 (BossDrawPool, B2): 판 시작 때 판 씨앗으로 묶음에서 n개를 뽑아 보스 데이터 사본의
## 바탕·단계 patterns에 더한다 (원본 .tres는 그대로, BossHpScale처럼). 그 판 안에서는 고정.
## 제어는 max_control개까지, 금지 짝은 함께 안 뽑는다. 처음 쓸 때 외침·예고 +0.3초는 BossStaging이 EnemyAttack.first_use로.

const META_SEED := &"boss_draw_seed"
## 판 씨앗 전용 RNG (전역 randi를 건드리지 않는다: 보통 판의 다른 무작위가 예전과 같게).
static var _rng: RandomNumberGenerator


## 판 시작 때 새 씨앗 (StageApply.stage가 begin_run마다). 같은 판에서 다시 적용해도 같은 뽑기.
static func new_seed(m: Object) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	m.set_meta(META_SEED, _rng.randi())


static func seed_of(m: Object) -> int:
	return int(m.get_meta(META_SEED, 0))


## 난이도 단계(0 보통·1 어려움·2 지옥)에서 뽑을 수 (묶음의 draws_by_level).
static func draws_for(pool: BossDrawPool, level: int) -> int:
	if pool == null or pool.draws_by_level.is_empty():
		return 0
	return maxi(pool.draws_by_level[clampi(level, 0, pool.draws_by_level.size() - 1)], 0)


## 고른 난이도까지 보는 뽑기 수: 보통(mode 0)은 장이 깊어도 0 — 고정 (사용자: 보통 고정, 어려움부터 무작위 뽑기, 메인 12-08).
## mode < 0 (난이도를 모름, 옛 부름)은 똑똑함 단계 표 그대로.
## 묶음에 draws_by_mode가 있으면 고른 난이도(mode ≥ 0)로 바로 (와키자카: 어려움 +1, 지옥 +2).
static func draws_on(pool: BossDrawPool, level: int, mode: int) -> int:
	if pool and not pool.draws_by_mode.is_empty() and mode >= 0:
		return maxi(pool.draws_by_mode[clampi(mode, 0, pool.draws_by_mode.size() - 1)], 0)
	return 0 if mode == 0 else draws_for(pool, level)


## 판의 난이도 단계: 판 설정(RunConfig)에 difficulty_level이 있으면 그것 (B1이 넣는다), 없으면 0 (보통).
static func level_of(m: Object) -> int:
	var rc: Object = m.get("run_config") if m else null
	return int(rc.get("difficulty_level")) if rc and "difficulty_level" in rc else 0


## 묶음에서 n개 (씨앗 고정, 제어 상한·금지 짝을 지킨다). 묶음이 작아 다 못 채우면 채운 만큼.
## loose: 제어 기술 수를 안 가린다 (적장 사냥의 대장: 갈수록 제 기술이 다 나온다. 이만주는 제어가 둘이라 셋째가 안 나왔다, 12-27).
## base: 보스 바탕 공격 (뽑기 아닌 것). 그 draw_tags와도 금지 짝이면 뽑지 않는다 (바탕 장치 ↔ 뽑기, 0.4.4).
static func pick(pool: BossDrawPool, n: int, seed: int, base: Array = [], loose: bool = false) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	if pool == null or n <= 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var order: Array = pool.skills.duplicate()
	for i in range(order.size() - 1, 0, -1):  # 섞기 (Fisher-Yates)
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	for s in order:
		if out.size() >= n:
			break
		if s is EnemyAttackData and allowed(pool, out, s, base, loose):
			out.append(s)
	return out


## chosen에 s를 더해도 되나: 같은 기술 아님, 제어 상한, 금지 짝 (뽑은 것끼리, 그리고 바탕 공격 base와도).
static func allowed(pool: BossDrawPool, chosen: Array, s: EnemyAttackData, base: Array = [], loose: bool = false) -> bool:
	if FoeHuntOnly.skips(s):  # 적장 사냥: 졸병을 부르기만 하는 기술은 안 뽑는다 (그 자리에 다른 기술)
		return false
	if s in chosen:
		return false
	if "control" in s.draw_tags and not loose:
		var controls := chosen.filter(func(c: EnemyAttackData) -> bool: return "control" in c.draw_tags).size()
		if controls >= pool.max_control:
			return false
	for c in chosen:
		if forbidden_pair(pool, c, s, loose):
			return false
	for b in base:
		if b is EnemyAttackData and not b.draw_tags.is_empty() and forbidden_pair(pool, b, s, loose):
			return false
	return true


## 보스 바탕 공격 (바탕·단계 patterns와 그 이어치기, 뽑기 기술 빼고): 바탕 장치의 draw_tags를 뽑기 금지 짝에 쓴다.
static func base_attacks(boss: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var lists: Array = [boss.patterns]
	for ph in boss.phases:
		if ph:
			lists.append(ph.patterns)
	for list in lists:
		for a in list:
			var x: EnemyAttackData = a
			while x and not out.has(x):
				if x.draw_name == "":
					out.append(x)
				x = x.follow_up
	return out


static func forbidden_pair(pool: BossDrawPool, a: EnemyAttackData, b: EnemyAttackData, loose: bool = false) -> bool:
	for f in pool.forbidden:
		var ab := f.split("+")
		if ab.size() != 2:
			continue
		if loose and ab[0] == "control" and ab[1] == "control":
			continue
		if (ab[0] in a.draw_tags and ab[1] in b.draw_tags) or (ab[1] in a.draw_tags and ab[0] in b.draw_tags):
			return true
	return false


## 뽑은 기술을 더하고, 난이도가 높으면 지옥 단계(BossFeelData.extra_phase)를 붙인 사본.
## n < 0이면 단계 level(똑똑함 단계, SmartsLadder)의 draws_for. 지옥 단계는 난이도 mode(0 보통·1 어려움·2 지옥)를 본다
## (mode < 0이면 level과 같음 — 옛 부름). 바꿀 것이 없으면 그대로 돌려준다 (보통 = 원본).
## group: 같은 무리(판에 살아 있는 다른 중장)의 수 (group_moves) — 금지 짝을 무리 단위로 본다 (K2, 12-13).
static func apply(boss: EnemyData, seed: int, n: int = -1, level: int = 0, mode: int = -1, group: Array = []) -> EnemyData:
	if boss == null or boss.boss_feel == null:
		return boss
	var feel := boss.boss_feel
	var picks: Array[EnemyAttackData] = []
	if feel.draw_pool:
		var base := base_attacks(boss)
		base.append_array(group)
		picks = pick(feel.draw_pool, n if n >= 0 else draws_on(feel.draw_pool, level, mode), seed, base, FoeHunt.on() and boss.is_boss)
	var extra := feel.extra_phase if feel.extra_phase and (mode if mode >= 0 else level) >= feel.extra_phase_from else null
	var follow := feel.smarts_follow if feel.smarts_follow and level >= feel.smarts_follow_from else null
	# 둘째 고리는 지옥만 (난이도를 알면): 똑똑함 칸은 보통에서도 3까지 올라 읽는 수가 새던 것 (boss_difficulty_tools_12-04)
	var follow2 := feel.smarts_follow_2 if feel.smarts_follow_2 and level >= feel.smarts_follow_2_from and (mode < 0 or mode >= 2) else null
	if picks.is_empty() and extra == null and follow == null and follow2 == null:
		return boss
	var c := boss.duplicate() as EnemyData
	var own0: Array[EnemyAttackData] = []
	own0.append_array(boss.patterns if not boss.patterns.is_empty() else ([boss.attack] if boss.attack else []))
	var base: Array[EnemyAttackData] = own0.duplicate()
	base.append_array(picks)
	c.patterns = base
	var src: Array[BossPhaseData] = []
	src.append_array(boss.phases)
	if extra:
		src.append(extra)
	var phases: Array[BossPhaseData] = []
	var last: Array[EnemyAttackData] = own0  # 앞 단계 공격 (빈 단계가 이어 쓰는 것, 뽑기 전)
	for ph in src:
		if ph == null:
			phases.append(ph)
			continue
		if ph.patterns.is_empty() and ph != extra:  # 빈 단계는 앞 단계 공격을 이어 쓴다 (BossPhases)
			phases.append(ph)
			continue
		var own: Array[EnemyAttackData] = []
		own.append_array(ph.patterns if not ph.patterns.is_empty() else last)
		last = own
		var p2 := ph.duplicate() as BossPhaseData
		var list: Array[EnemyAttackData] = []
		list.append_array(own)
		list.append_array(picks)
		p2.patterns = list
		phases.append(p2)
	c.phases = phases
	if follow:  # 자기 이어치기 끝에 한 고리 더 (뽑기 기술은 그대로)
		BossSmartsFollow.extend(c, follow)
	if follow2:  # 지옥 둘째 고리 (그 끝에 또 하나)
		BossSmartsFollow.extend(c, follow2)
	return c


## 무리 단위 꼴 (K2, 중장·정예 설계 12-13): sp 아래 살아 있는 중장(boss_feel, 대장 아님)마다 대표 꼴 ①(첫 공격과 그 이어치기)과
## 뽑은 기술. 새 중장의 뽑기가 이것과 금지 짝(draw_tags)이면 뽑지 않는다 — 무리 안 같은 꼴·장판 둘·제어 둘 겹침을 막는다.
static func group_moves(sp: Node) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	if sp == null:
		return out
	for c in sp.get_children():
		var o := c as Enemy
		if o == null or o.is_queued_for_deletion() or o.data == null or o.data.is_boss or o.data.boss_feel == null or o.health == null or o.health.is_dead():
			continue
		var x: EnemyAttackData = o.data.patterns[0] if not o.data.patterns.is_empty() else o.data.attack
		while x and not out.has(x):
			out.append(x)
			x = x.follow_up
		for p in picks_of(o.data):
			if not out.has(p):
				out.append(p)
	return out


## 이 데이터에 들어 있는 뽑기 기술 (draw_name이 있는 공격, 이름마다 하나). 단계 배율 사본도 이름으로 알아본다.
static func picks_of(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	if d == null:
		return out
	var lists: Array = [d.patterns]
	for ph in d.phases:
		if ph:
			lists.append(ph.patterns)
	var seen := {}
	for list in lists:
		for a in list:
			if a is EnemyAttackData and a.draw_name != "" and not seen.has(a.draw_name):
				seen[a.draw_name] = true
				out.append(a)
	return out


## 처음 쓸 때 외침: 보스 머리 위 인장 글 (부르기 외침 BossCalls._shout과 같은 자리·색). 화면 글은 한국어 이름.
static func announce(d: EnemyAttackData, e: Enemy) -> void:
	var fb := Feedback.instance
	if fb == null or not is_instance_valid(e) or fb.fx == null or d.draw_name == "":
		return
	var pool: BossDrawPool = e.data.boss_feel.draw_pool if e.data and e.data.boss_feel else null
	if pool and not pool.announce:  # 이름은 데이터에만 (화면엔 간판·필살 이름만, 메인 결정 7)
		return
	fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 2.4), d.draw_name, Ink.SEAL)
