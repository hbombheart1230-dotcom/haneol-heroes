extends GdUnitTestSuite
## 승급 재사용 (사용자 12-08 "1장 중간이 2장 정예나 일반으로, 2장 우두머리가 3장 중간으로 나오게. 이름은 바꾸고"):
## 앞 장 중간 → 다음 장 물결 정예 (장치 하나, 체력 400~500), 앞 장 우두머리 → 다음 장 중간 (기술 2~3, 체력 1000~1300, 우두머리 아님).
## 새 사본이라 앞 장 적은 그대로. 이름은 칭호형 (실존 적장 이름은 다른 전장에 안 씀).

## 원래 적장의 실명이 사본에 따라가면 안 된다 (성만 같은 다른 실존 인물, 예 도도 마고하치로는 됨 — 이름 세션 12-10).
const REAL_NAMES := ["와키자카 야스하루", "구루시마 미치후사", "시마즈 요시히로", "모용희", "이만주", "도도 다카토라", "와타나베 시치에몬", "모리 다카마사"]

## [새 사본, 원래 적, 등급("elite"|"mid"), 들어갈 전장]
const ROWS := [
	["fg_forest_brave", "jurchen_elite", "elite", "four_garrisons_1443"],
	["fg_hunt_bowman", "jurchen_bow_captain", "elite", "four_garrisons_1443"],
	["fg_horn_driver", "jurchen_horn", "elite", "four_garrisons_1443"],
	["fg_driver_elite", "fg_driver", "elite", "four_garrisons_1443"],
	["fg_clan_chief", "jurchen_chieftain", "mid", "four_garrisons_1443"],
	["my_raid_warrior", "waegun_elite", "elite", "myeongnyang_1597"],
	["my_gun_leader", "waegun_gunner_captain", "elite", "myeongnyang_1597"],
	["my_ronin_elite", "myeong_ronin", "elite", "myeongnyang_1597"],
	["my_vice_admiral", "waegun_commander", "mid", "myeongnyang_1597"],
	["ny_drum_signal", "waegun_drummer", "elite", "noryang_1598"],
	["ny_fire_warrior", "myeong_inferno", "elite", "noryang_1598"],
	["ny_twin_blade", "myeong_shadow", "elite", "noryang_1598"],
	["ny_ironclad_elite", "noryang_ironclad", "elite", "noryang_1598"],
	["ny_flagship_captain", "myeongnyang_kurushima", "mid", "noryang_1598"],
	["cc2_bamboo_mantis", "cc_mantis", "elite", "chochungdo2_garden"],
	["cc2_hopper_leader", "cc_hopper_captain", "elite", "chochungdo2_garden"],
	["cc2_frog_elite", "cc2_frog", "elite", "chochungdo2_garden"],
	["cc2_old_frog", "cc_frog", "mid", "chochungdo2_garden"],
	["mk_ink_mantis", "cc2_mantis", "elite", "mukpodo_garden"],
	["mk_beetle_drummer", "cc_beetle_drummer", "elite", "mukpodo_garden"],
	["mk_squirrel_elite", "mk_squirrel", "elite", "mukpodo_garden"],
	["mk_mantis_chief", "chochungdo2_mantis", "mid", "mukpodo_garden"],
]


func _d(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _uses(stage: String, d: EnemyData) -> bool:
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	for w: WaveData in st.waves.waves:
		if w.enemies.has(d) or w.elite_group.has(d):
			return true
	return false


func test_rows() -> void:
	for r in ROWS:
		var d := _d(r[0])
		var src := _d(r[1])
		assert_object(d).override_failure_message(r[0]).is_not_null()
		assert_str(String(d.id)).is_equal(r[0])
		assert_bool(d.is_boss).override_failure_message(r[0]).is_false()
		assert_bool(d.is_elite).is_true()
		assert_str(d.display_name).is_not_equal(src.display_name if r[2] == "mid" else "_")
		for n in REAL_NAMES:
			assert_bool(d.display_name.contains(n)).override_failure_message("%s 실명 %s" % [r[0], n]).is_false()
		if r[2] == "elite":
			assert_object(d.boss_feel).override_failure_message(r[0]).is_null()
			assert_int(d.max_hp).is_between(350, 550)
			assert_int(d.patterns.filter(func(a: EnemyAttackData) -> bool: return a.kit_role != CommanderKit.Role.QUICK).size()).is_less_equal(1)  # 재주 하나 (자료가 고른 빠른 공격은 안 셈, 12-28)
		else:
			assert_object(d.boss_feel).override_failure_message(r[0]).is_not_null()
			assert_int(d.max_hp).is_between(1000, 1300)
			assert_int(d.patterns.size()).is_between(2, 3)
			assert_bool(d.phases.is_empty()).is_true()
		assert_bool(_uses(r[3], d)).override_failure_message("%s가 %s에 안 나옴" % [r[0], r[3]]).is_true()


func test_sources_untouched() -> void:
	assert_bool(_d("jurchen_chieftain").is_boss).is_true()
	assert_object(_d("jurchen_elite").boss_feel).is_not_null()


func test_four_garrisons_borrows_nothing_from_gyeongbok() -> void:
	var st := load("res://data/stages/four_garrisons_1443.tres") as StageTheme
	for w: WaveData in st.waves.waves:
		for e: EnemyData in w.enemies:
			assert_bool(String(e.id).begins_with("jurchen_")).override_failure_message(String(e.id)).is_false()
		for f: FormationData in w.formations:
			assert_bool(String(f.member.id).begins_with("jurchen_")).is_false()
		for e: EnemyData in w.elite_group:
			assert_bool(String(e.id).begins_with("jurchen_")).is_false()
