extends "res://tools/sim/game_autopilot.gd"
## 적장 사냥 자동 진행 (메인 12-23): 진짜 게임 판으로 적장 사냥을 쓰러질 때까지, 몇 칸까지 가는지와 칸마다 걸린 시간을 적는다.
## 영웅 HH_AP_HERO (- 로 여럿, 비면 넷), 씨앗 HH_AP_SEED_BASE·HH_AP_SEED_N, HH_AP_MISS, HH_AP_DIFFICULTY. 세로 HH_AP_PORTRAIT=1.
## 줄: [hunt] 영웅 diff 난이도 miss % seed s steps n secs t end WIN|LOSE|TIMEOUT died 자리 | 칸마다 이긴 시각:남은 체력%:경지:입은 패 수 ...

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _marks: Array = []
var _go_next := false
## 이 전장에서 잃은 체력: "적:까닭" → [합, 번 수, 거리 합]. 마지막에 맞은 것과 그때 거리.
var _dmg := {}
var _hp := -1
var _last := ""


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
	var heroes: Array = HEROES.map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))
	var have: Array = []
	for h: HeroData in heroes:
		for slot in h.campaign.slots:
			have.append(slot.id)
	FoeHunt.setup(hero, heroes, have, s)
	FoeHunt.difficulty_id = StringName(plan().get("difficulty", "normal"))
	SideMode.active = SideMode.HUNT
	FoeHuntRun.reload = func() -> void:  # 장면 새로 열기 대신: 이 판을 닫고 다음 _one이 연다
		_go_next = true
		current_scene.state.boss_defeated()
	while true:
		_go_next = false
		_dmg = {}
		_hp = -1
		_last = "-"
		_stage = String(FoeHunt.stage_id())
		r = await _one(load("res://data/stages/%s.tres" % _stage) as StageTheme, hero_path, s + 100 * FoeHunt.stage_index, miss)
		if not _go_next:
			break
	print("[hunt] %s diff %s miss %d seed %d steps %d secs %.0f end %s died %s | %s" % [hero.id, FoeHunt.difficulty_id, roundi(miss * 100.0), s,
		_marks.size(), float(r["total"]), r["result"], "%s/%s" % [_stage, r["died"]] if r["result"] != "WIN" else "-", " ".join(_marks)])
	print("[hunt-dmg] %s seed %d %s/%s %s" % [hero.id, s, _stage, r["died"], _dmg_line()])


## 진 전장에서 가장 많이 잃은 까닭 셋: 몫%·번 수·평균 거리, 그리고 마지막 한 방.
func _dmg_line() -> String:
	var keys := _dmg.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _dmg[a][0] > _dmg[b][0])
	var sum := 0.0
	for k in keys:
		sum += _dmg[k][0]
	var out := PackedStringArray()
	for k in keys.slice(0, 3):
		out.append("%s=%d%%/%d번/%dpx" % [k, roundi(100.0 * _dmg[k][0] / maxf(sum, 1.0)), _dmg[k][1], roundi(_dmg[k][2] / _dmg[k][1])])
	return "%s last=%s" % [" ".join(out), _last]


func _note_damage(p: Player) -> void:
	var h := p.health.current
	if _hp > h:
		var src := MetaRef.valid(p.hit_log.src) as Enemy
		var k := "%s:%s" % [src.data.id if src and src.data else &"-", p.hit_log.final_cause]
		var at: float = p.global_position.distance_to(src.global_position) if src else 0.0
		var row: Array = _dmg.get_or_add(k, [0, 0, 0.0])
		row[0] += _hp - h
		row[1] += 1
		row[2] += at
		_last = "%s@%dpx" % [k, roundi(at)]
	_hp = h


func _cards(m: Node) -> int:
	var n := 0
	for k in m.progress.stacks:
		n += int(m.progress.stacks[k])
	return n


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _go_next:  # 이미 다음 전장으로 넘긴 뒤: 이 판으로 칸을 세지 않는다
		return
	_note_damage(bot.player)
	var run := FoeHuntRun.of(m)
	var n := FoeHunt.steps_won(m.spawner.waves, run != null and run.won_stage)
	while _marks.size() < n:
		_marks.append("%.0f:%d:%d:%d" % [m.state.elapsed, roundi(100.0 * bot.player.health.current / maxf(bot.player.health.max, 1.0)), m.progress.level, _cards(m)])
	if run and run.won_stage:  # 떠나는 중: 봇은 쉰다 (패는 _one이 고른다)
		return
	super(m, bot, zh, tally, tap, miss, r)
