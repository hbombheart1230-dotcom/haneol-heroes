extends "res://tools/sim/game_autopilot.gd"
## 대장 싸움 중에 패 고르는 창이 몇 번, 언제 뜨나 (12-23, 사용자 "패가 대장이랑 싸울때 나와야 되는거야? 흐름이 끊겨").
## HH_BC_STAGES = 전장 여럿 (- 로). 나머지는 game_autopilot 환경 그대로 (HH_AP_RUSH=1이면 대장 싸움만).
## [boss-card] = 창 하나 (대장이 나온 뒤 초, 대장 체력 %, 큰 변형인지, 오른 단계), [boss-cards] = 한 판 합.

var _boss: Enemy
var _t0 := 0.0
var _lv0 := 0
var _sum := 0
var _opens := 0
var _majors := 0
var _steps := 0
var _elites := 0
var _hooked := false


func _hero_runs(_st: StageTheme, _hero: String, seeds: Array, misses: Array) -> void:
	for s in OS.get_environment("HH_BC_STAGES").split("-", false):
		_stage = s
		var st := load("res://data/stages/%s.tres" % s) as StageTheme
		await super(st, StageSim.hero_of(st, ""), seeds, misses)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_boss = null
	_hooked = false
	_opens = 0
	_majors = 0
	_steps = 0
	_elites = 0
	var r: Dictionary = await super(st, hero_path, s, miss)
	var m := current_scene
	print("[boss-cards] %s seed %d miss %d %s boss %.1fs opens %d majors %d steps %d elites %d levels %d left %d hp %s/%s" % [_stage, s, roundi(miss * 100.0),
		r["result"], float(r.get("boss", 0.0)), _opens, _majors, _steps, _elites, int(m.progress.level) - _lv0 if m else 0,
		int(m.progress.pending) if m else 0, str(r.get("hp")), str(r.get("max_hp"))])
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if not _hooked:
		_hooked = true
		_sum = _total(m)
		m.spawner.boss_spawned.connect(func(b: Enemy) -> void:
			_boss = b
			_t0 = m.state.elapsed
			_lv0 = m.progress.level)
		m.seal_choice.chosen.connect(_on_chosen.bind(m))
		m.spawner.enemy_killed.connect(func(e: Enemy) -> void:
			if _boss and e.data and e.data.is_elite and not e.data.is_boss:
				_elites += 1)
	super(m, bot, zh, tally, tap, miss, r)


func _on_chosen(u: UpgradeDef, major: bool, m: Node) -> void:
	var now := _total(m)
	var steps := now - _sum
	_sum = now
	if not is_instance_valid(_boss) or _boss.health.is_dead():
		return
	_opens += 1
	_majors += int(major)
	_steps += steps
	print("[boss-card] %s seed %d t %.1f hp %d major %d steps %d %s" % [_stage, _game_seed, m.state.elapsed - _t0,
		roundi(100.0 * _boss.health.current / maxf(_boss.health.max, 1.0)), int(major), steps, u.id])


func _total(m: Node) -> int:
	var n := 0
	for k in m.progress.stacks:
		n += int(m.progress.stacks[k])
	return n
