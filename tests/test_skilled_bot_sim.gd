extends GdUnitTestSuite
## '잘하는 봇' 보고 (시험판 10 사용자 "광개토·세종은 우두머리 무력화가 너무 세, 니네 봇은 왜 죽어?", 2026-12-01).
## 영웅 넷 × 자기 전장 한 판 전체 (물결 → 중간 → 우두머리, 무대 장치 켬), 씨앗 셋, 피하는 봇 (예고 다 봄):
##   A 예전 봇, 성장 없음 = 첫 판 하한 보고 (처음 하는 사람: 경지·패 없이 한 판). 2026-12-02부터 기본 봇은 C
##   B 지금 봇 + 판 안 성장 (경지·패, 패는 무작위 첫 장)
##   C 잘하는 봇 + 판 안 성장 (SimSkilled: 반격·내닫아 치기·패 고르기)
## 보고만 (단언 없음): [skilled-bot] 줄 — 이김, 판·물결·우두머리 시간, 경지, 받은 피해, 잡몹 묶인 몫(disabled),
## 잡몹이 끝까지 친 몫(strikes/starts), 우두머리 무력화 몫(boss_stun), 반격·기 모으기 수, 고른 패.
## 무겁다: 영웅마다 9판. HH_ONLY_HERO=<영웅 id>면 그 영웅만.

const STAGE_OF := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433",
	"shin_saimdang": "chochungdo"}
const SEEDS := [11, 23, 37]
const MODES := [["A 지금·성장없음", false, false], ["B 지금+성장", false, true], ["C 잘함+성장", true, true]]
static var ONLY: String = OS.get_environment("HH_ONLY_HERO")


func after_test() -> void:
	SimSkilled.on = SimSkilled.default_on()  # 기본 봇으로 되돌림 (다음 시험이 예전 봇으로 돌지 않게)
	BossSim.reset_globals()


func _run(hero: String, s: int, skilled: bool, grow: bool) -> Dictionary:
	SimSkilled.on = skilled
	var st := ResourceLoader.load("res://data/stages/%s.tres" % STAGE_OF[hero], "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var sim := RunSim.new(self)
	sim.use_hazards = true
	await sim.setup_run(st, s, [], grow)
	SimSkilled.count(sim.caster)
	var r := sim.run_full(0.0)
	sim.free_all()
	return r


func _report(hero: String) -> void:
	if ONLY != "" and ONLY != hero:
		return
	for m in MODES:
		var sum := {"won": 0, "total": 0.0, "boss": 0.0, "dis": 0.0, "hit": 0.0, "stun": 0.0, "ctr": 0, "lvl": 0, "dmg": 0}
		for s in SEEDS:
			var r: Dictionary = await _run(hero, s, m[1], m[2])
			var hit := float(r["strikes_per_s"]) / maxf(float(r["starts_per_s"]), 0.0001)
			print("[skilled-bot] %s %s seed %d: %s total %.1fs (waves %.1f, boss %.1f), level %d, damage %d, trash disabled %.0f%%, trash strike %.0f%%, boss stun %.0f%% (%d times, cut %d), counters %d, charges %d, picks %s" % [
				hero, m[0], s, "WIN" if r["won"] else ("LOSE in " + String(r["died_in"]) if r["lost"] else "TIMEOUT"),
				r["total"], r["wave_time"], r["boss_time"], r["level"], r["damage"], float(r["disabled"]) * 100.0, hit * 100.0,
				float(r.get("boss_stun", 0.0)) * 100.0, r.get("boss_stun_count", 0), r.get("boss_cut_count", 0), r.get("counters", 0), r.get("charges", 0), ", ".join(r["picks"])])
			sum["won"] += 1 if r["won"] else 0
			sum["total"] += float(r["total"]) / SEEDS.size()
			sum["boss"] += float(r["boss_time"]) / SEEDS.size()
			sum["dis"] += float(r["disabled"]) * 100.0 / SEEDS.size()
			sum["hit"] += hit * 100.0 / SEEDS.size()
			sum["stun"] += float(r.get("boss_stun", 0.0)) * 100.0 / SEEDS.size()
			sum["ctr"] += int(r.get("counters", 0))
			sum["lvl"] += int(r["level"])
			sum["dmg"] += int(r["damage"])
		print("[skilled-bot] %s %s mean: win %d/%d, total %.1fs, boss %.1fs, level %.1f, damage %.0f, trash disabled %.0f%%, trash strike %.0f%%, boss stun %.0f%%, counters %.1f" % [
			hero, m[0], sum["won"], SEEDS.size(), sum["total"], sum["boss"], float(sum["lvl"]) / SEEDS.size(),
			float(sum["dmg"]) / SEEDS.size(), sum["dis"], sum["hit"], sum["stun"], float(sum["ctr"]) / SEEDS.size()])


func test_yi_sun_sin(timeout := 1800000) -> void:
	await _report("yi_sun_sin")


func test_gwanggaeto(timeout := 1800000) -> void:
	await _report("gwanggaeto")


func test_sejong(timeout := 1800000) -> void:
	await _report("sejong")


func test_shin_saimdang(timeout := 1800000) -> void:
	await _report("shin_saimdang")
