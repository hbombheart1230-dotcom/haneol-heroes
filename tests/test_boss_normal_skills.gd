extends GdUnitTestSuite
## 우두머리 보통 고정 기술 (0.4.3, 사용자 결정): 한산 갈고리 걸기(당기기→베기), 만주 밀쳐내기(광개토 근접 떨어뜨리기→화살),
## 경복궁 갈고리 창 당기기(세종 거리 두기 당겨오기→내려찍기), 초충도 끈끈이 침(느리게 장판).
## 1단계(바탕)엔 홑 기술, 3단계엔 이어치기 붙은 것(_combo, 0.4.4 "보통 후반 영리하게": 장치 뒤 따라치기), 2단계엔 _combo가 있으면 그것.
## 박자 규칙은 test_boss_rhythm. 제어 규칙(예고 ≥0.8초, 당기기 ≤260px)을 지킨다.

const BOSSES := {
	"waegun_commander": "Boss_hook",
	"boss_general": "Gu_shove",
	"jurchen_chieftain": "Ju_hook",
	"cc_frog": "Fr_spit",
}


func _find(list: Array, id: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.resource_scene_unique_id == id:
			return a
	return null


func test_each_boss_has_its_fixed_skill_in_every_phase() -> void:
	for boss: String in BOSSES:
		var d := load("res://data/enemies/%s.tres" % boss) as EnemyData
		var id: String = BOSSES[boss]
		assert_object(_find(d.patterns, id)).override_failure_message(boss).is_not_null()
		var combo := id + "_combo" if _find((d.phases[0] as BossPhaseData).patterns, id + "_combo") else id
		assert_object(_find((d.phases[0] as BossPhaseData).patterns, combo)).override_failure_message("%s 2단계" % boss).is_not_null()
		var late := _find((d.phases[1] as BossPhaseData).patterns, id + "_combo")
		assert_object(late).override_failure_message("%s 3단계 장치 뒤 따라치기" % boss).is_not_null()
		assert_object(late.follow_up).override_failure_message(boss).is_not_null()
		assert_int(int(late.follow_up.kind)).is_not_equal(int(late.kind))  # 장치 → 다른 꼴 (다시 겨눔 = 피한 자리로)


func test_skill_shapes_follow_the_control_rules() -> void:
	var hook := _find((load("res://data/enemies/waegun_commander.tres") as EnemyData).patterns, "Boss_hook")
	var shove := _find((load("res://data/enemies/boss_general.tres") as EnemyData).patterns, "Gu_shove")
	var spear := _find((load("res://data/enemies/jurchen_chieftain.tres") as EnemyData).patterns, "Ju_hook")
	var spit := _find((load("res://data/enemies/cc_frog.tres") as EnemyData).patterns, "Fr_spit")
	for a: EnemyAttackData in [hook, spear]:
		assert_int(a.kind).is_equal(EnemyAttackData.Kind.PULL)
		assert_float(a.pull_distance).is_between(1.0, 260.0)
		assert_object(a.follow_up).is_null()  # 1단계 홑공격
	for b: String in ["waegun_commander", "boss_general", "jurchen_chieftain"]:
		var d := load("res://data/enemies/%s.tres" % b) as EnemyData
		var c := _find((d.phases[0] as BossPhaseData).patterns, String(BOSSES[b]) + "_combo")
		assert_object(c.follow_up).override_failure_message(b).is_not_null()  # 2단계: 당기기·밀치기 → 이어치기
	assert_int(shove.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(shove.push_distance).is_greater(0.0)
	assert_object(spit.patch).is_not_null()
	assert_float(spit.patch.slow_mult).is_less(1.0)
	for a: EnemyAttackData in [hook, shove, spear, spit]:
		assert_float(a.windup).is_greater_equal(0.8)
