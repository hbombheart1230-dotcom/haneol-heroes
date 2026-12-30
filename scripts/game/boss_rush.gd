class_name BossRush
extends RefCounted
## 대장 바로 (시험판 전용): 전장 고르기의 "대장 바로" 단추로 켜면 판이 물결 없이 우두머리 기다림에서 시작한다.
## 영웅은 표(BossRushTable)의 그 전장 평균 경지·패를 입고 시작한다 (게임과 같은 길: 경지 오름 = RunLevels, 패 = RunBuild.apply).
## 결과 화면 "다시 하기"는 같은 전장·같은 표·같은 와키자카 설정(BossModePick)으로 같은 우두머리 싸움을 다시 연다.
## 켬은 저장하지 않는다 (다시 켜면 꺼짐). 이 판은 기록·이김 표시·연패에 넣지 않는다 (RunEnd.record).
## 릴리스에서는 TestToggles.enabled()가 거짓이라 단추도 판 바꿈도 없다.

const PATH := "res://data/runs/boss_rush_table.tres"

static var armed := false


static func on() -> bool:
	return armed and TestToggles.enabled()


static func table() -> BossRushTable:
	return load(PATH) as BossRushTable


## 판 시작 (Main.begin_run, 영웅 사본·물결이 선 뒤). 바꿨으면 true.
static func begin(m: Node) -> bool:
	var sp: EnemySpawner = m.spawner
	if not on() or sp == null or sp.waves == null or m.player == null or m.run_config == null or m.run_config.stage == null:
		return false
	RunKind.rush(m)  # 기록 머리줄의 판 종류
	var t := table()
	var row := t.row(m.player.hero.id, m.run_config.stage.id) if t else {}
	var way := RushPath.way_for(m.player.hero)
	if (row.get("stacks", {}) as Dictionary).is_empty():  # 표에 그 영웅 줄이 하나도 없음: 고를 길도 없다
		dress(m, row, RushPath.MIXED)
	elif way != &"" and way != RushPath.HAND or not RushPath.ask:
		dress(m, row, way)
	else:
		_later.call_deferred(m, row, way)  # 묻거나 고르는 창은 장면이 다 선 뒤 (멈춤은 그 창이 건다)
	for c in m.get_children():
		if c is ZoneHop:
			(c as ZoneHop).jump_last()  # 구역이 여럿인 전장: 우두머리 구역에 바로
	sp.waves.jump_to_boss()
	return true


## 고른 길로 갖춰 입는다 (RushPath). 안 골랐으면 섞어서 = 표 그대로.
static func dress(m: Node, row: Dictionary, way: StringName) -> void:
	RunKind.rush_cards(m, way, row)
	if way == RushPath.HAND:
		RushPath.by_hand(m, row)
		return
	if RushPath.branch(m.build.hero, way):
		RushPath.grow(m.progress, m.build, row, way)
	else:
		grow(m.progress, m.build, row)
	RushPath.wear_extra(m.progress, m.build, RushPath.extra_cards(m.progress, row), way)
	RushWorn.remember(m.build.hero, RushPath.title(m.build.hero, way if way != &"" else RushPath.MIXED, row), m.progress.stacks)
	if RushPath.ask:  # 손으로 켠 판만: 싸움 전에 입은 패를 한 번 보여 준다 (누르면 시작)
		_show_worn.call_deferred(m)
	else:
		_offer_forms.call_deferred(m)


## 입은 패 한 화면 (RushWorn): 장면이 다 선 뒤, 누르면 닫고 싸움이 이어진다.
static func _show_worn(m: Node) -> void:
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = 6
	m.add_child(layer)
	var w := RushWorn.new()
	layer.add_child(w)
	w.closed.connect(func() -> void:
		layer.queue_free()
		_offer_forms(m), CONNECT_ONE_SHOT)
	if not w.open(true):
		layer.queue_free()
		_offer_forms(m)


## 표의 패로 다 찬 기술의 변형은 싸움 전에 고른다 (다 찼다고 저절로 붙지 않는다). 다 찬 기술이 없으면 아무것도 안 뜬다.
static func _offer_forms(m: Node) -> void:
	if is_instance_valid(m) and m.is_inside_tree() and m.get(&"seal_choice") != null and FormSides.owed(m.build) != &"":
		RunOffers.offer_next(m)


## 싸움 전 한 화면: 아직 안 골랐으면 묻고(RushPathAsk), 고른 뒤 입는다.
static func _later(m: Node, row: Dictionary, way: StringName) -> void:
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	if way != &"":
		dress(m, row, way)
		return
	var layer := CanvasLayer.new()
	layer.layer = 6  # 패 화면(5) 위
	m.add_child(layer)
	var ask := RushPathAsk.new()
	layer.add_child(ask)
	ask.answered.connect(func(i: int) -> void:
		RushPath.picked = ask.ways[i]
		Feedback.ui()
		dress(m, row, RushPath.picked)
		layer.queue_free(), CONNECT_ONE_SHOT)
	ask.ask(m.build.hero, row)


## 경지를 표까지 올리고 (오를 때마다 게임과 같은 능력치·기술 모습·회복) 표의 패를 입힌다. 남은 고르기는 버린다.
static func grow(progress: RunProgress, build: RunBuild, row: Dictionary) -> void:
	var level := int(row.get("level", 1))
	while progress.level < level:
		progress.add_xp(maxi(progress.xp_to_next() - progress.xp, 1), &"rush")
	progress.pending = 0
	var left := {}  # 패 → 남은 단계 수
	var want := {}  # 표의 한 벌 (StringName 열쇠: 끝 잠금 셈)
	var stacks: Dictionary = row.get("stacks", {})
	for id in stacks:
		var u := find(build.hero if build else null, StringName(id))
		if u != null and int(stacks[id]) > 0:
			left[u] = int(stacks[id])
			want[u.id] = int(stacks[id])
	# 표는 고른 차례가 없다 (이름 차례). 실제 판은 갈래가 잠긴 뒤에야 그 갈래 패가 기술당 상한을 넘는다 (BranchLock.lifts_cap).
	# 그래서 한 벌 전체가 잠기는 갈래의 패를 먼저 입혀 잠금을 세우고, 나머지를 입힌 뒤, 상한에 막혔던 패를 바퀴마다 다시 본다.
	var pool: UpgradePool = build.hero.upgrade_pool if build.hero else null
	var lock := BranchLock.locked(pool, want)
	var order: Array = left.keys().filter(func(u: UpgradeDef) -> bool: return lock != &"" and u.branch == lock)
	order.append_array(left.keys().filter(func(u: UpgradeDef) -> bool: return not order.has(u)))
	var majors: UpgradePool = build.hero.major_pool if build.hero else null  # 큰 변형은 맨 뒤, 기술당 상한을 안 본다 (게임도 그렇다)
	var is_major := func(u: UpgradeDef) -> bool: return majors != null and majors.upgrades.has(u)
	order = order.filter(func(u: UpgradeDef) -> bool: return not is_major.call(u)) + order.filter(is_major)
	var moved := true
	while moved and not left.is_empty():
		moved = false
		for u: UpgradeDef in order:
			while left.has(u):
				if SkillRows.on(build.hero):  # 두 줄 셈: 큰 변형 몫과 넘친 단계는 자리가 있는 줄로 (변형은 둘 다 찬 뒤 고른다, _offer_forms)
					var put := SkillRows.place(build, u, progress.stacks)
					if put:
						build.apply(put)
						progress.stacks[put.id] = int(progress.stacks.get(put.id, 0)) + 1
						moved = true
					left[u] = int(left[u]) - 1
					if int(left[u]) <= 0:
						left.erase(u)
				elif FormPick.closed(build.hero.major_pool, u, progress.stacks):  # 형: 같은 기술의 다른 형을 이미 입었으면 뺀다
					left.erase(u)
				elif not is_major.call(u) and build.card_capped(u, 1):
					break
				else:
					build.apply(u)
					progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
					moved = true
					left[u] = int(left[u]) - 1
					if int(left[u]) <= 0:
						left.erase(u)
	for u: UpgradeDef in left:  # 상한에 막혀 못 입은 패 (표가 실제 판과 어긋남을 보이게)
		push_warning("BossRush: %s %d단계 못 입음 (기술당 패 상한)" % [u.id, int(left[u])])


## 영웅의 패 더미(보통·큰 변형·갈래 변형)에서 id로 찾는다.
static func find(h: HeroData, id: StringName) -> UpgradeDef:
	if h == null:
		return null
	for pool: UpgradePool in [h.upgrade_pool, h.major_pool]:
		if pool == null:
			continue
		for u in pool.upgrades:
			if u.id == id:
				return u
		for br in pool.branches:  # 갈래 변형 (BranchReward가 띄우는 큰 패)
			if br and br.reward and br.reward.id == id:
				return br.reward
	return null
