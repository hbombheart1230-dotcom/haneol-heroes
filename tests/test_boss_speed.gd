extends GdUnitTestSuite
## 대장 빠르기 (BossSpeed, 12-17): 모든 대장에 걷기·예고·회복·쉬는 틈 배율, 예고 바닥, 보통은 그대로, 졸개·필살 그대로.

const SET := preload("res://data/combat/boss_speed.tres")
const WAKI := preload("res://data/enemies/waegun_commander.tres")
const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")


func after_test() -> void:
	BossSpeed.set_override = null
	BossSpeed.tune_override = null


func _lv(id: String) -> BossSpeedData:
	for l in SET.levels:
		if String(l.id) == id:
			return l
	return null


func _attacks(e: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var seen := {}
	var q: Array = e.patterns.duplicate()
	for ph in e.phases:
		if ph:
			q.append_array(ph.patterns)
	while not q.is_empty():
		var a: EnemyAttackData = q.pop_back()
		if a == null or seen.has(a):
			continue
		seen[a] = true
		out.append(a)
		q.append(a.follow_up)
	return out


func test_three_levels_default_normal() -> void:
	assert_int(SET.levels.size()).is_equal(4)  # 12-22 넷째 = 몰아침 (광폭 뒤 스위치만)
	assert_str(String(SET.pick.id)).is_equal("normal")
	assert_bool(SET.pick.plain()).is_true()
	assert_str(String(SET.toggle_id)).is_equal("boss_speed_pre")  # 12-22 광폭 전 빠르기 (새 id)
	assert_str(String(SET.toggle_after)).is_equal("boss_speed_post")
	assert_str(String(SET.pick_after.id)).is_equal("onslaught")  # 12-22 광폭 뒤 기본 = 몰아침


func test_normal_is_untouched() -> void:
	assert_object(BossSpeed.with_speed(SHIMAZU, _lv("normal"))).is_same(SHIMAZU)


func test_not_boss_untouched() -> void:
	var e := EnemyData.new()
	e.is_boss = false
	assert_object(BossSpeed.apply(e)).is_same(e)


func test_windup_floor_and_no_lengthen() -> void:
	assert_float(BossSpeed.windup(1.0, 0.72, 0.4)).is_equal_approx(0.72, 0.001)
	assert_float(BossSpeed.windup(0.5, 0.72, 0.4)).is_equal_approx(0.4, 0.001)  # 바닥
	assert_float(BossSpeed.windup(0.3, 0.72, 0.4)).is_equal_approx(0.3, 0.001)  # 원래가 바닥보다 짧으면 그대로 (늘이지 않음)


func test_vfast_scales_every_boss_attack_with_floors() -> void:
	for base in [WAKI, SHIMAZU]:
		var v := _lv("vfast")
		var c := BossSpeed.with_speed(base, v)
		assert_float(c.move_speed).is_equal_approx(base.move_speed * v.move_mult, 0.01)
		assert_float(c.boss_feel.chase_speed).is_equal_approx(base.boss_feel.chase_speed * v.move_mult, 0.01)
		var src := _attacks(base)
		var dst := _attacks(c)
		assert_int(dst.size()).is_equal(src.size())
		var fr: BossFrameData = base.boss_feel.frame
		for a in dst:
			var lo := fr.chain_min_tell if a.frame_hp_frac > 0.0 else fr.read_min_windup
			assert_bool(a.windup >= minf(lo, a.windup) - 0.001).is_true()
		for i in src.size():
			var o: EnemyAttackData = src[i]
			var n: EnemyAttackData = dst[i]
			assert_bool(n.windup <= o.windup + 0.001).override_failure_message("%s 예고 늘어남" % o.resource_name).is_true()
			var lo2 := fr.chain_min_tell if o.frame_hp_frac > 0.0 else fr.read_min_windup
			if o.windup >= lo2:
				assert_bool(n.windup >= lo2 - 0.001).override_failure_message("%s 바닥 밑" % o.resource_name).is_true()
			assert_float(n.recovery).is_equal_approx(o.recovery * v.recovery_mult, 0.001)
			assert_float(n.cooldown).is_equal_approx(o.cooldown * v.gap_mult, 0.001)
		assert_object(c.boss_feel.big_beat).is_same(base.boss_feel.big_beat)  # 필살 그대로


func test_original_resource_untouched() -> void:
	var w := SHIMAZU.patterns[0].windup if not SHIMAZU.patterns.is_empty() else 0.0
	BossSpeed.with_speed(SHIMAZU, _lv("vfast"))
	if not SHIMAZU.patterns.is_empty():
		assert_float(SHIMAZU.patterns[0].windup).is_equal(w)


func test_toggle_listed() -> void:
	var found := false
	for it in TestToggles.items():
		if String(it.get("id", "")) == "boss_speed_pre":
			found = true
			assert_int(int(it.get("default", -1))).is_equal(0)
			assert_int((it.get("values", []) as Array).size()).is_equal(3)
	assert_bool(found).is_true()


func test_waki_default_mode_keeps_vfast_frame_without_speed() -> void:
	var s := BossModePick.set_for(&"waegun_commander")
	assert_str(String(s.pick.id)).is_equal("normal")
	var vf: BossModeData = preload("res://data/enemies/waki/mode_vfast.tres")
	assert_object(s.pick.frame).is_same(vf.frame)
	assert_float(s.pick.speed_mult).is_equal(1.0)
	assert_bool(s.pick.tempo_on).is_false()


## 12-21 되돌림: 따라붙는 내닫기 빠르기도 걷기 배율 (원본 그대로, 보통은 같은 것).
func test_chase_dash_scaled() -> void:
	var src := WAKI.boss_feel.chase_dash
	assert_object(src).is_not_null()
	var v := _lv("vfast")
	var c := BossSpeed.with_speed(WAKI, v)
	assert_float(c.boss_feel.chase_dash.speed).is_equal_approx(src.speed * v.move_mult, 0.01)
	assert_float(WAKI.boss_feel.chase_dash.speed).is_equal_approx(src.speed, 0.0001)
	assert_object(BossSpeed.with_speed(WAKI, _lv("normal"))).is_same(WAKI)


## 네 전장 대장 모두 보통이면 사본 없이 그대로.
func test_normal_is_identity_all_bosses() -> void:
	for path in ["res://data/enemies/waegun_commander.tres", "res://data/enemies/myeongnyang_kurushima.tres", "res://data/enemies/yodong_murongxi.tres", "res://data/enemies/noryang_shimazu.tres"]:
		var b := load(path) as EnemyData
		assert_object(BossSpeed.with_speed(b, _lv("normal"))).override_failure_message(path).is_same(b)


## 대장 맞추기 (12-22): 표의 대장은 모두 있는 우두머리, 예고는 건드리지 않음 (걷기·회복·쉬는 틈만).
func test_tune_table_entries_are_bosses_no_windup() -> void:
	var t := BossSpeed.tune_table()
	assert_object(t).is_not_null()
	for id in t.tunes:
		var v := t.of(id)
		assert_str(String(v.id)).is_equal(String(id))
		assert_float(v.windup_mult).override_failure_message(String(id)).is_equal(1.0)
		var path := "res://data/enemies/%s.tres" % id
		assert_bool(ResourceLoader.exists(path)).override_failure_message(path).is_true()
		var e := load(path) as EnemyData
		assert_bool(e.is_boss).override_failure_message(path).is_true()
		assert_str(String(e.id)).is_equal(String(id))


## 보통에서 apply = 대장 맞추기 곱만 (와키: 걷기·회복·쉬는 틈), 표를 비우면 그대로.
func test_apply_uses_tune_then_level() -> void:
	var n := SET.duplicate() as BossSpeedSet
	n.pick = _lv("normal")
	n.pick_after = null  # 광폭 뒤 표시 없이 (그 길은 test_boss_speed_after)
	n.toggle_id = &""
	BossSpeed.set_override = n
	var v := BossSpeed.tune_of(WAKI)
	assert_object(v).is_not_null()
	var c := BossSpeed.apply(WAKI)
	assert_float(c.move_speed).is_equal_approx(WAKI.move_speed * v.move_mult, 0.001)
	var a0 := _attacks(WAKI)
	var a1 := _attacks(c)
	for i in a0.size():
		assert_float(a1[i].recovery).is_equal_approx(a0[i].recovery * v.recovery_mult, 0.001)
		assert_float(a1[i].cooldown).is_equal_approx(a0[i].cooldown * v.gap_mult, 0.001)
		assert_float(a1[i].windup).is_equal_approx(a0[i].windup, 0.001)
	BossSpeed.tune_override = BossTuneTable.new()
	assert_object(BossSpeed.apply(WAKI)).is_same(WAKI)
