extends GdUnitTestSuite
## 만주 중장 사발로 (12-28): 빠른 공격은 짧은 창 찌르기, 꺾어 달리기는 자료의 0.85초 예고 그대로 (피해 몫은 예전과 같은 작은 공격 몫).

const SABALO := preload("res://data/enemies/elite_warrior.tres")


func _d() -> CommanderThreatData:
	return load("res://data/combat/commander_threat.tres") as CommanderThreatData


func _named(list: Array, move: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.move_name == move:
			return a
	return null


## 바탕과 마지막 단계 목록 모두 같은 짜임.
func _lists() -> Array:
	var out: Array = [SABALO.patterns]
	for ph in SABALO.phases:
		if ph and not ph.patterns.is_empty():
			out.append(ph.patterns)
	return out


func test_quick_attack_is_the_short_thrust() -> void:
	assert_int(_lists().size()).is_equal(2)
	for src: Array in _lists():
		var out := CommanderKit.shape(src, CommanderKit.Tier.MID, _d(), 0)
		assert_int(out.size()).is_equal(src.size())  # 새로 끼운 공격 없음
		var small := out.filter(func(a: EnemyAttackData) -> bool: return a.has_meta(CommanderKit.SMALL))
		assert_int(small.size()).is_equal(1)
		var t := small[0] as EnemyAttackData
		assert_str(t.move_name).is_equal("창 찌르기")
		assert_int(int(t.kind)).is_equal(int(EnemyAttackData.Kind.THRUST))
		assert_float(t.windup).is_equal(_d().small_windup)
		assert_bool(BigHit.is_big(t)).is_false()
		assert_array(Array(t.get_meta(CommanderKit.FRAC))).is_equal(Array(_d().small_frac_by_level))


func test_charge_keeps_its_own_windup_and_its_damage() -> void:
	for src: Array in _lists():
		var raw := _named(src, "꺾어 달리기")
		var c := _named(CommanderKit.shape(src, CommanderKit.Tier.MID, _d(), 0), "꺾어 달리기")
		assert_float(c.windup).is_equal(raw.windup)
		assert_float(c.windup).is_equal_approx(0.85, 0.001)
		assert_float(c.length).is_equal(raw.length)
		assert_float(c.recovery).is_equal(raw.recovery)
		assert_object(c.follow_up).is_same(raw.follow_up)  # 두 번째 돌진 그대로
		assert_bool(c.has_meta(CommanderKit.SMALL)).is_false()
		assert_bool(BigHit.is_big(c)).is_false()  # 예고가 길어졌다고 큰 한 방이 되지 않는다
		assert_array(Array(c.get_meta(CommanderKit.FRAC))).is_equal(Array(_d().small_frac_by_level))


func test_spin_is_still_the_big_attack() -> void:
	for src: Array in _lists():
		var s := _named(CommanderKit.shape(src, CommanderKit.Tier.MID, _d(), 0), "창 휘두르기")
		assert_bool(s.has_meta(CommanderKit.BIG)).is_true()
		assert_float(s.radius).is_equal(210.0)
		assert_array(Array(s.get_meta(CommanderKit.FRAC))).is_equal(Array(_d().big_frac_by_level))


## 자료가 정하지 않은 적장은 예전 고르기 그대로: 이 칸을 쓰는 적은 이 목록뿐 (저마다 제 시험이 있다: test_myeong_captains_35, test_flagship_snare).
const ROLE_USERS := ["elite_warrior.tres", "my_raid_warrior.tres", "ny_flagship_captain.tres"]


func test_only_listed_captains_use_the_role() -> void:
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.trim_suffix(".remap").ends_with(".tres") or f.trim_suffix(".remap") in ROLE_USERS:
			continue
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData
		if d == null:
			continue
		for a in d.patterns:
			assert_int(a.kit_role if a else 0).override_failure_message(f).is_equal(0)
