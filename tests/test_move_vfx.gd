extends GdUnitTestSuite
## 중장·정예 공용 기술 그림 (MoveVfxTable, 메인 12-13 '같은 기술은 어느 전장에서나 같은 그림'): 서랍 표, 찾는 순서
## (제 칸 → 기술 그림 → 군대 벌), 군대 색 물들임, 한산 셋 서랍 번호, 시험 스위치. 겉모습만 (판정·예고 데이터는 그대로).

const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot
## 노트 shared_move_library_12-13.md 표 1의 서랍 (근접·지휘 12 + 원거리 3).
const DRAWERS: Array[StringName] = [&"칼1", &"칼2", &"칼3", &"칼4", &"창1", &"창2", &"방1", &"기1", &"기2",
	&"지1", &"지2", &"지3", &"원1", &"원2", &"원3"]
## 서랍 중 띠(찌르기·돌진·끌기 꼴)로 그리는 것: 띠 그림이 있어야 한다. 칼2는 부채꼴 + 들이치기 띠 둘 다.
const STRIPS: Array[StringName] = [&"칼2", &"칼4", &"창1", &"창2", &"기1", &"원3"]
const HANSAN := {"waegun_elite": [&"칼2", &"기1", &"기2"], "waegun_gunner_captain": [&"원1", &"원2"],
	"waegun_drummer": [&"방1"]}


func after_test() -> void:
	MoveVfxTable.data_override = null
	EnemyAttackFx._tinted.clear()


func _attack(kind: int, tag: StringName = &"") -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.radius = 200.0
	d.length = 400.0
	d.width = 60.0
	d.move_tag = tag
	return d


func _vfx() -> SkillVfxData:
	var v := SkillVfxData.new()
	v.decal = PlaceholderTexture2D.new()
	v.strip = PlaceholderTexture2D.new()
	return v


func _table(tag: StringName, v: SkillVfxData) -> MoveVfxTable:
	var t := MoveVfxTable.new()
	t.moves[tag] = v
	MoveVfxTable.data_override = t
	return t


func test_table_holds_every_drawer_on_one_atlas() -> void:
	var t := load(MoveVfxTable.PATH) as MoveVfxTable
	assert_int(t.moves.size()).is_equal(DRAWERS.size())
	assert_bool(t.by_move).is_true()  # 기본 기술별
	var atlas: Texture2D = null
	for tag in DRAWERS:
		var v: SkillVfxData = t.moves.get(tag)
		assert_object(v).override_failure_message(String(tag)).is_not_null()
		assert_object(v.ramp).override_failure_message(String(tag)).is_null()  # 회색: 색은 군대가 입힌다
		var texs: Array = [v.strip] if STRIPS.has(tag) and tag != &"칼2" else [v.decal]
		if STRIPS.has(tag):
			assert_object(v.strip).override_failure_message(String(tag)).is_not_null()
		if tag == &"칼2":
			texs.append(v.strip)
		for tex: Texture2D in texs:
			assert_object(tex).override_failure_message(String(tag)).is_instanceof(AtlasTexture)
			var a := (tex as AtlasTexture).atlas
			if atlas == null:
				atlas = a
			assert_object(a).override_failure_message(String(tag)).is_same(atlas)  # 한 장 (그리기 묶임)


func test_move_art_is_grey() -> void:
	var img := (load("res://assets/vfx/moves/moves.png") as Texture2D).get_image()
	img.decompress()
	var worst := 0.0
	for y in range(0, img.get_height(), 7):
		for x in range(0, img.get_width(), 7):
			var c := img.get_pixel(x, y)
			if c.a > 0.2:
				worst = maxf(worst, maxf(maxf(absf(c.r - c.g), absf(c.g - c.b)), absf(c.r - c.b)))
	assert_float(worst).is_less(0.03)


func test_pick_order_own_then_move_then_army() -> void:
	var move := _vfx()
	_table(&"칼2", move)
	var army := _vfx()
	var fx := EnemyFxSet.new()
	fx.strike.assign([null, null, null, army, null, null, null])
	var d := _attack(KIND.CONE, &"칼2")
	assert_object(EnemyAttackFx.pick(d, fx, SLOT.STRIKE)).is_same(move)  # 군대 색 없으면 회색 그대로
	d.strike_vfx = _vfx()
	assert_object(EnemyAttackFx.pick(d, fx, SLOT.STRIKE)).is_same(d.strike_vfx)  # 제 칸이 먼저
	d.strike_vfx = null
	d.move_tag = &"없는 서랍"
	assert_object(EnemyAttackFx.pick(d, fx, SLOT.STRIKE)).is_same(army)
	assert_object(EnemyAttackFx.pick(_attack(KIND.CONE), fx, SLOT.STRIKE)).is_same(army)  # 번호 없음


func test_switch_by_shape_falls_back_to_army() -> void:
	var t := _table(&"칼2", _vfx())
	var army := _vfx()
	var fx := EnemyFxSet.new()
	fx.strike.assign([null, null, null, army, null, null, null])
	t.by_move = false  # 시험 스위치 '모양별'
	assert_object(EnemyAttackFx.pick(_attack(KIND.CONE, &"칼2"), fx, SLOT.STRIKE)).is_same(army)


func test_move_fills_only_its_main_slot() -> void:
	var move := _vfx()
	_table(&"칼1", move)
	var fx := EnemyFxSet.new()
	var aura := _vfx()
	fx.windup.assign([aura, aura, aura, aura, aura, aura, aura])
	var slam := _attack(KIND.SLAM, &"칼1")
	assert_object(EnemyAttackFx.pick(slam, fx, SLOT.WINDUP)).is_same(aura)  # 예고 꾸밈은 군대 그대로
	assert_object(EnemyAttackFx.pick(slam, fx, SLOT.IMPACT)).is_same(move)  # 내려찍기·충격파 = 맞닿음
	assert_object(EnemyAttackFx.pick(slam, fx, SLOT.STRIKE)).is_null()
	assert_int(EnemyAttackFx.move_slot(_attack(KIND.SHOCKWAVE))).is_equal(SLOT.IMPACT)
	for k in [KIND.CONE, KIND.CHARGE, KIND.THRUST, KIND.PULL, KIND.SHOOT]:
		assert_int(EnemyAttackFx.move_slot(_attack(k))).is_equal(SLOT.STRIKE)


func test_army_colour_tints_a_cached_copy() -> void:
	var move := _vfx()
	_table(&"원1", move)
	var fx := EnemyFxSet.new()
	fx.move_ramp = load("res://data/vfx/ramp/army_waegun.tres")
	var d := _attack(KIND.SHOOT, &"원1")
	var a := EnemyAttackFx.pick(d, fx, SLOT.STRIKE)
	assert_object(a).is_not_same(move)
	assert_object(a.ramp).is_same(fx.move_ramp)
	assert_object(a.decal).is_same(move.decal)
	assert_object(move.ramp).is_null()  # 표의 그림은 그대로 회색
	assert_object(EnemyAttackFx.pick(d, fx, SLOT.STRIKE)).is_same(a)  # 한 번 만들어 둠
	assert_float(a.ink_color(1.0, 1.0).g).is_greater_equal(0.5)  # 띠 켬 (셰이더가 군대 줄로 물들임)


func test_army_ramps_have_own_rows_and_no_red_or_gold() -> void:
	for a in ["waegun", "north", "garden"]:
		var fx := load("res://data/vfx/enemy/%s_fx.tres" % a) as EnemyFxSet
		var r := fx.move_ramp
		assert_object(r).override_failure_message(a).is_same(load("res://data/vfx/ramp/army_%s.tres" % a))
		assert_bool(VfxRamp.ALL.has(r.resource_path)).override_failure_message(a).is_true()
		assert_int(r.slot).is_greater_equal(VfxRamp.ARMY_SLOT)
		VfxRamp.deep_rows = PackedInt32Array([1, 1, 1, 1])
		assert_int(VfxRamp.atlas_row(r)).is_equal(r.slot * 2)  # 영웅 성장 단계를 따르지 않음
		VfxRamp.deep_rows = PackedInt32Array([0, 0, 0, 0])
		for c in r.gradient.colors:  # 빨강(예고 전용)·금(무력화 전용) 없음: 채도 있는 0~70°·335°~ 막음
			var warm := c.s > 0.3 and c.v > 0.25 and (c.h < 70.0 / 360.0 or c.h > 335.0 / 360.0)
			assert_bool(warm).override_failure_message("%s %s" % [a, c]).is_false()
	assert_int(VfxRamp.ROWS).is_equal(18)  # 셰이더 ink_decal의 18.0과 같이 (20.1: 광개토 왕관 칸 + 군대 칸 셋)


func test_leap_with_move_skips_the_landing_ring() -> void:
	var move := _vfx()
	_table(&"기2", move)
	var fx := EnemyFxSet.new()
	fx.landing = _vfx()
	var leap := _attack(KIND.SLAM, &"기2")
	leap.leap = true
	assert_object(EnemyAttackFx.move_pick(leap, fx, SLOT.IMPACT)).is_same(move)  # strike()는 이때 landing을 안 씀


func _attacks(e: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var todo: Array = [e.attack] + e.patterns
	for ph in e.phases:
		todo.append_array(ph.patterns)
	while not todo.is_empty():
		var d: EnemyAttackData = todo.pop_back()
		if d == null or out.has(d):
			continue
		out.append(d)
		todo.append(d.follow_up)
	return out


func test_hansan_trio_tags_match_their_shapes() -> void:
	var t := load(MoveVfxTable.PATH) as MoveVfxTable
	for id: String in HANSAN:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		var seen := {}
		for d in _attacks(e):
			if d.move_tag == &"":
				continue
			seen[d.move_tag] = true
			var v: SkillVfxData = t.moves.get(d.move_tag)
			var line := d.kind == KIND.CHARGE or d.kind == KIND.THRUST or d.kind == KIND.PULL
			assert_object(v.strip if line else v.decal).override_failure_message("%s %s" % [id, d.move_tag]).is_not_null()
		for tag: StringName in HANSAN[id]:
			assert_bool(seen.has(tag)).override_failure_message("%s %s" % [id, tag]).is_true()


func test_switch_is_in_test_settings() -> void:
	var found := false
	for it in (load(TestToggles.PATH) as TestTogglesData).items:
		if it.get("id") == &"move_fx":
			found = true
			assert_str(String(it["res"])).is_equal(MoveVfxTable.PATH)
			assert_bool(TestToggles._resolve(it["res"], it["prop"]).is_empty()).is_false()
	assert_bool(found).is_true()


func test_every_tagged_commander_move_matches_its_shape() -> void:
	# 다른 전장 서랍 (12-14): 중장·정예와 그 뽑기 기술의 move_tag는 표에 있고, 띠 꼴(돌진·찌르기·당김)은 strip, 나머지는 decal 그림이 있어야 한다.
	var t := load(MoveVfxTable.PATH) as MoveVfxTable
	var n := 0
	var paths: Array = []
	for dir in ["res://data/enemies/", "res://data/enemies/draw/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres"):
				paths.append(dir + f)
	for sub in DirAccess.get_directories_at("res://data/enemies/draw/"):
		for f in DirAccess.get_files_at("res://data/enemies/draw/%s/" % sub):
			if f.ends_with(".tres"):
				paths.append("res://data/enemies/draw/%s/%s" % [sub, f])
	for p: String in paths:
		var r := load(p)
		var list: Array[EnemyAttackData] = []
		if r is EnemyData:
			list = _attacks(r)
		elif r is EnemyAttackData:
			list = [r]
		for d in list:
			if d.move_tag == &"":
				continue
			n += 1
			var v: SkillVfxData = t.moves.get(d.move_tag)
			assert_object(v).override_failure_message("%s %s" % [p, d.move_tag]).is_not_null()
			if v == null:
				continue
			var line := d.kind == KIND.CHARGE or d.kind == KIND.THRUST or d.kind == KIND.PULL
			assert_object(v.strip if line else v.decal).override_failure_message("%s %s" % [p, d.move_tag]).is_not_null()
	assert_int(n).is_greater(200)  # 12-14: 250 (답 수는 behaviour 파일이라 안 셈)


## 서랍 번호를 단 적은 모두 군대 색이 있는 벌을 쓴다 (12-14: 중장 '강하게' 벌 *_mid_fx에 move_ramp가 빠져 회색으로 나옴).
func test_every_tagged_enemy_set_has_an_army_colour() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/enemies/"):
		var fname := f.trim_suffix(".remap")
		if not fname.ends_with(".tres"):
			continue
		var e := load("res://data/enemies/" + fname) as EnemyData
		if e == null or e.attack_fx == null:
			continue
		for d in _attacks(e):
			if d.move_tag != &"":
				n += 1
				assert_object(e.attack_fx.move_ramp).override_failure_message("%s %s" % [fname, e.attack_fx.resource_path]).is_not_null()
				break
	assert_int(n).is_greater_equal(3)  # 한산 셋 이상
	for a in ["waegun", "north", "garden"]:
		assert_object((load("res://data/vfx/enemy/%s_mid_fx.tres" % a) as EnemyFxSet).move_ramp).is_same(
			load("res://data/vfx/ramp/army_%s.tres" % a))
