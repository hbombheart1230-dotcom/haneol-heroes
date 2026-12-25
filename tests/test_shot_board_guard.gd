extends GdUnitTestSuite
## 촬영 도구 boss_fx_board가 옛 그림을 찍을 기술을 알아보나 (12-25: 그 그림으로 점수를 매긴 일이 있었다).

const Board := preload("res://tools/shots/boss_fx_board.gd")


func _named(id: String, move: String) -> Array:
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	for a in d.patterns + d.phases[0].patterns:
		if a and a.move_name == move:
			return [a, d.attack_fx]
	return []


func test_moves_drawn_only_with_a_free_clock_are_refused() -> void:
	for row: Array in [["mukpodo_squirrel", "그림 폭 접기", "FoldPaper"], ["mukpodo_squirrel", "도토리 벼락", "AcornFall"],
			["four_garrisons_chief", "사냥 덫", "TrapSnapFx"], ["cc_frog", "혀로 삼키기", "BossDebuff"]]:
		var m := _named(row[0], row[1])
		assert_array(m).is_not_empty()
		assert_str(Board.hidden_art(m[0], m[1])).contains(row[2])


func test_plain_moves_pass() -> void:
	var m := _named("mukpodo_squirrel", "앞발 할퀴기")
	assert_str(Board.hidden_art(m[0], m[1])).is_empty()
