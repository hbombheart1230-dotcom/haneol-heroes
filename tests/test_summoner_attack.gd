extends GdUnitTestSuite
## 중간 우두머리 무리의 '부르는 쪽' 넷 (북잡이·무당·뿔나팔수·쇠똥벌레 북잡이): 부르기만 하지 않고 직접 공격 하나.
## 거리를 두고 서는 적이라 멀리서 닿는 공격 (북채·늪: 영웅 자리 원, 뿔나팔: 제 둘레 큰 원), 피해는 근접 정예보다 약하게.

const SUMMONERS := {
	"res://data/enemies/waegun_drummer.tres": EnemyAttackData.Kind.SHOCKWAVE,  # 북채 밀쳐내기 (중장 설계 12-13: 셋 싸움 막이)
	"res://data/enemies/khitan_shaman.tres": EnemyAttackData.Kind.SLAM,
	"res://data/enemies/jurchen_horn.tres": EnemyAttackData.Kind.SHOCKWAVE,
	"res://data/enemies/cc_beetle_drummer.tres": EnemyAttackData.Kind.SHOCKWAVE,  # 몸 밀치기 (중장 설계 12-13)
}
const MELEE_ELITE := preload("res://data/enemies/waegun_elite.tres")


func test_each_summoner_has_one_ranged_attack_weaker_than_melee_elite() -> void:
	var melee_min := 999
	for a: EnemyAttackData in MELEE_ELITE.patterns:
		melee_min = mini(melee_min, a.damage)
	for path: String in SUMMONERS:
		var d := load(path) as EnemyData
		var a := d.attack
		assert_object(a).override_failure_message(path).is_not_null()
		assert_array(d.patterns).override_failure_message(path).is_empty()  # 공격은 하나
		assert_int(int(a.kind)).override_failure_message(path).is_equal(int(SUMMONERS[path]))
		assert_int(a.damage).override_failure_message(path).is_between(12, 15)
		assert_int(a.damage).override_failure_message(path).is_less(melee_min)
		assert_float(a.windup).override_failure_message(path).is_greater_equal(0.8)  # 중간 우두머리 예고 규칙
		assert_bool(d.sprite_sheet.has_anim(a.anim)).override_failure_message("%s no clip %s" % [path, a.anim]).is_true()
		assert_int(d.contact_damage).is_equal(0)
		assert_object(a.follow_up).override_failure_message(path).is_null()  # 이어치기 없음
		# 다가오다 멈추는 바깥 끝(preferred_range + 40)에서도 시작한다: 붙어 싸우러 오지 않는다.
		assert_float(a.trigger_range).override_failure_message(path).is_greater_equal(d.preferred_range + 40.0)
		if a.kind == EnemyAttackData.Kind.SHOCKWAVE:  # 제 둘레 원: 시작한 거리면 원 안
			assert_float(a.radius).override_failure_message(path).is_greater_equal(a.trigger_range)
