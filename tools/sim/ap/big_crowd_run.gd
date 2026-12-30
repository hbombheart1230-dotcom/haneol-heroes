extends "res://tools/sim/game_autopilot.gd"
## 큰 몸 뭉침·예고 겹침 재기 (BigCrowdTally): 환경은 game_autopilot 그대로 (HH_AP_STAGE, HH_AP_DIFFICULTY …).
## 짝 재기: 같은 SHA에서 HH_BIG_TURN=0이면 '전' (큰 몸·졸병 차례 끔, 12-28 전 규칙 그대로). 표: tools/sim/big_crowd_table.py.
## 한 작업에 여러 전장·난이도: HH_BIG_STAGES (빈 칸 = 아래 다섯), HH_BIG_DIFFS (빈 칸 = normal-hard), - 로 잇는다. 씨앗은 HH_AP_SEED_BASE·N.
## 예: hh_env = HH_BOT_LIST=v20panel,HH_BOT_PER=1,HH_AP_SEED_BASE=11,HH_AP_SEED_N=8,HH_AP_MISS=0,HH_AP_PORTRAIT=1,HH_AP_LEARNED=1,HH_FIXED_FPS=240 · seed_shards=8

const STAGES := ["hansan_1592", "noryang_1598", "manchuria_395", "myeongnyang_1597", "tsushima_1419"]

var _big: BigCrowdTally
var _cover: BossCoverTally  # 대장이 있는 동안 덮인 까닭
var _pairs: TellPairTally  # 바닥 예고끼리 겹친 시간을 짝마다 (12-30)
var _wall: WallTally  # 방패 벽이 다가오는 빠르기 (12-30)
var _line: ShieldLineTally  # 방패 벽이 줄로 보이나 (12-30)
var _diff := "normal"


func plan() -> Dictionary:
	var d := _env_plan()
	d["difficulty"] = _diff
	return d


func _run() -> void:
	SimDodge.LEARNED = bool(plan().get("learned", false))
	var stages := _names("HH_BIG_STAGES", STAGES)
	var seeds: Array = plan().get("seeds", [11])
	for diff: String in _names("HH_BIG_DIFFS", ["normal", "hard"]):
		for stage: String in stages:
			_diff = diff
			_stage = stage
			var st := load("res://data/stages/%s.tres" % stage) as StageTheme
			await _hero_runs(st, StageSim.hero_of(st, ""), seeds, _list("HH_AP_MISS", [0.0]))
	print("[vs-game] done")
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _names(env: String, fallback: Array) -> Array:
	var v := OS.get_environment(env)
	return fallback if v == "" else Array(v.split("-", false))


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_big = null
	_cover = null
	_pairs = null
	_wall = WallTally.new()
	_line = ShieldLineTally.new()
	var r: Dictionary = await super(st, hero_path, s, miss)
	if _cover:
		_cover.finish("%s/%s/%s %s" % [_stage, hero_path.get_file().get_basename(), plan().get("difficulty", "normal"), r["result"]], s)
	print(_wall.pace_line("%s/%s seed %d" % [_stage, _diff, s]))
	if _pairs:
		_pairs.finish("%s/%s/%s %s" % [_stage, hero_path.get_file().get_basename(), plan().get("difficulty", "normal"), r["result"]], s)
	print(_line.line_text("%s/%s seed %d" % [_stage, _diff, s]))
	if _big:
		_big.finish("%s/%s/%s %s" % [_stage, hero_path.get_file().get_basename(), plan().get("difficulty", "normal"), r["result"]], s)
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _big == null:
		_big = BigCrowdTally.begin(self, bot.player)
		_cover = BossCoverTally.begin(self, bot.player)
		_pairs = TellPairTally.begin(self, bot.player, _big)
	_wall.tick(bot.player)
	_line.tick(self)
	super(m, bot, zh, tally, tap, miss, r)
