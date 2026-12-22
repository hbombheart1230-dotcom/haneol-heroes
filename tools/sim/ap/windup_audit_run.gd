extends "res://tools/sim/ap/frenzy_tempo_run.gd"
## 광폭 박자 + 예고 뜯어보기 (12-22): frenzy_tempo_run 그대로에 판마다 [windup-audit] 한 줄 (WindupAudit, 읽기만).

var _wa := WindupAudit.new()


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_wa = WindupAudit.new()
	var r: Dictionary = await super(st, hero_path, s, miss)
	print(_wa.line(String(st.id), s))
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if not paused and m.state.is_playing() and not m.is_choosing() and _ft.boss:
		_wa.tick(_ft.boss, 1.0 / 60.0)
