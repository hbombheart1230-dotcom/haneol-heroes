extends GdUnitTestSuite
## 같이 싸우는 영웅 = 고른 영웅과 같은 설정 (사용자 12-10 "원정에서 부르는 함께 싸우는 영웅이 옛날 판이네 … 실 영웅이랑 얼라인"):
## 불려 온 세종을 세우고, 몸·기술 묶음·평타·그림 부품이 고른 영웅(같은 .tres)과 피해 배율 말고는 같은지,
## 부르기 기술이 고른 영웅이 쓰는 길(SkillFlow: 시전 동작 신호)로 나가는지 본다. 표: tools/shots/ally_compare.gd.

const YI := "res://data/heroes/yi_sun_sin.tres"
const SEJONG := "res://data/heroes/sejong.tres"
const BOSS := "res://data/enemies/jurchen_chieftain.tres"
## 일부러 다른 것: 피해 배율(ally_hit_scale), 모습 단계(판 성장), 사본 이름표.
const SKIP := ["vfx_level", "resource_path", "resource_name", "resource_local_to_scene", "script"]

var _sim: AllyBossSim
var _ally: AllyHero


func after_test() -> void:
	if _sim:
		_sim.ally = _ally
		_sim.free_all()
	_sim = null
	_ally = null
	BossSim.reset_globals()


func _load(path: String) -> HeroData:
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func _spawn() -> HeroData:
	var me := _load(YI)
	var home := _load(SEJONG)
	_sim = AllyBossSim.new(self)
	_sim.hero_override = me
	await _sim.setup(load(BOSS) as EnemyData, 7)
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin([me, home], me, &"gyeongbokgung_1433")).is_true()
	_ally = AllyHero.spawn_into(self, _sim.player, rules, true)
	assert_object(_ally).is_not_null()
	return home


## 피해가 아닌 저장 값이 같은지 (damage가 든 이름은 ally_hit_scale 배율이라 뺀다).
func _same_props(a: Object, b: Object, label: String) -> void:
	assert_object(a).override_failure_message(label).is_not_null()
	assert_str(a.get_script().resource_path).override_failure_message(label).is_equal(b.get_script().resource_path)
	for p in b.get_property_list():
		var n := String(p["name"])
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE) or n.contains("damage") or SKIP.has(n):
			continue
		var x: Variant = a.get(n)
		var y: Variant = b.get(n)
		if x is Resource and y is Resource and ((y as Resource).resource_path == "" or (y as Resource).resource_path.contains("::")):
			continue  # 안쪽 하위 자료는 판 사본 (RunBuild 깊은 사본, 기술·평타는 아래에서 따로)
		assert_that(x).override_failure_message("%s.%s" % [label, n]).is_equal(y)


func test_ally_hero_matches_the_player_setup() -> void:
	var home := await _spawn()
	var h := _ally.body.hero
	assert_object(h).is_not_same(home)
	assert_object(h.kit.charge).is_not_same(home.kit.charge)  # 판 사본 (RunBuild 깊은 사본)
	_same_props(h, home, "hero")
	_same_props(h.attack, home.attack, "attack")
	for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
		_same_props(h.kit.get(slot), home.kit.get(slot), "kit.%s" % slot)
	assert_object(_ally.caster.kit).is_same(h.kit)  # 기술·평타가 사본을 쓴다
	assert_object(_ally.attack.data).is_same(h.attack)
	assert_float(_ally.body.move_speed).is_equal(home.move_speed)
	assert_float(_ally.body.dash_distance).is_equal(home.dash_distance)
	for c in _sim.player.get_children():  # 몸 부품 (그림·체력·평타·기술): 같은 스크립트
		if c.name in ["ContactSensor", "Camera2D", PlayerGuard.NODE_NAME]:
			continue  # 맞지 않는 동료·카메라 없음·막기 없음
		var mine := _ally.body.get_node_or_null(NodePath(c.name))
		assert_object(mine).override_failure_message(String(c.name)).is_not_null()
		assert_object(mine.get_script()).override_failure_message(String(c.name)).is_same(c.get_script())


## 부르기 기술은 고른 영웅이 기술을 쓰는 길로: 시전 동작 신호(skill_started → 몸 동작), 지금 기술(최종 단계).
func test_summon_skill_goes_through_the_player_cast_path() -> void:
	var home := await _spawn()
	var got: Array = []
	_ally.caster.skill_started.connect(func(slot: SkillCaster.Slot, d: SkillDef) -> void: got.append([slot, d]))
	for i in 3:
		_ally.step(BossSim.DT, i * BossSim.DT, _sim.enemies())
	assert_int(got.size()).is_equal(1)
	assert_int(got[0][0]).is_equal(SkillCaster.Slot.CHARGE)
	var d: SkillDef = got[0][1]
	assert_str(d.display_name).is_equal(home.kit.charge.display_name)
	assert_str(d.get_script().resource_path).is_equal(home.kit.charge.get_script().resource_path)
	assert_int(d.vfx_level).is_equal(_ally.rules.entry.final_level)
	assert_int(_ally.caster.runs.list.size()).is_greater(0)  # 진행은 caster가 굴린다 (고른 영웅과 같게)


## 판 밖 성장은 그 영웅 자신 몫만 (판 전체 값은 고른 영웅 것 그대로).
func test_growth_apply_hero_leaves_run_globals() -> void:
	HeroGrowth.run_damage_mult = 1.25
	SkillGrowthData.top_open = true
	var b := RunBuild.new()
	b.hero = _load(SEJONG).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
	GrowthApply.apply_hero(b, 3)
	assert_float(HeroGrowth.run_damage_mult).is_equal(1.25)
	assert_bool(SkillGrowthData.top_open).is_true()
	GrowthApply.reset()
