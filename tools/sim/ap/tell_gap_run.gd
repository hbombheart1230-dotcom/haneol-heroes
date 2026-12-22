extends "res://tools/sim/game_autopilot.gd"
## 겹친 예고 재기 (12-22 시마즈 시안): 대장 바로(HH_AP_RUSH=1) 판을 봇이 치르는 동안 TellGap 한 줄씩 [tell-gap].
## 씨앗·놓침은 HH_AP_SEEDS·HH_AP_MISS (조각은 HH_AP_SEED_BASE).

var _gap := TellGap.new()


func plan() -> Dictionary:
	var d := _env_plan()
	d["stage"] = "noryang_1598"
	d["hero"] = "yi_sun_sin"
	d["portrait"] = true
	return d


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_gap = TellGap.new()
	var r: Dictionary = await super(st, hero_path, s, miss)
	print(_gap.line("seed %d miss %d" % [s, roundi(miss * 100.0)]))
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if not paused and m.state.is_playing() and not m.is_choosing():
		_gap.tick(bot.enemies(), bot.player, 1.0 / 60.0)
