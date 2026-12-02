extends GdUnitTestSuite
## 탐침 (probe/lv-tune만, 합치지 않음 — 메인 2026-12-03): 간판 기술 난이도판(BossLevels)이 우두머리 싸움만 놓고 보통 대비 튀지 않는지.
## 같은 성장 영웅·같은 씨앗·우두머리 시작 체력 가득(1.0)으로 보통·어려움(판 있음/없음)·지옥(판 있음/없음)을 잰다.
## HH_LV_BOSS=hansan|manchuria|gyeongbok|chochung, HH_LV_SEEDS=개수(기본 8), HH_LV_MISS=놓침(기본 0.3).
## 줄: [lv-boss] <우두머리> <설정> seed <n>: WIN|LOSE <초>s, damage <받은 피해>, by <까닭>

const BAL := preload("res://tests/test_boss_balance_sim.gd")
const OWNER := {"hansan": "yi_sun_sin", "manchuria": "gwanggaeto", "gyeongbok": "sejong", "chochung": "shin_saimdang"}
const CONFIGS := [["normal", 0, false], ["hard", 1, false], ["hard_nolv", 1, true], ["hell", 2, false], ["hell_nolv", 2, true]]


func test_levels_against_normal() -> void:
	var boss := OS.get_environment("HH_LV_BOSS")
	if boss == "":
		return
	var n := int(OS.get_environment("HH_LV_SEEDS")) if OS.get_environment("HH_LV_SEEDS") != "" else 8
	var miss := float(OS.get_environment("HH_LV_MISS")) if OS.get_environment("HH_LV_MISS") != "" else 0.3
	var hero: String = OWNER[boss]
	var old_size := get_tree().root.size
	get_tree().root.size = Vector2i(720, 1280)  # 세로 폰
	for i in n:
		var sd := 3001 + i * 7
		var grown: Array = await GrownHeroes.take(self, hero, sd, GrownHeroes.At.BOSS, BAL.BOSS_STAGE[boss])
		for c: Array in CONFIGS:
			OS.set_environment("HH_NO_LEVELS", "1" if c[2] else "0")
			var sim := BossSim.new(self)
			var hc: Array = BAL.HEROES[hero]
			sim.use_hero("res://data/heroes/%s.tres" % hero, hc[0], hc[1])
			sim.hero_override = grown[0]
			sim.start_hp_ratio = 1.0  # 같은 시작 체력
			sim.level = c[1]
			sim.on_stage(BAL.BOSS_STAGE[boss], grown[0])
			await sim.setup(BAL.boss_for(BAL.BOSSES[boss], grown[0], 0), sd)
			sim.miss_rate = miss
			var r := sim.run(BossSim.Bot.DODGE, 200.0)
			print("[lv-boss] %s %s seed %d: %s %.1fs, damage %d, by %s" % [boss, c[0], sd, "WIN" if r["won"] else "LOSE", r["time"], r["damage"], str(r.get("by"))])
			sim.free_all()
			BossSim.reset_globals()
	OS.set_environment("HH_NO_LEVELS", "0")
	get_tree().root.size = old_size
