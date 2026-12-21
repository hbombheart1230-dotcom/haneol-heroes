extends GdUnitTestSuite
## 대장 빠르기 (BossSpeed, 12-17): 모든 대장에 와키 설정의 빠르기 숫자 (지금 / 빠름 / 아주 빠름), 기본 아주 빠름,
## 와키는 20.10과 똑같고, 틀·필살은 각 대장 그대로.

const SET := preload("res://data/combat/boss_speed.tres")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")
const NOW := preload("res://data/enemies/waki/mode_now.tres")
const FAST := preload("res://data/enemies/waki/mode_fast.tres")
const VFAST := preload("res://data/enemies/waki/mode_vfast.tres")


func _attacks(e: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var q: Array = e.patterns.duplicate()
	for ph in e.phases:
		if ph:
			q.append_array(ph.patterns)
	for x0 in q:
		var x: EnemyAttackData = x0
		while x and not out.has(x):
			out.append(x)
			x = x.follow_up
	return out


func test_levels_are_waki_numbers_default_vfast() -> void:
	assert_array(SET.levels).is_equal([NOW, FAST, VFAST])
	assert_object(SET.pick).is_same(VFAST)
	assert_object(BossSpeed.chosen(SET)).is_same(VFAST)  # headless = Play 빌드처럼 pick


func test_now_is_untouched() -> void:
	assert_object(BossSpeed.with_speed(SHIMAZU, NOW)).is_same(SHIMAZU)


func test_not_boss_untouched() -> void:
	var e := EnemyData.new()
	assert_object(BossSpeed.apply(e)).is_same(e)


func test_other_boss_gets_speed_and_tempo_not_frame() -> void:
	var c := BossSpeed.with_speed(SHIMAZU, VFAST)
	assert_float(c.move_speed).is_equal_approx(SHIMAZU.move_speed * 1.35, 0.01)
	assert_float(c.boss_feel.chase_speed).is_equal_approx(SHIMAZU.boss_feel.chase_speed * 1.35, 0.01)
	assert_object(c.boss_feel.frame).is_same(SHIMAZU.boss_feel.frame)
	assert_object(c.boss_feel.big_beat).is_same(SHIMAZU.boss_feel.big_beat)
	var src := _attacks(SHIMAZU)
	var dst := _attacks(c)
	assert_int(dst.size()).is_equal(src.size())
	for i in src.size():
		var o: EnemyAttackData = src[i]
		assert_float(dst[i].recovery).is_equal_approx(o.recovery * VFAST.recovery_mult, 0.001)
		assert_float(dst[i].cooldown).is_equal_approx(clampf(o.cooldown, VFAST.gap.x, VFAST.gap.y), 0.001)
		if CommanderKit.plain(o) and o.kind != EnemyAttackData.Kind.SHOOT:
			assert_bool(dst[i].windup >= 0.45 - 0.001).override_failure_message("%s 예고 %.2f" % [o.resource_name, dst[i].windup]).is_true()


func test_waki_vfast_same_as_20_10() -> void:
	var old := BossModePick.with_mode(WAKI, VFAST)
	var neu := BossSpeed.with_speed(BossModePick.apply(WAKI), SET.pick)
	assert_float(neu.move_speed).is_equal_approx(old.move_speed, 0.001)
	assert_float(neu.boss_feel.chase_speed).is_equal_approx(old.boss_feel.chase_speed, 0.001)
	assert_object(neu.boss_feel.frame).is_same(old.boss_feel.frame)
	var a := _attacks(old)
	var b := _attacks(neu)
	assert_int(b.size()).is_equal(a.size())
	for i in a.size():
		assert_float(b[i].windup).is_equal_approx(a[i].windup, 0.0001)
		assert_float(b[i].recovery).is_equal_approx(a[i].recovery, 0.0001)
		assert_float(b[i].cooldown).is_equal_approx(a[i].cooldown, 0.0001)
		assert_float(b[i].late_hold).is_equal_approx(a[i].late_hold, 0.0001)
		assert_float(b[i].frame_hp_frac).is_equal_approx(a[i].frame_hp_frac, 0.0001)


func test_toggle_default_vfast() -> void:
	var found := false
	for it in TestToggles.items():
		if String(it.get("id", "")) == "boss_speed":
			found = true
			assert_int(int(it.get("default", -1))).is_equal(2)
			assert_array(it.get("values", [])).is_equal([NOW, FAST, VFAST])
	assert_bool(found).is_true()


func test_waki_base_mode_has_no_speed() -> void:
	var s := BossModePick.set_for(&"waegun_commander")
	assert_str(String(s.pick.id)).is_equal("normal")
	assert_object(s.pick.frame).is_same(VFAST.frame)
	assert_float(s.pick.speed_mult).is_equal(1.0)
	assert_bool(s.pick.tempo_on).is_false()


## 12-21 사용자 '1+2': 쿨은 곱 (보통 ×1.0 / 빠르게 ×0.85 / 아주 빠르게 ×0.7).
func test_cooldown_mults() -> void:
	assert_float(SET.cooldown_mult(NOW)).is_equal(1.0)
	assert_float(SET.cooldown_mult(FAST)).is_equal_approx(0.85, 0.0001)
	assert_float(SET.cooldown_mult(VFAST)).is_equal_approx(0.7, 0.0001)
	for m in [FAST, VFAST]:
		var k := SET.cooldown_mult(m)
		for boss in [WAKI, SHIMAZU]:
			var src := _attacks(boss)
			var dst := _attacks(BossSpeed.with_speed(boss, m, k))
			assert_int(dst.size()).is_equal(src.size())
			for i in src.size():
				assert_float(dst[i].cooldown).is_equal_approx(src[i].cooldown * k, 0.0001)


## 보통 = 지금 보통과 똑같음: 네 전장 대장 모두 사본 없이 그대로 (걷기·쫓기·내닫기·공격).
func test_normal_is_identity_all_bosses() -> void:
	for path in ["res://data/enemies/waegun_commander.tres", "res://data/enemies/myeongnyang_kurushima.tres", "res://data/enemies/yodong_murongxi.tres", "res://data/enemies/noryang_shimazu.tres"]:
		var b := load(path) as EnemyData
		assert_object(BossSpeed.with_speed(b, NOW, SET.cooldown_mult(NOW))).override_failure_message(path).is_same(b)


## 따라붙는 내닫기 빠르기도 걷기 배율 (원본은 그대로).
func test_chase_dash_scaled() -> void:
	var src := WAKI.boss_feel.chase_dash
	assert_object(src).is_not_null()
	var c := BossSpeed.with_speed(WAKI, VFAST, SET.cooldown_mult(VFAST))
	assert_float(c.boss_feel.chase_dash.speed).is_equal_approx(src.speed * VFAST.speed_mult, 0.01)
	assert_float(WAKI.boss_feel.chase_dash.speed).is_equal_approx(src.speed, 0.0001)
	assert_object(BossSpeed.with_speed(WAKI, NOW).boss_feel.chase_dash).is_same(src)
