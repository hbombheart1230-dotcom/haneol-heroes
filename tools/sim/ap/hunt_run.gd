extends "res://tools/sim/game_autopilot.gd"
## 적장 사냥 자동 진행 (메인 12-23): 진짜 게임 판으로 영웅의 전장 셋을 이어, 몇 칸까지 가는지와 칸마다 걸린 시간을 적는다.
## 영웅 HH_AP_HERO (- 로 여럿, 비면 넷), 씨앗 HH_AP_SEED_BASE·HH_AP_SEED_N, HH_AP_MISS, HH_AP_DIFFICULTY. 세로 HH_AP_PORTRAIT=1.
## 줄: [hunt] 영웅 diff 난이도 miss % seed s steps n/9 secs t end WIN|LOSE|TIMEOUT died 자리 | 칸마다 이긴 시각:남은 체력%:경지:입은 패 수 ...

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _marks: Array = []
var _go_next := false


func _run() -> void:
	if plan().has("learned"):
		SimDodge.LEARNED = bool(plan()["learned"])
	var seeds: Array = plan().get("seeds", _list("HH_AP_SEEDS", [11, 23, 37]))
	var misses: Array = plan().get("miss", _list("HH_AP_MISS", [0.2]))
	var picks := OS.get_environment("HH_AP_HERO").split("-", false)
	for s in seeds:
		for h in (Array(picks) if not picks.is_empty() else HEROES):
			for ms in misses:
				await _hunt("res://data/heroes/%s.tres" % h, int(s), float(ms))
	print("[hunt] done")
	FoeHunt.stop()
	FoeHuntRun.reload = Callable()
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _hunt(hero_path: String, s: int, miss: float) -> void:
	var hero := load(hero_path) as HeroData
	_marks = []
	var r := {}
	var stages: Array[StringName] = []
	for slot in hero.campaign.slots:
		stages.append(slot.id)
	FoeHunt.stop()
	FoeHunt.stages = stages
	FoeHunt.hero_id = hero.id
	FoeHunt.difficulty_id = StringName(plan().get("difficulty", "normal"))
	FoeHunt._active = true
	FoeHuntRun.reload = func() -> void:  # 장면 새로 열기 대신: 이 판을 닫고 다음 _one이 연다
		_go_next = true
		current_scene.state.boss_defeated()
	while true:
		_go_next = false
		_stage = String(FoeHunt.stages[FoeHunt.stage_index])
		r = await _one(load("res://data/stages/%s.tres" % _stage) as StageTheme, hero_path, s + 100 * FoeHunt.stage_index, miss)
		if not _go_next:
			break
	var last := FoeHunt.last_result if r["result"] != "TIMEOUT" else {}
	print("[hunt] %s diff %s miss %d seed %d steps %d/%d secs %.0f end %s died %s | %s" % [hero.id, FoeHunt.difficulty_id, roundi(miss * 100.0), s,
		_marks.size(), FoeHunt.total_steps(), float(r["total"]), r["result"], "%s/%s" % [_stage, r["died"]] if r["result"] != "WIN" else "-", " ".join(_marks)])
	if not last.is_empty() and int(last["steps"]) != _marks.size():
		push_error("[hunt] 결과 칸 수가 다름: %s / %d" % [str(last), _marks.size()])


func _cards(m: Node) -> int:
	var n := 0
	for k in m.progress.stacks:
		n += int(m.progress.stacks[k])
	return n


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _go_next:  # 이미 다음 전장으로 넘긴 뒤: 이 판으로 칸을 세지 않는다
		return
	var run := FoeHuntRun.of(m)
	var n := FoeHunt.steps_won(m.spawner.waves, run != null and run.won_stage)
	while _marks.size() < n:
		_marks.append("%.0f:%d:%d:%d" % [m.state.elapsed, roundi(100.0 * bot.player.health.current / maxf(bot.player.health.max, 1.0)), m.progress.level, _cards(m)])
	if run and run.won_stage:  # 떠나는 중: 봇은 쉰다 (패는 _one이 고른다)
		return
	super(m, bot, zh, tally, tap, miss, r)
