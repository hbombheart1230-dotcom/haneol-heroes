extends GdUnitTestSuite
## 적 능력치 배율 (StatBands · EnemyStatBands, 사용자 12-07 "공속 이속 공격력 체력"): 줄 고르기·곱, 사본만(원본 그대로),
## 빈 표 = 게임 그대로, 우두머리 단계·무리 동작 공격까지, 광폭 줄은 광폭 사본에만.

const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const BOSS := "res://data/enemies/waegun_commander.tres"


func after_test() -> void:
	StatBands.table = null


func _row(tier: StatBandRow.Tier, stage: StringName = &"", dif: int = -1, hp := 1.0, dmg := 1.0, mv := 1.0, aspd := 1.0) -> StatBandRow:
	var r := StatBandRow.new()
	r.tier = tier
	r.stage = stage
	r.difficulty = dif
	r.hp = hp
	r.damage = dmg
	r.move = mv
	r.attack_speed = aspd
	return r


func _use(rows: Array) -> void:
	var t := EnemyStatBands.new()
	for r in rows:
		t.rows.append(r)
	StatBands.table = t


func test_shipped_table_is_empty_so_game_is_unchanged() -> void:
	var s: EnemyData = load(SOLDIER)
	var b: EnemyData = load(BOSS)
	assert_object(StatBands.scaled(s, &"hansan_1592", 2)).is_same(s)
	assert_object(StatBands.scaled(b, &"hansan_1592", 2)).is_same(b)


func test_rows_multiply_and_filter() -> void:
	var t := EnemyStatBands.new()
	t.rows.append(_row(StatBandRow.Tier.BOSS, &"", 2, 1.2))  # 지옥 모든 우두머리
	t.rows.append(_row(StatBandRow.Tier.BOSS, &"tsushima_1419", 2, 1.1))  # 대마도 지옥 우두머리
	t.rows.append(_row(StatBandRow.Tier.BOSS, &"tsushima_1419", 0, 3.0))  # 보통만 — 안 맞음
	t.rows.append(_row(StatBandRow.Tier.GRUNT, &"", -1, 5.0))  # 다른 등급 — 안 맞음
	assert_float(t.mult(&"tsushima_1419", 2, StatBandRow.Tier.BOSS)["hp"]).is_equal_approx(1.32, 0.0001)
	assert_float(t.mult(&"hansan_1592", 2, StatBandRow.Tier.BOSS)["hp"]).is_equal_approx(1.2, 0.0001)
	assert_float(t.mult(&"hansan_1592", 1, StatBandRow.Tier.BOSS)["hp"]).is_equal(1.0)
	assert_bool(EnemyStatBands.is_one(t.mult(&"hansan_1592", 1, StatBandRow.Tier.ELITE))).is_true()


func test_tiers() -> void:
	assert_int(StatBands.tier_of(load(SOLDIER))).is_equal(StatBandRow.Tier.GRUNT)
	assert_int(StatBands.tier_of(load(BOSS))).is_equal(StatBandRow.Tier.BOSS)
	var mid := (load(SOLDIER) as EnemyData).duplicate() as EnemyData
	mid.boss_feel = BossFeelData.new()
	assert_int(StatBands.tier_of(mid)).is_equal(StatBandRow.Tier.MID)
	var el := (load(SOLDIER) as EnemyData).duplicate() as EnemyData
	el.is_elite = true
	assert_int(StatBands.tier_of(el)).is_equal(StatBandRow.Tier.ELITE)


func test_grunt_copy_scales_all_four_and_keeps_original() -> void:
	var s: EnemyData = load(SOLDIER)
	var hp := s.max_hp
	var spd := s.move_speed
	var touch := s.contact_damage
	_use([_row(StatBandRow.Tier.GRUNT, &"hansan_1592", 0, 1.5, 1.2, 1.1, 1.25)])
	var c := StatBands.scaled(s, &"hansan_1592", 0)
	assert_object(c).is_not_same(s)
	assert_int(c.max_hp).is_equal(roundi(hp * 1.5))
	assert_int(c.contact_damage).is_equal(roundi(touch * 1.2))
	assert_float(c.move_speed).is_equal_approx(spd * 1.1, 0.001)
	assert_int(int(c.get_meta(&"hp_base"))).is_equal(hp)
	var src: EnemyAttackData = s.behaviour.attack if s.behaviour and s.behaviour.attack else s.attack
	var got: EnemyAttackData = c.behaviour.attack if s.behaviour and s.behaviour.attack else c.attack
	if src:
		assert_object(got).is_not_same(src)
		assert_int(got.damage).is_equal(roundi(src.damage * 1.2))
		assert_float(got.cooldown).is_equal_approx(src.cooldown / 1.25, 0.0001)
		assert_float(got.windup).is_equal(src.windup)  # 예고는 그대로
		assert_int(int(got.get_meta(&"damage_base"))).is_equal(src.damage)  # 큰 한 방 문턱은 배율 전
		assert_float(float(got.get_meta(&"band_damage"))).is_equal_approx(1.2, 0.0001)
	assert_int(s.max_hp).is_equal(hp)  # 원본 그대로
	assert_float(s.move_speed).is_equal(spd)
	assert_object(StatBands.scaled(s, &"manchuria_395", 0)).is_same(s)  # 다른 전장은 그대로


func test_boss_phases_and_frenzy_row() -> void:
	var b: EnemyData = load(BOSS)
	var fz0 := b.boss_feel.frenzy
	var cd0 := fz0.cooldown_mult
	_use([_row(StatBandRow.Tier.BOSS, &"", 1, 1.3, 1.25), _row(StatBandRow.Tier.FRENZY, &"", 1, 9.0, 1.2, 9.0, 1.5)])
	var c := StatBands.scaled(b, &"hansan_1592", 1)
	assert_int(c.max_hp).is_equal(roundi(b.max_hp * 1.3))  # 광폭 줄의 체력·이동은 안 먹음
	assert_float(c.move_speed).is_equal(b.move_speed)
	for i in b.phases.size():
		assert_object(c.phases[i]).is_not_same(b.phases[i])
		for j in b.phases[i].patterns.size():
			assert_int(c.phases[i].patterns[j].damage).is_equal(roundi(b.phases[i].patterns[j].damage * 1.25))
	assert_object(c.boss_feel.frenzy).is_not_same(fz0)
	assert_float(c.boss_feel.frenzy.cooldown_mult).is_equal_approx(cd0 / 1.5, 0.0001)
	assert_float(c.boss_feel.frenzy.damage_mult).is_equal_approx(1.2, 0.0001)
	assert_float(fz0.cooldown_mult).is_equal(cd0)  # 원본 광폭 그대로
	assert_float(fz0.damage_mult).is_equal(1.0)


func test_frenzy_damage_mult_in_tune() -> void:
	var a := EnemyAttackData.new()
	a.damage = 20
	a.cooldown = 3.0
	var d := BossFrenzyData.new()
	d.damage_mult = 1.5
	var t: EnemyAttackData = BossFrenzy.tune([a], d)[0]
	assert_int(t.damage).is_equal(30)
	assert_int(int(t.get_meta(&"damage_base"))).is_equal(20)
	assert_float(float(t.get_meta(&"band_damage"))).is_equal_approx(1.5, 0.0001)
	assert_int(a.damage).is_equal(20)
	d.damage_mult = 1.0
	assert_int((BossFrenzy.tune([a], d)[0] as EnemyAttackData).damage).is_equal(20)  # 1이면 그대로
