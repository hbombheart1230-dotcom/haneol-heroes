extends GdUnitTestSuite
## 대장 빈 시간 표 (메인 12-14, 보고용 — HH_BOSS_IDLE=1일 때만 돈다, 수치를 바꾸지 않음): 대장 12 × 영웅(기본 순신) × 씨앗, 보통, 세로 화면(sim_world 기본).
## 영웅은 그 대장 전장 물결을 성장과 함께 거친 사본 (GrownHeroes, test_boss_balance_sim과 같은 길), 피하기 봇 (HH_HUMAN=1이면 사람 닮은 봇).
## 판마다 [boss-idle] (BossIdleTally)·[boss-moves] (BossMoveTally) 줄에 씨앗을 붙여 찍는다 (ci_seeds merge가 씨앗으로 모은다).
## HH_SEEDS=111_123 (또는 111,123 — 씨앗 나눔) 목록. 숫자 하나가 36 이하면 그만큼 (11, 23, 35 …), 37 이상이면 그 씨앗 하나. HH_IDLE_BOSSES=waki_kurushima 처럼 대장만.

const BAL := preload("res://tests/test_boss_balance_sim.gd")
## 대장 열쇠 → [적 데이터, 전장].
const BOSSES := {
	"waki": ["waegun_commander", "hansan_1592"],
	"kurushima": ["myeongnyang_kurushima", "myeongnyang_1597"],
	"shimazu": ["noryang_shimazu", "noryang_1598"],
	"soda": ["tsushima_pirate_chief", "tsushima_1419"],
	"garohan": ["boss_general", "manchuria_395"],
	"galdahap": ["jurchen_chieftain", "gyeongbokgung_1433"],
	"murongxi": ["yodong_murongxi", "yodong_402"],
	"imanju": ["four_garrisons_chief", "four_garrisons_1443"],
	"oshiwake": ["silla_relief_chief", "silla_relief_400"],
	"oidang": ["cc_frog", "chochungdo"],
	"jukrim": ["chochungdo2_mantis", "chochungdo2_garden"],
	"mukpo": ["mukpodo_squirrel", "mukpodo_garden"],
}


func after_test() -> void:
	BossSim.reset_globals()


static func seeds_from(v: String) -> Array:
	if v == "":
		return [11]
	var parts := v.replace(",", "_").split("_", false)
	if parts.size() == 1 and int(parts[0]) <= 36:  # 개수 (씨앗 나눔이 한 작업에 씨앗 하나를 넣으면 37 이상이라야 씨앗으로 읽는다)
		var out := []
		for i in maxi(int(parts[0]), 1):
			out.append(11 + i * 12)
		return out
	return Array(parts).map(func(x: String) -> int: return int(x))


static func moves_text(moves: Dictionary) -> String:
	var parts: Array[String] = []
	var keys := moves.keys()
	keys.sort()
	for k: String in keys:
		var r: Array = moves[k]
		parts.append("name=%s starts=%d hits=%d chained=%d blows=%d" % [k, r[0], r[1], r[2], r[3]])
	return " | ".join(parts)


func _run(boss_file: String, stage: String, hero: String, s: int) -> Dictionary:
	var c: Array = BAL.HEROES[hero]
	var grown: Array = await GrownHeroes.take(self, hero, s, GrownHeroes.At.BOSS, stage)
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/%s.tres" % hero, c[0], c[1])
	sim.hero_override = grown[0]
	sim.start_hp_ratio = grown[2]
	sim.on_stage(stage, grown[0])
	await sim.setup(BAL.boss_for("res://data/enemies/%s.tres" % boss_file, grown[0]), s)
	var r := sim.run(BossSim.Bot.DODGE, 200.0)
	sim.free_all()
	return r


func test_boss_idle_table() -> void:
	if OS.get_environment("HH_BOSS_IDLE") != "1":
		assert_bool(true).is_true()
		return
	var hero := OS.get_environment("HH_ONLY_HERO") if OS.get_environment("HH_ONLY_HERO") != "" else "yi_sun_sin"
	var pick := OS.get_environment("HH_IDLE_BOSSES").split("_", false)
	var n := 0
	for s: int in seeds_from(OS.get_environment("HH_SEEDS")):
		for key: String in BOSSES:
			if not pick.is_empty() and not pick.has(key):
				continue
			var b: Array = BOSSES[key]
			var r: Dictionary = await _run(b[0], b[1], hero, s)
			var res := "WIN" if r["won"] else ("LOSE" if r["lost"] else "TIMEOUT")
			print("[boss-idle] %s %s seed %d: %s time=%.1f %s" % [hero, key, s, res, r["time"], r.get("idle_fields", "")])
			print("[boss-moves] %s %s seed %d: %s" % [hero, key, s, moves_text(r.get("moves", {}))])
			GrownHeroes._cache.clear()  # 사본이 쌓이지 않게 (전장·씨앗마다 하나)
			n += 1
	assert_int(n).is_greater(0)
