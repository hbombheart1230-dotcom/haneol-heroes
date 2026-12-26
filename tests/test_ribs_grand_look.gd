extends GdUnitTestSuite
## 해룡참 완성 용 모습 (32 검토 12-26): 두 줄이 다 찼을 때만 켠다. 0장·많이 한 장·한 줄만 가득은 29·31 그대로.

func _s() -> HaeryongSkill:
	var s := HaeryongSkill.new()
	s.grand = true
	return s


func test_off_until_both_rows_full() -> void:
	var n := SkillRows.full()
	var s := _s()
	assert_bool(YiDragonRibs.grand_look(s)).is_false()  # 0장
	s.vfx_level = SkillRows.level_for(0, 1)
	assert_bool(YiDragonRibs.grand_look(s)).is_false()  # 많이 한 장
	s.vfx_level = SkillRows.level_for(n, 0)
	assert_bool(YiDragonRibs.grand_look(s)).is_false()  # 한 줄만 가득
	s.vfx_level = SkillRows.level_for(n, n - 1)
	assert_bool(YiDragonRibs.grand_look(s)).is_false()
	s.vfx_level = SkillRows.level_for(n, n)
	assert_bool(YiDragonRibs.grand_look(s)).is_true()


func test_off_when_not_grand() -> void:
	var s := _s()
	s.grand = false
	s.vfx_level = SkillRows.level_for(SkillRows.full(), SkillRows.full())
	assert_bool(YiDragonRibs.grand_look(s)).is_false()
