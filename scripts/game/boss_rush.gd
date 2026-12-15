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
	var t := table()
	grow(m.progress, m.build, t.row(m.player.hero.id, m.run_config.stage.id) if t else {})
	for c in m.get_children():
		if c is ZoneHop:
			(c as ZoneHop).jump_last()  # 구역이 여럿인 전장: 우두머리 구역에 바로
	sp.waves.jump_to_boss()
	return true


## 경지를 표까지 올리고 (오를 때마다 게임과 같은 능력치·기술 모습·회복) 표의 패를 입힌다. 남은 고르기는 버린다.
static func grow(progress: RunProgress, build: RunBuild, row: Dictionary) -> void:
	var level := int(row.get("level", 1))
	while progress.level < level:
		progress.add_xp(maxi(progress.xp_to_next() - progress.xp, 1), &"rush")
	progress.pending = 0
	var left := {}  # 패 → 남은 단계 수
	var stacks: Dictionary = row.get("stacks", {})
	for id in stacks:
		var u := find(build.hero if build else null, StringName(id))
		if u != null and int(stacks[id]) > 0:
			left[u] = int(stacks[id])
	# 표는 고른 차례가 없다 (이름 차례). 실제 판은 갈래가 잠긴 뒤에야 그 갈래 패가 기술당 상한을 넘으므로 (BranchLock.lifts_cap),
	# 한 바퀴에 한 단계씩 입히고 상한에 막힌 패는 다음 바퀴에 다시 본다 (잠금이 선 뒤 들어간다). 더 들어가는 것이 없으면 끝.
	var moved := true
	while moved and not left.is_empty():
		moved = false
		for u: UpgradeDef in left.keys():
			if FormPick.closed(build.hero.major_pool, u, progress.stacks):  # 형: 같은 기술의 다른 형을 이미 입었으면 뺀다
				left.erase(u)
				continue
			if build.card_capped(u, 1):
				continue
			build.apply(u)
			progress.stacks[u.id] = int(progress.stacks.get(u.id, 0)) + 1
			moved = true
			left[u] = int(left[u]) - 1
			if int(left[u]) <= 0:
				left.erase(u)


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
