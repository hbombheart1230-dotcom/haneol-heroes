extends GdUnitTestSuite
## 같이 싸우기 영웅이 2D로 그려지면 준비될 때 시트 전체를 미리 읽는다 (누르는 틀에 읽으면 끊김, Codex 15.1). 3D면 잔상 한 장만.


func test_heroes_with_models_are_3d_and_unknown_ones_are_2d() -> void:
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	assert_bool(HomeSummonButton._ally_is_3d(yi)).is_equal(Live3DSwitch.enabled())
	var fake := yi.duplicate() as HeroData
	fake.id = &"no_such_hero_3d"
	assert_bool(HomeSummonButton._ally_is_3d(fake)).is_false()


const HS := preload("res://tests/test_home_summon.gd")
var _mains: Array = []


func after_test() -> void:
	for m in _mains:
		if is_instance_valid(m):
			m.queue_free()
	_mains.clear()


## 순신 판(한산)에서 광개토로 싸울 때 불려 올 영웅 = 순신. home 영웅을 시트 사본으로 바꿔 끼워 읽힌 그림을 센다.
func _begin_with_home(home: HeroData) -> HomeSummonButton:
	var m := HS.FakeMain.new()
	_mains.append(m)
	m.heroes = [home, load("res://data/heroes/gwanggaeto.tres")]
	m.stage = load("res://data/stages/hansan_1592.tres")
	m.stage_id = &"hansan_1592"
	m.player = Player.new()
	var h := Health.new()
	h.name = "Health"
	m.player.add_child(h)
	m.player.hero = m.heroes[1]
	m.spawner = EnemySpawner.new()
	m.add_child(m.spawner)
	m.add_child(m.player)
	m.hud = Control.new()
	m.add_child(m.hud)
	add_child(m)
	m.spawner.set_physics_process(false)
	m.player.set_physics_process(false)
	var b := HomeSummonButton.attach(m)
	b.begin()
	return b


func _home_copy(id: StringName) -> HeroData:
	var h := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate() as HeroData
	h.id = id
	h.sprite_sheet = h.sprite_sheet.duplicate() as SpriteSheetSet
	return h


func _loaded(s: SpriteSheetSet) -> int:
	var n := 0
	for t in s._loaded:
		n += int(t != null)
	return n


## 2D로 그려질 영웅이면 begin 뒤 시트 그림이 다 읽혀 있다 (누르는 틀에 읽지 않게).
func test_2d_ally_sheet_is_fully_loaded_at_begin() -> void:
	var home := _home_copy(&"yi_sun_sin")
	var was: Variant = ProjectSettings.get_setting(Live3DSwitch.SETTING, false)
	ProjectSettings.set_setting(Live3DSwitch.SETTING, false)  # 3D를 끄면 모든 영웅이 2D (구운 그림)
	var b := _begin_with_home(home)
	ProjectSettings.set_setting(Live3DSwitch.SETTING, was)
	assert_bool(b.offered).is_true()
	assert_object(b.rules.home).is_same(home)
	assert_int(_loaded(home.sprite_sheet)).is_equal(home.sprite_sheet.texture_paths.size())


## 3D 영웅이면 잔상이 쓸 동작의 그림만 (내닫기 잔상 + 12-11 순간이동 잔상 예열 HeroGhostAnims) — 시트 전체는 안 읽는다.
## (12-04엔 내닫기 한 장뿐이라 1을 기대했다. 12-11 예열 뒤 순신은 넷, 메인 OK 12-15로 기대값을 잔상 동작이 걸친 시트 수로.)
func test_3d_ally_loads_only_the_dash_frame_sheet() -> void:
	if not Live3DSwitch.enabled():
		return
	var home := _home_copy(&"yi_sun_sin")
	var b := _begin_with_home(home)
	assert_bool(b.offered).is_true()
	var sheet := home.sprite_sheet
	var want := {}
	for a in HeroGhostAnims.anims(home):
		var i := sheet.anim_names.find(a)
		if i >= 0:
			want[i] = true
	assert_int(want.size()).is_greater(0)
	assert_int(want.size()).is_less(sheet.texture_paths.size())  # 시트 전체가 아님
	assert_int(_loaded(sheet)).is_equal(want.size())
	for i in sheet.texture_paths.size():  # 그 밖의 시트는 읽지 않음
		assert_bool(sheet.is_loaded(i)).override_failure_message("sheet %d (%s) loaded but no afterimage uses it" % [i, sheet.anim_names[i]]).is_equal(want.has(i))
