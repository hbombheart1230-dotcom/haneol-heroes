extends "res://tools/sim/game_autopilot.gd"
## 방패 무리 전/후 (12-29): 환경은 game_autopilot 그대로. 판마다 [hide] 줄 (HideTally).

var _hide: HideTally
var _wall: WallTally


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_hide = HideTally.new()
	_wall = WallTally.new()
	var r: Dictionary = await super(st, hero_path, s, miss)
	print(_hide.line("%s seed %d" % [_stage, s]))
	print(_wall.line("%s/%s seed %d" % [_stage, hero_path.get_file().get_basename(), s]))
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	_hide.tick(self, bot.player)
	_wall.tick(bot.player)
	super(m, bot, zh, tally, tap, miss, r)
