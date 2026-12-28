extends GdUnitTestSuite
## 짝 실행기 (tools/sim/ap/pair_run.gd): 두 가지의 것을 합친 뒤에도 갈래와 도구가 그대로인지.

const PairRun := preload("res://tools/sim/ap/pair_run.gd")


func test_arms_and_tools() -> void:
	for a: String in ["base", "again", "focus", "mix", "arrow", "two", "ally", "noally"]:
		assert_bool(PairRun.ARMS.has(a)).is_true()
	assert_str(PairRun.tool_for("", "myeongnyang_1597-")).is_equal("game_autopilot.gd")
	assert_str(PairRun.tool_for("", "survival_field-sejong")).is_equal("surv_sim.gd")
	assert_str(PairRun.tool_for("hunt", "hunt-sejong")).is_equal("ap/hunt_run.gd")
	for t: String in PairRun.SCRIPTS.values():
		assert_bool(FileAccess.file_exists("res://tools/sim/" + t)).is_true()


func test_version_22_turns_its_parts_on_and_a_written_value_wins() -> void:
	assert_str(BotVersion.pick("", "HH_BOT_ARROW", true)).is_equal("1")
	assert_str(BotVersion.pick("", "HH_BOT_TARGET", true)).is_equal("mix")
	assert_str(BotVersion.pick("", "HH_BOT_TWO", true)).is_equal("1")
	assert_str(BotVersion.pick("0", "HH_BOT_ARROW", true)).is_equal("0")
	assert_str(BotVersion.pick("", "HH_BOT_ARROW", false)).is_equal("")
	assert_str(BotVersion.pick("", "HH_BOT_ALLY", true)).is_equal("")  # 부르기는 봇 22에서도 꺼 둔다


func test_cells() -> void:
	assert_array(Array(PairRun.cells_of("", "tsushima_1419", ""))).is_equal(["tsushima_1419-"])
	assert_array(Array(PairRun.cells_of("", "tsushima_1419", "sejong-yi_sun_sin"))).is_equal(["tsushima_1419-sejong", "tsushima_1419-yi_sun_sin"])
	assert_array(Array(PairRun.cells_of("a-b.c-", "x", "y"))).is_equal(["a-b", "c-"])


func test_people_go_round_by_seed() -> void:
	assert_str(PairRun.hand_for("v20", 11, 11, 3)).is_equal("v20persona0")
	assert_str(PairRun.hand_for("v20", 32, 11, 3)).is_equal("v20persona1")


## 자리를 돌려도 한 칸 안에서는 여덟 사람이 같은 판 수, 칸이 다르면 같은 씨앗을 다른 사람이 한다. 비우면 옛 자리 그대로.
func test_seats_turn_by_cell() -> void:
	assert_int(PairRun.turn_of("hansan_1592-", false)).is_equal(0)
	var turns := {}
	for cell: String in ["hansan_1592-", "myeongnyang_1597-", "manchuria_395-", "tsushima_1419-", "chochungdo-"]:
		var turn := PairRun.turn_of(cell, true)
		turns[turn] = true
		var seen := {}
		for k in 24:
			var who := PairRun.hand_for("v20", 11 + 7 * (k + 3 * turn), 11, 3)
			seen[who] = int(seen.get(who, 0)) + 1
		assert_int(seen.size()).is_equal(8)
		assert_array(seen.values()).contains_exactly([3, 3, 3, 3, 3, 3, 3, 3])
	assert_int(turns.size()).is_greater(2)


## 끝없는 싸움의 기술별 피해 (surv_dmg.gd): 호출 차례에서 가장 안쪽 영웅 기술 파일이 임자다.
func test_survival_damage_belongs_to_the_innermost_hero_file() -> void:
	var w: Callable = load("res://tools/sim/surv_dmg.gd").where
	var f := func(names: Array) -> Array: return names.map(func(n: String) -> Dictionary: return {"source": "res://scripts/" + n})
	assert_str(w.call(f.call(["skills/skill_context.gd", "heroes/sejong/star_rain_fx.gd", "heroes/sejong/constellation_skill.gd"]))).is_equal("star_rain_fx.gd")
	assert_str(w.call(f.call(["combat/projectile.gd", "combat/x.gd"]))).is_equal("projectile.gd")
	assert_str(w.call(f.call(["combat/friendly_fire.gd"]))).is_equal("friendly_fire.gd")
	assert_str(w.call([])).is_equal("none")
