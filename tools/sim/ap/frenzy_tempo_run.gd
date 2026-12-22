extends "res://tools/sim/game_autopilot.gd"
## 광폭 전/뒤 박자 재기 (12-22 메인): 진짜 게임 판 자동 조작(game_autopilot, 판단 = StageSim 기계 봇)으로 우두머리 열둘을
## 차례로 (HH_FT_STAGES=a_b로 줄일 수 있음, 기본 전부), 판마다 FrenzyTempo 한 줄 [frenzy-tempo].
## 대장 바로(HH_AP_RUSH=1, 물결 없이 같은 우두머리 코드)를 권함. 씨앗은 HH_AP_SEEDS·HH_AP_SEED_BASE, 놓침은 HH_AP_MISS.
## 처음에 [frenzy-tempo-setup] 한 줄: 광폭 전/뒤 빠르기 단계, 광폭 뽑기 문턱 후보·채우기.

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "silla_relief_400",
	"tsushima_1419", "mukpodo_garden", "noryang_1598", "yodong_402", "four_garrisons_1443", "chochungdo2_garden"]

var _ft := FrenzyTempo.new()
var _start_hp := ""


func plan() -> Dictionary:
	var d := _env_plan()
	d["portrait"] = true
	if not d.has("seeds"):
		d["seeds"] = [11]
	d["miss"] = _list("HH_AP_MISS", [0.0])
	return d


func _run() -> void:
	var pre := BossSpeed.chosen()
	var post := BossSpeed.chosen_after()
	var roll := FrenzyRoll.data()
	print("[frenzy-tempo-setup] pre %s post %s roll_on %s starts %s refill_to %s rush %s miss %s learned %s" % [
		pre.id if pre else "-", post.id if post else "-", roll.on if roll else false, str(roll.starts) if roll else "-",
		str(roll.refill_to) if roll else "-", OS.get_environment("HH_AP_RUSH"), str(plan()["miss"]), SimDodge.LEARNED])
	var only := OS.get_environment("HH_FT_STAGES")
	var list: Array = STAGES if only == "" else Array(only.split("_", false)).map(func(x: String) -> String: return STAGES[int(x)])
	for sid: String in list:
		_stage = sid
		var st := load("res://data/stages/%s.tres" % sid) as StageTheme
		await _hero_runs(st, StageSim.hero_of(st, ""), plan()["seeds"], plan()["miss"])
	print("[vs-game] done")
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_ft = FrenzyTempo.new()
	_start_hp = ""
	var r: Dictionary = await super(st, hero_path, s, miss)
	print(_ft.line(String(st.id), hero_path.get_file().get_basename(), s, str(r.get("result", "?")), _start_hp))
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if not paused and m.state.is_playing() and not m.is_choosing():
		var had := _ft.boss != null
		_ft.tick(bot.enemies(), bot.player, 1.0 / 60.0)
		if not had and _ft.boss != null and bot.player:
			_start_hp = "%d/%d" % [bot.player.health.current, bot.player.health.max]
