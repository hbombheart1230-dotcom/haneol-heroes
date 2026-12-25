class_name RushPath
extends RefCounted
## 대장 바로의 패 길 (시험판 전용, 사용자 12-23 "대장전바로할때 스킬패 길을 고를 수 있게"): 표(BossRushTable)와 같은 경지·같은 장 수로
##  - MIXED 섞어서: 표 그대로 (기본, 봇·시험이 쓰는 값)
##  - 갈래 id (UpgradePool.branches): 표의 공용 패는 두고, 반대 갈래 패를 이 갈래 패로 바꿔 채운다. 큰 패는 그 뒤에 게임 규칙(FormPick)대로
##  - HAND 직접 고르기: 경지만 올리고 표의 장 수만큼 평소 고르는 창이 이어서 뜬다
## 고른 길은 앱을 끌 때까지 기억한다 (다시 하기·다른 전장에서도 안 묻는다). 바꾸기는 전장 고르기의 단추 (StageSelectRush).

const MIXED := &"mixed"
const HAND := &"hand"

## 고른 길. 빈 이름 = 아직 안 고름 (묻지 않는 봇·시험은 섞어서).
static var picked: StringName = &""
## 싸움 전에 물을지: 전장 고르기의 단추로 켠 판만 (봇·시험은 BossRush.armed만 켜므로 묻지 않는다).
static var ask := false
## 대장 직전에 미리 주는 한 장(LevelRules.boss_extra_cards)을 더할지: 손으로 켠 판(ask)은 늘 실제 판처럼, 봇·시험은 이것을 켤 때만 (HH_AP_RUSH_EXTRA).
static var extra := false


static func reset() -> void:
	picked = &""
	ask = false
	extra = false


## 이 영웅이 고를 수 있는 길 (화면 차례).
static func ways(h: HeroData) -> Array[StringName]:
	var out: Array[StringName] = []
	for br in (h.upgrade_pool.branches if h and h.upgrade_pool else []):
		if br:
			out.append(br.id)
	out.append(MIXED)
	out.append(HAND)
	return out


## 길 이름 (갈래는 게임의 갈래 이름). 섞어서는 표(row)가 있으면 실제로 쏠린 갈래를 붙인다: "평소처럼 (칼 위주)".
static func title(h: HeroData, way: StringName, row: Dictionary = {}) -> String:
	match way:
		MIXED:
			var lean := lean_branch(h, row)
			return Loc.t("평소처럼 (%s 위주)") % Loc.t(lean.title) if lean else "평소처럼"
		HAND:
			return "직접 고르기"
	var br := branch(h, way)
	return br.title if br else ""


## 표의 갈래 패가 한쪽으로 크게 쏠렸으면 그 갈래 (갈래 패 가운데 6할 넘게, 아니면 null = 고르게 섞임). 표 값은 안 바꾼다, 이름만.
static func lean_branch(h: HeroData, row: Dictionary) -> BranchDef:
	var per := {}
	var all := 0
	var stacks: Dictionary = row.get("stacks", {})
	for id in stacks:
		var u := BossRush.find(h, StringName(id))
		if u and u.branch != &"" and not _is_major(h, u):
			per[u.branch] = int(per.get(u.branch, 0)) + int(stacks[id])
			all += int(stacks[id])
	for b in per:
		if all > 0 and int(per[b]) * 10 > all * 6:
			return branch(h, b)
	return null


## 다음 길 (결과 화면 단추): 이 영웅의 길 차례를 돌며, 안 골랐으면 첫 길부터.
static func next_way(h: HeroData) -> StringName:
	var list := ways(h)
	var i := list.find(picked)
	return list[(i + 1) % list.size()] if i >= 0 else list[0]


static func branch(h: HeroData, way: StringName) -> BranchDef:
	for br in (h.upgrade_pool.branches if h and h.upgrade_pool else []):
		if br and br.id == way:
			return br
	return null


## 이번 판의 길: 기억한 것이 이 영웅에게 없으면 (다른 영웅의 갈래) 빈 이름 = 다시 물음.
static func way_for(h: HeroData) -> StringName:
	return picked if picked in ways(h) else &""


## 표 한 줄의 [일반 패 장 수, 큰 패 장 수].
static func counts(h: HeroData, row: Dictionary) -> Vector2i:
	var n := Vector2i.ZERO
	var stacks: Dictionary = row.get("stacks", {})
	for id in stacks:
		var u := BossRush.find(h, StringName(id))
		if u and _is_major(h, u):
			n.y += int(stacks[id])
		elif u:
			n.x += int(stacks[id])
	return n


## 갈래로 갖춰 입기: 경지·장 수는 표와 같게. 채우는 차례는 게임 규칙 그대로 (갈래 변형이 뜰 때면 그것부터, 가장 덜 고른 패부터 고르게,
## 상한에 닿았거나 헛된 패는 건너뜀). 이 갈래 패가 바닥나면 공용 패. 큰 패는 보통 패를 다 입은 뒤 뜰 수 있는 기술에만, 못 채운 자리는 보통 패로.
static func grow(progress: RunProgress, build: RunBuild, row: Dictionary, way: StringName) -> void:
	var h := build.hero
	var pool: UpgradePool = h.upgrade_pool
	var want := counts(h, row)
	var base := {}
	var stacks: Dictionary = row.get("stacks", {})
	for id in stacks:
		var u := BossRush.find(h, StringName(id))
		if u and not _is_major(h, u) and (u.branch == &"" or (u.branch == way and not _is_reward(pool, u))):
			base[id] = int(stacks[id])
	_leave_room(pool, base, want.x, way)
	BossRush.grow(progress, build, {"level": row.get("level", 1), "stacks": base})
	_fill(progress, build, way, want.x)
	while h.major_pool and counts(h, {"stacks": progress.stacks}).y < want.y:
		var u := _next_major(h, progress.stacks, way)
		if u == null:
			break
		_wear(progress, build, u)
	_fill(progress, build, way, want.x + want.y - counts(h, {"stacks": progress.stacks}).y)


## 보통 패가 n장이 될 때까지 이 갈래로 채운다.
static func _fill(progress: RunProgress, build: RunBuild, way: StringName, n: int) -> void:
	while counts(build.hero, {"stacks": progress.stacks}).x < n:
		var u := _next(build.hero.upgrade_pool, build, progress.stacks, way)
		if u == null:
			push_warning("RushPath: %s 갈래로 더 입힐 패가 없음" % way)
			return
		_wear(progress, build, u)


## 실제 판이 대장 직전에 더 받는 장 수 (안 켠 봇·시험 판, 표에 패가 없으면 0 = 표 그대로).
static func extra_cards(progress: RunProgress, row: Dictionary) -> int:
	var r := progress.rules()
	return maxi(r.boss_extra_cards, 0) if r and (ask or extra) and not (row.get("stacks", {}) as Dictionary).is_empty() else 0


## 그 몫을 입힌다: 고른 갈래면 그 갈래의 다음 패, 섞어서면 표에 없는 패 하나 (잠긴 갈래·공용 가운데, 모두 있으면 가장 덜 고른 것).
static func wear_extra(progress: RunProgress, build: RunBuild, n: int, way: StringName) -> void:
	var pool: UpgradePool = build.hero.upgrade_pool
	for i in n:
		var lane := way if branch(build.hero, way) else BranchLock.locked(pool, progress.stacks)
		var u := _next(pool, build, progress.stacks, lane) if branch(build.hero, way) else _unseen(pool, build, progress.stacks, lane)
		if u:
			_wear(progress, build, u)


static func _unseen(pool: UpgradePool, build: RunBuild, stacks: Dictionary, lane: StringName) -> UpgradeDef:
	for u in pool.upgrades:
		if u and u.weight > 0.0 and int(stacks.get(u.id, 0)) <= 0 and not _is_reward(pool, u) and not BranchLock.blocks(pool, u, stacks) \
				and UpgradeEffect.useful(build, u) and not build.card_capped(u, 1):
			return u
	return _next(pool, build, stacks, lane)


## 직접 고르기: 경지만 올리고, 표의 장 수만큼 고르는 창을 차례로 연다 (보통 패 먼저, 큰 패는 그 뒤 — RunOffers의 길 그대로).
static func by_hand(m: Node, row: Dictionary) -> void:
	RushWorn.remember(m.build.hero, title(m.build.hero, HAND), m.progress.stacks)
	BossRush.grow(m.progress, m.build, {"level": row.get("level", 1)})
	var n := counts(m.build.hero, row) + Vector2i(extra_cards(m.progress, row), 0)
	var gains: Array[int] = []
	for i in n.x:
		gains.append(1)
	m.levels.gains = gains
	m.set_meta(RunOffers.MAJORS_LAST, true)
	m.major_pending = n.y
	m.break_picks = n.x + n.y
	RunOffers.offer_next(m)


## 표가 이미 이 갈래로 꽉 찼는데 갈래 변형이 없으면 (표를 잰 뒤 생긴 규칙 등), 가장 겹친 패 한 단계를 비워 그 변형이 들어갈 자리를 낸다.
static func _leave_room(pool: UpgradePool, base: Dictionary, want: int, way: StringName) -> void:
	var n := 0
	var mine := 0
	var top: Variant = null
	for id in base:
		for u in pool.upgrades:
			if u and u.id == StringName(id):
				n += int(base[id])
				if u.branch == way:
					mine += int(base[id])
					if top == null or int(base[id]) > int(base[top]):
						top = id
	for br in pool.branches:
		if br and br.id == way and br.reward and n >= want and mine > br.reward_at:
			base[top] = int(base[top]) - 1


static func _wear(progress: RunProgress, build: RunBuild, u: UpgradeDef) -> void:
	build.apply(u)
	progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1


static func _next(pool: UpgradePool, build: RunBuild, stacks: Dictionary, way: StringName) -> UpgradeDef:
	var ok := func(u: UpgradeDef) -> bool: return UpgradeEffect.useful(build, u) and not build.card_capped(u, 1)
	var due := BranchReward.due(pool, stacks, ok)
	if due and due.branch == way:
		return due
	for b: StringName in [way, &""]:
		var best: UpgradeDef = null
		for u in pool.upgrades:
			if u == null or u.branch != b or u.weight <= 0.0 or _is_reward(pool, u) or not ok.call(u):
				continue
			var n := int(stacks.get(u.id, 0))
			if n < BranchLock.top(pool, u, stacks) and (best == null or n < int(stacks.get(best.id, 0))):
				best = u
		if best:
			return best
	return null


static func _next_major(h: HeroData, stacks: Dictionary, way: StringName) -> UpgradeDef:
	var slots := FormPick.open_slots(h.major_pool, stacks, h.upgrade_pool)
	for same: bool in [true, false]:  # 이 갈래의 큰 패부터
		for u in h.major_pool.upgrades:
			if u and u.weight > 0.0 and (u.branch == way) == same and slots.has(u.form_of):
				return u
	return null


static func _is_major(h: HeroData, u: UpgradeDef) -> bool:
	return h.major_pool != null and h.major_pool.upgrades.has(u)


static func _is_reward(pool: UpgradePool, u: UpgradeDef) -> bool:
	return pool.branches.any(func(b: BranchDef) -> bool: return b != null and b.reward == u)
