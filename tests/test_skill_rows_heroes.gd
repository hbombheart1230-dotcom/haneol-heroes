extends GdUnitTestSuite
## 두 줄 셈 (SkillRows)을 쓰는 영웅 모두: 기술마다 넓게·많이·완성이 하나씩, 넓게는 장마다 고르게 크고 화면 끝을 안 넘고, 다 차도 저절로 붙는 것은 없다 (모든 칸에 변형 둘이 있다).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]

var _keep: Array


func before_test() -> void:
	_keep = [SkillGrowthData.mode, SkillGrowthData.top_open, CardFree.on, CardFree.cap_all]
	CardFree.on = false  # 앞 스위트의 전장 차리기가 남긴 곁 모드 값 (게임은 판마다 StageApply가 다시 정함)
	CardFree.cap_all = false
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true


func after_test() -> void:
	SkillGrowthData.mode = _keep[0]
	SkillGrowthData.top_open = _keep[1]
	CardFree.on = _keep[2]
	CardFree.cap_all = _keep[3]
	SynergyState.reset()


func _builds() -> Array[RunBuild]:
	var out: Array[RunBuild] = []
	for h in HEROES:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		if SkillRows.on(hero):
			var b := RunBuild.new()
			b.own = false
			b.hero = hero.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
			out.append(b)
	return out


func _card(b: RunBuild, slot: StringName, row: StringName) -> UpgradeDef:
	var got := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)
	assert_int(got.size()).override_failure_message("%s %s %s 패 %d장" % [b.hero.id, slot, row, got.size()]).is_equal(1)
	return got[0] if got.size() == 1 else null


func test_each_skill_has_wide_many_and_one_finish() -> void:
	for b in _builds():
		for slot in SLOTS:
			var ends := b.hero.major_pool.upgrades.filter(func(m: UpgradeDef) -> bool: return m.auto and m.form_of == slot)
			assert_int(ends.size()).override_failure_message("%s %s 완성 %d" % [b.hero.id, slot, ends.size()]).is_equal(1)
			for u: UpgradeDef in [_card(b, slot, &"wide"), _card(b, slot, &"many")] + ends:
				assert_str(u.word).override_failure_message("%s 큰 말 없음" % u.id).is_not_empty()
				assert_int(u.word.length()).override_failure_message("%s '%s' 김" % [u.id, u.word]).is_less_equal(12)
		for u in b.hero.upgrade_pool.upgrades:  # 남은 기술 패는 꺼져 있다
			if u.row == &"" and u.weight > 0.0 and not u.mods.is_empty():
				assert_bool(u.mods[0].target in SLOTS).override_failure_message("%s: 두 줄 밖의 기술 패가 켜져 있음" % u.id).is_false()
		for m in b.hero.major_pool.upgrades:
			assert_float(m.weight).override_failure_message(String(m.id)).is_equal(0.0)


func test_nothing_comes_by_itself_when_both_rows_are_full() -> void:
	for b in _builds():
		for slot in SLOTS:
			var sk := b.hero.kit.get(slot) as SkillDef
			for i in SkillRows.full():
				b.apply(_card(b, slot, &"wide"))
			assert_bool(SkillRows.done(sk)).is_false()
			for i in SkillRows.full():
				b.apply(_card(b, slot, &"many"))
			assert_bool(SkillRows.done(sk)).is_true()
			var end: UpgradeDef = b.hero.major_pool.upgrades.filter(func(m: UpgradeDef) -> bool: return m.auto and m.form_of == slot)[0]
			assert_int(int(b.picked.get(end.id, 0))).override_failure_message("%s %s" % [b.hero.id, end.id]).is_equal(0)
			assert_bool(FormSides.sided(b.hero, slot)).override_failure_message("%s %s: 변형이 없는 칸" % [b.hero.id, slot]).is_true()


func test_wide_grows_every_card_inside_the_screen() -> void:
	var g := SkillGrowthData.get_default()
	for b in _builds():
		for slot in SLOTS:
			var sk := b.hero.kit.get(slot) as SkillDef
			var u := _card(b, slot, &"wide")
			var prop := u.mods[0].property
			var last := float(g.scaled_def(sk).get(prop))
			for i in SkillRows.full():
				b.apply(u)
				var c := g.scaled_def(sk)
				var now := float(c.get(prop))
				print("[넓게] %s %s %s %d장: %.1f" % [b.hero.id, slot, prop, i + 1, now])
				assert_float(now).override_failure_message("%s %s %d장: %.1f → %.1f" % [b.hero.id, slot, i + 1, last, now]).is_greater(last * 1.02)
				last = now
				if "radius" in c:
					var k: float = c.call(&"reach_scale") if c.has_method(&"reach_scale") else 1.0
					assert_float(float(c.get("radius")) * k).override_failure_message("%s %s 닿는 끝" % [b.hero.id, slot]).is_less_equal(maxf(341.0, sk.range_end + 1.0))  # 기술마다의 끝(range_end: 칼바람 450, 울돌목 377)까지 (32)
				if "length" in c:
					assert_float(float(c.get("length"))).is_less_equal(701.0)


## 옛 틀로 적힌 표 (큰 변형, 꺼 둔 패, 넘친 단계)는 자리가 있는 줄로 간다.
func test_place_moves_old_cards_into_open_rows() -> void:
	for b in _builds():
		var stacks := {}
		for m in b.hero.major_pool.upgrades:
			if m.pair.size() == 2:
				continue  # 짝패(32)는 옛 표에 없다
			var put := SkillRows.place(b, m, stacks)
			assert_object(put).is_not_null()
			assert_bool(put.row != &"" and put.mods[0].target == m.form_of).override_failure_message("%s → %s" % [m.id, put.id]).is_true()
		var wide := _card(b, &"tap", &"wide")
		stacks[wide.id] = SkillRows.full()
		assert_object(SkillRows.place(b, wide, stacks)).is_same(_card(b, &"tap", &"many"))


## 모으던 기술의 덤 (31): 찬 점이 기준에 닿은 기술의 두 패에만 걸리고, 1이면 아무것도 안 바뀐다. 나머지 패의 가중치는 그대로.
func test_pull_only_lifts_the_started_skill() -> void:
	var g := SkillGrowthData.get_default()
	var keep := [g.row_pull_by_mode, g.row_pull_from, g.row_pull_top]
	g.row_pull_top = false
	for b in _builds():
		var pool := b.hero.upgrade_pool
		var wide := _card(b, &"tap", &"wide")
		var many := _card(b, &"tap", &"many")
		g.row_pull_from = 2
		g.row_pull_by_mode = PackedFloat32Array([1.0, 3.0, 3.0])
		assert_float(pool.weight_of(many, {wide.id: 1})).is_equal(many.weight)
		assert_float(pool.weight_of(many, {wide.id: 2})).is_equal_approx(many.weight * 3.0, 0.001)
		for u in pool.upgrades:
			if u.weight > 0.0 and u != wide and u != many:
				assert_float(pool.weight_of(u, {wide.id: 2})).override_failure_message(String(u.id)).is_equal(u.weight)
		g.row_pull_top = true  # 가장 많이 모은 기술에만, 다 채운 기술은 빼고 셈
		var other := _card(b, &"dash", &"wide")
		assert_float(pool.weight_of(many, {wide.id: 2, other.id: 3})).is_equal(many.weight)
		assert_float(pool.weight_of(many, {wide.id: 2, other.id: 4, _card(b, &"dash", &"many").id: 4})).is_equal_approx(many.weight * 3.0, 0.001)
		g.row_pull_top = false
		g.row_pull_by_mode = PackedFloat32Array([1.0, 1.0, 1.0])
		assert_float(pool.weight_of(many, {wide.id: 2})).is_equal(many.weight)
	g.row_pull_by_mode = keep[0]
	g.row_pull_from = keep[1]
	g.row_pull_top = keep[2]


## 실제 자료 (메인 12-25): 보통은 덤 없음, 어려움·지옥은 가장 많이 모은 하나에. 같으면 먼저 모으기 시작한 쪽, 완성되면 곧바로 다음 기술로.
func test_shipped_pull_follows_one_skill_then_the_next() -> void:
	for b in _builds():
		var pool := b.hero.upgrade_pool
		var tw := _card(b, &"tap", &"wide").id
		var tm := _card(b, &"tap", &"many").id
		var dw := _card(b, &"dash", &"wide").id
		var dm := _card(b, &"dash", &"many").id
		var cw := _card(b, &"charge", &"wide").id
		SkillGrowthData.mode = 0
		assert_float(pool.weight_of(_card(b, &"tap", &"wide"), {tw: 3})).is_equal(_card(b, &"tap", &"wide").weight)
		for mode in [1, 2]:
			SkillGrowthData.mode = mode
			assert_array(SkillRows.pulled(pool, {tw: 1, dw: 1})).is_empty()
			assert_array(SkillRows.pulled(pool, {dw: 1, tw: 2})).is_equal([&"tap"])
			assert_array(SkillRows.pulled(pool, {dw: 2, tw: 2})).is_equal([&"dash"])  # 같으면 먼저 모은 쪽
			assert_array(SkillRows.pulled(pool, {tw: 2, dw: 2})).is_equal([&"tap"])
			assert_array(SkillRows.pulled(pool, {tw: 2, dw: 2, dm: 1})).is_equal([&"dash"])  # 앞지르면 그쪽
			assert_array(SkillRows.pulled(pool, {tw: 4, tm: 3, dw: 3})).is_equal([&"tap"])
			assert_array(SkillRows.pulled(pool, {tw: 4, tm: 4, cw: 2, dw: 3})).is_equal([&"dash"])  # 완성되면 다음으로
			assert_array(SkillRows.pulled(pool, {tw: 4, tm: 4, dw: 1})).is_empty()
			assert_float(pool.weight_of(_card(b, &"dash", &"many"), {tw: 4, tm: 4, dw: 3})).is_equal_approx(_card(b, &"dash", &"many").weight * 5.0, 0.001)
	SkillGrowthData.mode = 1
