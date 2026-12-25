extends GdUnitTestSuite
## 끝없는 싸움 시트 놓기 (12-25 S20: 시간이 갈수록 33종 시트가 쌓여 메모리가 올랐다): 이번 바퀴에 없는 지난 바퀴 졸병의 시트는
## 정적 SpriteFrames 캐시에서 빠지고, 이번 바퀴가 같이 쓰는 시트는 남는다.

const FIELD := "res://data/stages/survival_field.tres"


func _sheet_key(d: EnemyData) -> String:
	return d.sprite_sheet.resource_path if d.sprite_sheet.resource_path != "" else str(d.sprite_sheet.get_instance_id())


func test_dropped_round_sheet_leaves_the_cache() -> void:
	var pool: PackedStringArray = (load(FIELD) as StageTheme).survival.pool
	var a: EnemyData = null
	var b: EnemyData = null
	for p in pool:  # 시트가 서로 다른 두 졸병
		var d := load(p) as EnemyData
		if d == null or d.sprite_sheet == null:
			continue
		if a == null:
			a = d
		elif d.sprite_sheet != a.sprite_sheet:
			b = d
			break
	assert_object(b).is_not_null()
	a.sprite_sheet.shared_sprite_frames()
	b.sprite_sheet.shared_sprite_frames()
	var ld := SurvivalLoad.new()
	ld.hold([a.resource_path])
	ld.hold([b.resource_path])  # 지난 바퀴(a)가 놓을 차례에 오른다
	ld.drop_step()
	assert_bool(SpriteSheetSet._cache.has(_sheet_key(a))).is_false()
	assert_bool(SpriteSheetSet._cache.has(_sheet_key(b))).is_true()  # 이번 바퀴 것은 남는다


func test_drop_step_with_nothing_queued_is_harmless() -> void:
	var ld := SurvivalLoad.new()
	ld.drop_step()
	assert_int(ld.held_count()).is_equal(0)
