extends "res://tools/sim/ap/stages_run.gd"
## 대장이 공격 없이 멍하니 있는 틈·같은 공격 연달아 (BossIdleLog)를 진짜 판에서 (12-25). 환경은 stages_run과 같다:
## seed_shards=12, hh_env HH_AP_STAGES=mukpodo_garden.four_garrisons_1443,HH_AP_RUSH=1,HH_BOT_LIST=v13persona0.v13persona7.v13persona14,
##   HH_AP_SEED_BASE=11,HH_AP_SEED_N=12,HH_AP_MISS=0,HH_AP_PORTRAIT=1,HH_FIXED_FPS=240.

var _idle := BossIdleLog.new()


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_idle = BossIdleLog.new()
	_idle.label = "%s/%s seed %d" % [st.id, hero_path.get_file().get_basename(), s]
	var r: Dictionary = await super(st, hero_path, s, miss)
	for l in _idle.lines:
		print(l)
	print(_idle.total() + " " + str(r.get("result", "?")))
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if paused or not m.state.is_playing() or m.is_choosing():
		return
	for e: Enemy in bot.enemies():
		if e.data and e.data.is_boss and e.attack:
			_idle.tick(e, bot.player, 1.0 / 60.0)
			return
