extends GdUnitTestSuite
## 왜구 궁수 구운 그림 (tools/bake/make_wako_jobs.py): 졸병 동작이 다 있다.


func test_wako_archer_has_every_clip() -> void:
	var s := load("res://assets/sprites/tsushima_archer/tsushima_archer.tres") as SpriteSheetSet
	for key in ["idle", "run", "attack", "hit", "down", "fly", "death"]:
		assert_bool(s.has_anim(key)).override_failure_message(key).is_true()


func test_bow_prop_is_built_from_rods() -> void:
	var bow: Node3D = auto_free(ShieldProp.make({"shape": "bow", "height": 1.0}))
	assert_int(bow.get_child_count()).is_equal(7)  # 휜 살 여섯 + 시위
