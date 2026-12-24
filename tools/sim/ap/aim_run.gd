extends "res://tools/sim/game_autopilot.gd"
## 평타가 빈 데를 치나 재기 (12-23 세종, AimTally): HH_AIM_STAGES (- 로 여럿), HH_AIM_MASH=1 이면 적이 멀어도 계속 탭하는 손.
## HH_AIM_KEEP_OFF=1 = 붙잡기 끔 (AimKeepData.on, 짝 측정 '전'), both = 한 실행에서 켬·끔 둘 다.
## 세로는 HH_AP_PORTRAIT=1 (덮개 화면), 없으면 정사각 (펼친 화면과 비슷). 영웅 HH_AP_HERO, 씨앗 HH_AP_SEEDS·HH_AP_SEED_BASE.

var _aim := AimTally.new()
var _mash := OS.get_environment("HH_AIM_MASH") == "1"
var _mash_t := 0.0
var _hooked := false


func _initialize() -> void:
	AimKeepData.get_default().on = OS.get_environment("HH_AIM_KEEP_OFF") != "1"
	if OS.get_environment("HH_AIM_CLOSE") != "" and "close_px" in AimKeepData.get_default():  # 코앞 적은 등 뒤여도 먼저 (px, 0 = 끔)
		AimKeepData.get_default().set("close_px", float(OS.get_environment("HH_AIM_CLOSE")))
	super()


func _hero_runs(_st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	for s in OS.get_environment("HH_AIM_STAGES").split("-", false):
		_stage = s
		for on: bool in ([true, false] if OS.get_environment("HH_AIM_KEEP_OFF") == "both" else [AimKeepData.get_default().on]):
			AimKeepData.get_default().on = on
			await super(load("res://data/stages/%s.tres" % s) as StageTheme, hero, seeds, misses)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_aim = AimTally.new()
	_hooked = false
	var r: Dictionary = await super(st, hero_path, s, miss)
	print("[aim-tally] %s/%s keep %d secs %s mash %d seed %d %s %s" % [_stage, hero_path.get_file().get_basename(), int(AimKeepData.get_default().on), r.get("total", 0.0), int(_mash), s, r["result"], _aim.line()])
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if not _hooked:
		_hooked = true
		_aim.start(bot.player)
	super(m, bot, zh, tally, tap, miss, r)
	if not _mash or paused or not m.state.is_playing() or m.is_choosing():
		return
	_mash_t -= 1.0 / 60.0
	if _mash_t <= 0.0 and tap[0] <= 0.0 and not bot.player.is_dashing():
		_mash_t = BossSim.TAP_GAP
		bot.caster.combo_tap()
