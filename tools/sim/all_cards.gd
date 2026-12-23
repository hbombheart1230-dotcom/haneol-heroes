extends Node
## 판이 시작되면 그 영웅의 모든 패를 끝까지 익혀 둔다 (곁 모드 "모든 패 끝까지"가 가장 무거운 판 — 재기·시뮬용, 메인 12-23).
## 일반 패는 BranchLock.top까지 (곁 모드면 두 갈래 다 한 단계 더), 큰 변형은 max_stacks. 판마다 한 번 (장면이 바뀌면 다시).
## 쓰는 곳: tools/bench/bench_loop.gd (surv_cards=1), tools/sim/surv_sim.gd (HH_AP_ALLCARDS=1). root에 add_child.

var _done_for := 0
## 마지막 판에 익힌 패 단계 수 (보고용).
var learned := 0


func _physics_process(_delta: float) -> void:
	var main := get_tree().current_scene
	if main == null or main.get_instance_id() == _done_for or main.get("build") == null or main.get("progress") == null:
		return
	var build: RunBuild = main.build
	if build == null or build.hero == null or build.player == null or not main.state.is_playing():
		return
	_done_for = main.get_instance_id()
	learned = learn(build, main.progress.stacks)
	print("[all-cards] %s: %d단계 익힘 (곁 모드 %s)" % [build.hero.id, learned, CardFree.on])


## 모든 패를 끝까지 (stacks도 같이 올린다 — 고르기 창이 다시 내지 않게). 익힌 단계 수.
static func learn(build: RunBuild, stacks: Dictionary) -> int:
	var n := 0
	for pool: UpgradePool in [build.hero.upgrade_pool, build.hero.major_pool]:
		if pool == null:
			continue
		for u in pool.upgrades:
			if u == null:
				continue
			var top := BranchLock.top(build.hero.upgrade_pool, u, stacks) if pool == build.hero.upgrade_pool else u.max_stacks
			while int(stacks.get(u.id, 0)) < top and not build.card_capped(u, 1):
				build.apply(u)
				stacks[u.id] = int(stacks.get(u.id, 0)) + 1
				n += 1
	return n
