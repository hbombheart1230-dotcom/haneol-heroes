extends GdUnitTestSuite
## 시트 그림은 처음 쓸 때 읽는다 (SpriteSheetSet.texture_paths, 끊김 12-04): 영웅·다른 전장 적 자료를 읽어도 그 그림이 오르지 않고,
## 판 시작 때 그 전장 적 그림만 미리 읽는다 (SheetPreload). 그리는 칸은 전과 같은 그림·자리.

const HANSAN := "res://data/stages/hansan_1592.tres"


func _all_sheet_files() -> Array:
	var out: Array = []
	var todo := ["res://assets"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres") and FileAccess.get_file_as_string(dir.path_join(f)).contains('script_class="SpriteSheetSet"'):
				out.append(dir.path_join(f))
		for d in DirAccess.get_directories_at(dir):
			todo.append(dir.path_join(d))
	return out


## 구운 시트는 모두 경로 꼴 (그림을 바로 물면 자료를 읽을 때 GPU에 오른다). 굽기 뒤 옛 꼴이면 tools/art/sheets_to_paths.py.
func test_every_baked_sheet_uses_paths() -> void:
	var files := _all_sheet_files()
	assert_int(files.size()).is_greater(20)
	for path: String in files:
		var s := load(path) as SpriteSheetSet
		assert_bool(s.textures.is_empty()).override_failure_message("%s: textures 대신 texture_paths" % path).is_true()
		assert_int(s.texture_paths.size()).is_equal(s.anim_names.size())
		for p in s.texture_paths:
			assert_bool(ResourceLoader.exists(p)).override_failure_message(p).is_true()


## 한 칸 그림은 build_sprite_frames의 그 칸과 같은 그림·같은 자리.
func test_frame_texture_matches_built_frames() -> void:
	var s := load("res://assets/sprites/waegun_soldier/waegun_soldier.tres") as SpriteSheetSet
	var sf := s.build_sprite_frames()
	for anim in ["run", "death"]:
		for d in [0, 3, 7]:
			for f in [0, s.frame_count(anim) - 1]:
				var a := sf.get_frame_texture(StringName("%s_%d" % [anim, d]), f) as AtlasTexture
				var b := s.frame_texture(anim, d, f)
				assert_object(b.atlas).is_same(a.atlas)
				assert_that(b.region).is_equal(a.region)
	assert_object(s.frame_texture("없음", 0, 0)).is_null()


## 한산 판 시작에 읽는 시트: 그 전장 적(왜군)만, 영웅 시트·다른 전장 적은 없다.
func test_preload_collects_only_this_stage_enemies() -> void:
	var st := load(HANSAN) as StageTheme
	var sheets := SheetPreload.collect(st)
	assert_int(sheets.size()).is_greater_equal(4)
	var guests := {}  # 어려움·지옥 객귀(다른 시대 적장, 12-08)는 다른 세력 그림이라 따로 센다
	for d: EnemyData in StageGuests.candidates(st.waves):
		if d.sprite_sheet:
			guests[d.sprite_sheet.resource_path] = true
	for s: SpriteSheetSet in sheets:
		if not guests.has(s.resource_path) and not s.resource_path.contains("/ny_drum_signal/"):  # 북 신호수는 노량과 같은 몸 (왜군, 12-22)
			assert_str(s.resource_path).contains("/waegun_")


## 옛 꼴(그림을 바로 문 시트)도 그대로 그린다 (손으로 만든 시트·시험).
func test_old_style_textures_still_work() -> void:
	var s := SpriteSheetSet.new()
	var img := Image.create(64, 64 * 8, false, Image.FORMAT_RGBA8)
	s.frame_size = 64
	s.anim_names = PackedStringArray(["idle"])
	s.textures = [ImageTexture.create_from_image(img)]
	s.frame_counts = PackedInt32Array([1])
	s.fps = PackedFloat32Array([6.0])
	s.loops = [true]
	assert_int(s.texture_count()).is_equal(1)
	assert_object(s.texture(0)).is_same(s.textures[0])
	assert_int(s.build_sprite_frames().get_frame_count(&"idle_7")).is_equal(1)


## 전장이 바뀌면 지난 전장에만 있던 시트는 그림을 놓고, 이번 전장 시트는 읽어 둔다.
func test_stage_change_releases_previous_stage_sheets() -> void:
	var hansan := load(HANSAN) as StageTheme
	var manchuria := load("res://data/stages/manchuria_395.tres") as StageTheme
	SheetPreload.stage(hansan)
	var waegun: SpriteSheetSet = SheetPreload.collect(hansan).filter(func(x: SpriteSheetSet) -> bool: return x.resource_path.contains("/waegun_"))[0]  # 객귀 그림은 만주와 겹칠 수 있음
	assert_bool(waegun._loaded.is_empty()).is_false()
	SheetPreload.stage(manchuria)
	assert_bool(waegun._loaded.is_empty()).is_true()
	for s: SpriteSheetSet in SheetPreload.collect(manchuria, true):  # 구운 그림을 안 쓰는 3D 적은 빼고 (12-24, test_memory_diet)
		assert_int(s._loaded.size()).is_equal(s.texture_paths.size())
	SheetPreload.stage(null)  # 다른 시험에 남기지 않게


## 영웅 내닫기 잔상 그림은 그 동작 하나만 읽는다 (시트 전체가 아니라).
func test_warm_dash_cuts_cells_and_keeps_no_sheet_loaded() -> void:
	var h := (load("res://data/heroes/sejong.tres") as HeroData).duplicate() as HeroData
	h.sprite_sheet = (h.sprite_sheet.duplicate() as SpriteSheetSet)
	DashLookFx.warm(h)
	var n := 0
	for t in h.sprite_sheet._loaded:
		n += int(t != null)
	assert_int(n).is_equal(0)  # 시트 그림은 올려 두지 않는다 (잔상 칸만 잘라 둔다)
	assert_bool(h.sprite_sheet._cells.is_empty()).is_equal(h.dash_look == null)


## 조작 안내 연습 상대 그림은 안내 자료에서 닿는다 (판 시작 미리 읽기는 전장 자료만 본다).
func test_tutorial_practice_sheets_are_reachable() -> void:
	var tut := load("res://data/tutorial/controls.tres") as Resource
	assert_int(SheetPreload.collect(tut).size()).is_greater(0)


## 영웅을 바꾸면 앞 영웅 시트 그림을 놓는다 (한 판에 여러 번 바꿔도 쌓이지 않게).
func test_hero_change_releases_previous_hero_sheet() -> void:
	var a := (load("res://data/heroes/sejong.tres") as HeroData).duplicate() as HeroData
	a.sprite_sheet = a.sprite_sheet.duplicate() as SpriteSheetSet
	var b := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate() as HeroData
	b.sprite_sheet = b.sprite_sheet.duplicate() as SpriteSheetSet
	var p: Player = auto_free(Player.new())
	p.hero = a
	var view: PlayerView = auto_free(PlayerView.new())
	view.player = p
	view._sheet = a.sprite_sheet
	a.sprite_sheet.texture(0)
	assert_bool(a.sprite_sheet._loaded.is_empty()).is_false()
	p.hero = b
	view.refresh()
	assert_bool(a.sprite_sheet._loaded.is_empty()).is_true()
