extends GdUnitTestSuite
## 두 줄 셈 (SkillRows, 30 시제품): 넓게 셋은 크기만, 많이 셋은 횟수만, 둘 다 차면 큰 변형이 저절로.

const WIDE := {&"tap": &"haeryong_wide", &"dash": &"pado_long", &"charge": &"haeil_big", &"counter": &"counter_power"}
const MANY := {&"tap": &"haeryong_deep", &"dash": &"pado_more", &"charge": &"haeil_more", &"counter": &"counter_more"}

var _keep: Array


func before_test() -> void:
	_keep = [SkillGrowthData.mode, SkillGrowthData.top_open, SkillGrowthData.get_default().row_full_by_mode]
	SkillGrowthData.get_default().row_full_by_mode = PackedInt32Array([3, 3, 3])
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true


func after_test() -> void:
	SkillGrowthData.mode = _keep[0]
	SkillGrowthData.top_open = _keep[1]
	SkillGrowthData.get_default().row_full_by_mode = _keep[2]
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


## 넓게 한 장은 어느 자리에서나 정말 커진다 (12-25: 옛 단계 값을 넣은 시험이 "1장째에 줄어든다"고 했다).
func test_first_wide_card_never_shrinks() -> void:
	var g := SkillGrowthData.get_default()
	for many in 3:
		var b := _build()
		var sk := b.hero.kit.tap as HaeryongSkill
		_put(b, &"haeryong_deep", many)
		var last := (g.scaled_def(sk) as HaeryongSkill).radius
		for i in 3:
			_put(b, &"haeryong_wide", 1)
			var now := (g.scaled_def(sk) as HaeryongSkill).radius
			assert_float(now).override_failure_message("많이 %d장, 넓게 %d장째: %.1f → %.1f" % [many, i + 1, last, now]).is_greater(last * 1.01)
			last = now


## 마지막 한 번 더는 어려움·지옥의 완성에만 (보통 완성·한 줄만 찬 자리에는 없다).
func test_last_sweep_only_at_hard_finish() -> void:
	var g := SkillGrowthData.get_default()
	for mode: int in [0, 1, 2]:
		SkillGrowthData.mode = mode
		for slot: StringName in WIDE:
			var b := _build()
			var sk := b.hero.kit.get(slot) as SkillDef
			_put(b, WIDE[slot], 3)
			assert_int(int(g.scaled_def(sk).get("last_sweep"))).is_equal(0)
			_put(b, MANY[slot], 3)
			assert_int(int(g.scaled_def(sk).get("last_sweep"))).override_failure_message("%s %d" % [slot, mode]).is_equal(0 if mode == 0 else 1)


## 한 줄은 셋이나 넷 (난이도마다 자료로), 넓게는 장마다 고르게 눈에 보일 만큼 커지고 화면 끝(340 / 700)을 안 넘는다.
func test_rows_take_three_or_four_and_grow_evenly() -> void:
	var g := SkillGrowthData.get_default()
	var keep := g.row_full_by_mode
	g.row_full_by_mode = PackedInt32Array([3, 4, 4])
	SkillGrowthData.mode = 1
	for slot: StringName in WIDE:
		var b := _build()
		var sk := b.hero.kit.get(slot) as SkillDef
		var last := _wide_of(g.scaled_def(sk))
		for i in 4:
			_put(b, WIDE[slot], 1)
			var now := _wide_of(g.scaled_def(sk))
			print("[두 줄] %s 넓게 %d: %s" % [slot, i + 1, now])
			assert_float(now.x / last.x).override_failure_message("%s 넓게 %d장: %s → %s" % [slot, i + 1, last, now]).is_between(1.07, 1.2)
			assert_float(now.y).is_less_equal(700.5 if slot == &"dash" else 341.0)
			last = now
		_put(b, MANY[slot], 3)
		assert_bool(SkillRows.done(sk)).is_false()
		_put(b, MANY[slot], 1)
		assert_bool(SkillRows.done(sk)).is_true()
		assert_int(int(g.scaled_def(sk).get("last_sweep"))).is_equal(0)  # 넷째 장이 그 몫
	g.row_full_by_mode = keep


## x = 눈에 보이는 크기 (해룡참·울돌목 닿는 거리, 파도격 굵기, 칼바람 부채 넓이), y = 닿는 끝.
func _wide_of(d: SkillDef) -> Vector2:
	if d is PadoSkill:
		return Vector2(d.width, d.length)
	if d is BladeStormSkill:
		return Vector2(d.cone_deg * d.radius * d.radius / 100000.0, d.radius)
	var reach: float = d.fan_reach() if d is HaeryongSkill else float(d.get("radius"))
	return Vector2(reach, reach)


## 규칙 (skill_rules_all_1225): 해룡참은 끝까지 골라도 29의 거리(보통 305 / 어려움 319)를 안 넘고, 파도격 굵기도 29(74 / 80)를 안 넘고,
## 칼바람 부채는 안 넓어지고 완성의 옆 칼질은 앞으로만 나간다.
func test_rules_yi_reach_and_forward_only() -> void:
	var g := SkillGrowthData.get_default()
	g.row_full_by_mode = PackedInt32Array([3, 4, 4])
	for mode: int in [0, 1]:
		SkillGrowthData.mode = mode
		var n := SkillRows.full()
		var b := _build()
		for slot: StringName in WIDE:
			_put(b, WIDE[slot], n)
			_put(b, MANY[slot], n)
		var tap := g.scaled_def(b.hero.kit.tap) as HaeryongSkill
		assert_float(tap.fan_reach()).is_less_equal([305.5, 319.5][mode])
		assert_float(tap.beat_look_of(4)).is_less(tap.beat_look_of(1))
		assert_float((g.scaled_def(b.hero.kit.dash) as PadoSkill).width).is_less_equal([74.0, 80.0][mode])
		var storm := g.scaled_def(b.hero.kit.charge) as BladeStormSkill
		assert_float(storm.cone_deg).is_equal((load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge.get("cone_deg"))
		assert_int(storm.side_cuts).is_greater(0)
		for k in [1, 2]:
			assert_float(absf(rad_to_deg(Vector2.RIGHT.angle_to(storm.side_dir(Vector2.RIGHT, k)))) + storm.side_deg * 0.5).is_less_equal(90.0)
