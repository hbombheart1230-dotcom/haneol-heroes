extends GdUnitTestSuite
## 0.5 뼈대 8곳의 무대 장치 (재사용만): 장치를 켠 물결 시뮬에서 장치가 뜨고 (구역 첫 판에 노드가 있고)
## 띠는 예고 뒤 실제로 내리치며(hz_strikes) 불은 예고 뒤 붙는다(fire_ignited). 엄폐·풀 숨기는 뜨기만 본다 (맞은 수는 적 움직임에 달림).
## 결과는 로그의 [v05-hazard] 줄.

const KINDS := {"myeongnyang_1597": "lane", "noryang_1598": "fire", "yodong_402": "cover", "silla_relief_400": "grass",
	"tsushima_1419": "fire", "four_garrisons_1443": "cover", "chochungdo2_garden": "grass", "mukpodo_garden": "grass"}


func after_test() -> void:
	BossSim.reset_globals()


func test_zone_hazard_files_exist_and_sit_inside_each_zone() -> void:
	for id in KINDS:
		var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_REUSE) as StageTheme
		assert_int(st.hazards.size()).override_failure_message("무대 장치 없음: " + id).is_greater_equal(1)  # 첫 칸이 자리 장치, 뒤는 전장 사건·화약통 (12-08)
		for z in st.zones.slice(1):
			assert_int(z.hazards.size()).override_failure_message("구역 장치 없음: " + id + " " + z.title).is_equal(st.hazards.size())
			assert_bool(z.hazards[0] != st.hazards[0]).override_failure_message("구역마다 자리가 달라야 함: " + id).is_true()


func test_hazards_show_up_and_warn_in_the_wave_sim(timeout := 1500000) -> void:
	var problems: PackedStringArray = []
	for id in KINDS:
		var st := ResourceLoader.load("res://data/stages/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
		var sim := StageSim.new(self)
		sim.contact = false
		sim.use_hazards = true
		await sim.setup_stage(st, 11)
		var present: int = sim.hazards.get_child_count() if sim.hazards else 0
		var r := sim.run_waves()
		sim.free_all()
		print("[v05-hazard] %s (%s): 장치 %d, 우두머리 %s %.1fs, 띠 내리침 %d (적 %d·영웅 %d), 불 %s, 엄폐 막음 %s, 풀 숨김 %s" % [id, KINDS[id], present,
			"나옴" if r["boss"] else "안 나옴", r["time"], r["hz_strikes"], r["hz_enemy_hits"], r["hz_hero_hits"],
			str(r.get("fire_ignited", 0)), str(r.get("cover_blocked_enemy", 0)), str(r.get("grass_hides", 0))])
		if present < 1:
			problems.append("%s: 장치가 안 뜸" % id)
		if not r["boss"]:
			problems.append("%s: 장치를 켜면 우두머리까지 못 감" % id)
		if KINDS[id] == "lane" and r["hz_strikes"] < 1:
			problems.append("%s: 물살 띠가 한 번도 안 내리침" % id)
		if KINDS[id] == "fire" and int(r.get("fire_ignited", 0)) < 1:
			problems.append("%s: 불이 한 번도 안 붙음" % id)
	assert_str("\n".join(problems)).override_failure_message("장치 문제:\n" + "\n".join(problems)).is_empty()
