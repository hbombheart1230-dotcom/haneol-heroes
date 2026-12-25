extends GdUnitTestSuite
## 두 줄 셈 (SkillRows, 30 시제품): 넓게 셋은 크기만, 많이 셋은 횟수만, 둘 다 차면 큰 변형이 저절로.

const WIDE := {&"tap": &"haeryong_wide", &"dash": &"pado_long", &"charge": &"haeil_big", &"counter": &"counter_power"}
const MANY := {&"tap": &"haeryong_deep", &"dash": &"pado_more", &"charge": &"haeil_more", &"counter": &"counter_more"}

var _keep: Array


func before_test() -> void:
	_keep = [SkillGrowthData.mode, SkillGrowthData.top_open]
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true


func after_test() -> void:
	SkillGrowthData.mode = _keep[0]
	SkillGrowthData.top_open = _keep[1]
	SynergyState.reset()


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.own = false
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _put(b: RunBuild, id: StringName, n: int) -> void:
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == id:
			for i in n:
				b.apply(u)


func test_wide_grows_size_only_and_many_adds_strokes_only() -> void:
	var g := SkillGrowthData.get_default()
	for slot: StringName in WIDE:
		var b := _build()
		var sk := b.hero.kit.get(slot) as SkillDef
		assert_int(sk.vfx_level).is_equal(0)  # 패 0장은 그대로
		var last := g.judge_size(sk)
		for i in 3:
			_put(b, WIDE[slot], 1)
			assert_float(g.judge_size(sk)).override_failure_message("%s 넓게 %d" % [slot, i + 1]).is_greater_equal(last)
			last = g.judge_size(sk)
		assert_float(last).is_greater(sk.growth_size[0])
		assert_int(SkillRows.many_of(sk.vfx_level)).is_equal(0)
		b = _build()
		sk = b.hero.kit.get(slot) as SkillDef
		_put(b, MANY[slot], 3)
		assert_float(g.judge_size(sk)).is_equal(sk.growth_size[0])  # 많이는 크기를 안 바꾼다
		assert_int(SkillRows.many_of(sk.vfx_level)).is_equal(3)
		assert_int(g.stage_of(sk.vfx_level)).is_equal(2)  # 한 줄을 다 채움


func test_both_rows_full_finish_once() -> void:
	for mode: int in [0, 1]:
		SkillGrowthData.mode = mode
		for slot: StringName in WIDE:
			var b := _build()
			_put(b, WIDE[slot], 3)
			_put(b, MANY[slot], 2)
			var sk := b.hero.kit.get(slot) as SkillDef
			assert_bool(SkillRows.done(sk)).is_false()
			_put(b, MANY[slot], 1)
			var end: UpgradeDef = b.hero.major_pool.upgrades.filter(func(m: UpgradeDef) -> bool: return m.auto and m.form_of == slot)[0]
			assert_int(int(b.picked.get(end.id, 0))).is_equal(1)
			assert_bool(b.order.has(end.id)).is_false()
			assert_int(SkillGrowthData.get_default().stage_of(sk.vfx_level)).is_equal(3 if mode == 0 else 4)


func test_only_the_sixth_card_is_gold() -> void:
	var b := _build()
	_put(b, &"haeil_big", 3)
	_put(b, &"haeil_more", 1)
	var more: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"haeil_more")[0]
	assert_bool(SkillRows.completes(b, more, 1)).is_false()
	b.apply(more)
	assert_bool(SkillRows.completes(b, more, 1)).is_true()
	b.apply(more)
	assert_bool(SkillRows.completes(b, more, 1)).is_false()


## 다른 영웅은 예전 셈 그대로.
func test_other_heroes_keep_the_old_count() -> void:
	for h in ["gwanggaeto", "sejong", "shin_saimdang"]:
		assert_bool(SkillRows.on(load("res://data/heroes/%s.tres" % h))).is_false()
