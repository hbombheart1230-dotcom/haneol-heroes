extends "res://tools/sim/game_autopilot.gd"
## 영웅 제어 B1 '큰 한 방 밀림' 난이도 짝 (사용자 12-08 고름, 메인: 보통 36씨앗 짝으로 띠 안인지). 측정 전용, 게임 코드는 그대로.
## 같은 씨앗·같은 러너에서 밀림 값만 바꿔 판을 돈다 (씨앗마다 값 차례대로). 값은 HeroCcFeelData 자원에 바로 (헤드리스는 스위치가 안 돎).
## B0(보이게)는 그림·소리만이고 시뮬 판엔 PlayerGroundFx가 없어 재지 않는다.
##   HH_BIG_PUSH=0_120 (기본). 나머지 env는 game_autopilot 그대로.
## 줄 (판마다, 영웅 칸에 @p<px>):
##   [vs-game] <전장>/<영웅>@p120 miss ... (VsTally.line 그대로 → miss50)
##   [push] <전장>/<영웅>@p120 miss <m>% seed <s>: result <r> pushes <밀림 걸린 수> push_s <밀린 초>

var _pushes := 0
var _push_ticks := 0
var _was := false


func _initialize() -> void:
	physics_frame.connect(_push_tick)
	super._initialize()


func _push_tick() -> void:
	var m: Node = current_scene
	if m == null or not ("player" in m) or m.player == null or not is_instance_valid(m.player):
		return
	var g: CcGuard = (m.player as Player).cc_guard
	var on: bool = g.pulling() and g._pull_breakable
	if on:
		_push_ticks += 1
		if not _was:
			_pushes += 1
	_was = on


func _values() -> Array:
	var e := OS.get_environment("HH_BIG_PUSH")
	if e == "":
		return [0.0, 120.0]
	var out := []
	for v in e.split("_", false):
		out.append(float(v))
	return out


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var base := "%s/%s" % [_stage, hero.get_file().get_basename()]
	print("[vs-game] start stage %s hero %s pushes %s seeds %s miss %s difficulty %s" % [_stage, hero.get_file(), str(_values()), str(seeds),
		str(misses), plan().get("difficulty", "normal")])
	var c := HeroCcFeelData.get_default()
	for m in misses:
		for s in seeds:
			for v in _values():
				c.big_push_px = float(v)
				var lab := "%s@p%d" % [base, roundi(float(v))]
				_pushes = 0
				_push_ticks = 0
				_was = false
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r))
				print("[push] %s miss %d%% seed %d: result %s pushes %d push_s %.2f" % [lab, roundi(float(m) * 100.0), int(s),
					str(r.get("result", "?")), _pushes, _push_ticks / 60.0])
