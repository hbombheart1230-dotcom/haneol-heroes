extends GdUnitTestSuite
## 메모리 다이어트 (12-24): 안 쓰는 그림은 읽지 않고, 다 쓴 그림은 놓는다. 화면은 그대로.

const COMMANDER := "res://data/enemies/waegun_commander.tres"  # 3D 몸, 3D로 쓰러짐
const SOLDIER := "res://data/enemies/waegun_soldier.tres"  # 구운 그림
const ENEMY := preload("res://scenes/enemy.tscn")


func _loaded(s: SpriteSheetSet) -> bool:
	return range(s.texture_count()).any(func(i: int) -> bool: return s.is_loaded(i))


## 3D로 싸우고 3D로 쓰러지는 대장의 구운 시트(50MB)는 판 시작에 읽지 않는다. 2D 졸병 것은 읽는다.
func test_stage_start_skips_sheets_of_3d_bodies() -> void:
	var boss := load(COMMANDER) as EnemyData
	assert_bool(EnemySprite3D.sheetless(boss)).is_true()
	assert_bool(EnemySprite3D.sheetless(load(SOLDIER))).is_false()
	boss.sprite_sheet.release()
	SheetPreload.stage(load("res://data/stages/hansan_1592.tres"))
	assert_bool(_loaded(boss.sprite_sheet)).is_false()
	assert_bool((load(SOLDIER) as EnemyData).sprite_sheet.is_loaded(0)).is_true()
	SheetPreload.stage(null)


## 그 대장이 실제로 나와 여러 동작을 해도 구운 시트를 읽지 않는다 (읽으면 싸움 중에 멈춘다).
func test_spawning_a_3d_commander_never_reads_its_sheet() -> void:
	var d := load(COMMANDER) as EnemyData
	d.sprite_sheet.release()
	var e: Enemy = ENEMY.instantiate()
	e.data = d
	add_child(e)
	await get_tree().physics_frame
	assert_object(EnemySprite3D.rig_of(e)).is_not_null()
	for anim in ["run", "attack", "hit", "shout"]:
		if d.sprite_sheet.has_anim(anim):
			EnemySprite3D.sync(e, anim, Vector2.LEFT, false)
	assert_bool(_loaded(d.sprite_sheet)).is_false()
	e.free()


## 이야기 그림은 이야기 화면만 읽는다: 자료를 따라가는 예열이 건드려도 올라오지 않고, 닫으면 놓는다.
func test_story_pictures_load_only_for_the_story() -> void:
	var story := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).story
	for s in story.slides:
		s.drop()
	FxWarmup.collect([load("res://data/heroes/yi_sun_sin.tres")])
	TextWarm.skill_texts(load("res://data/heroes/yi_sun_sin.tres"), Feedback.feel_data().impact_data())
	var path := story.slides[0].image_path
	assert_str(path).is_not_empty()
	assert_bool(ResourceLoader.has_cached(path)).is_false()
	var view: StoryIntro = auto_free(StoryIntro.new())
	add_child(view)
	view.open(story)
	assert_bool(ResourceLoader.has_cached(path)).is_true()
	view.finish()
	assert_bool(ResourceLoader.has_cached(path)).is_false()


## 다음 구역 그림을 부탁만 하고 판이 끝나도 엔진에 남지 않는다 (한 전장에 18MB씩 쌓이던 것).
func test_unused_zone_picture_is_dropped_with_the_run() -> void:
	var path := "res://assets/backgrounds/manchuria_palisade.png"
	if ResourceLoader.has_cached(path):
		return  # 다른 시험이 쥐고 있으면 볼 수 없다
	var pre := ZonePreload.new()
	pre.request(path)
	pre = null
	for i in 3:
		await get_tree().process_frame
	assert_bool(ResourceLoader.has_cached(path)).is_false()
	assert_int(ResourceLoader.load_threaded_get_status(path)).is_equal(ResourceLoader.THREAD_LOAD_INVALID_RESOURCE)
