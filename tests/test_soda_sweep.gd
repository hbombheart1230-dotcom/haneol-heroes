extends GdUnitTestSuite
## 소다 (12-23): 해적칼 쓸기에 초승달 그림·긁힌 자국 없음 (띠는 test_flow_ribbon), 낮은 불길 자료(soda_floor)는 섞은 항아리와 함께 켤 때까지 게임에 안 걸림. 판정·피해·시간은 그대로.


func _fxset() -> EnemyFxSet:
	return load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet


func test_sweep_has_no_picture() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 310.0
	assert_object(EnemyAttackFx.pick(d, _fxset(), EnemyFxSet.Slot.STRIKE)).is_null()
	assert_bool(_fxset().element.mark_cone).is_false()


func test_floor_flames_fit_the_patch_and_wait() -> void:
	var fl := load("res://data/vfx/flow/soda_floor.tres") as FlowFlamesData
	var d := load("res://data/enemies/patch/soda_burning_deck.tres") as GroundPatchData
	assert_float(d.radius).is_equal(105.0)
	assert_float(d.hurt_frac).is_equal(0.015)
	assert_float(d.duration).is_equal(5.0)
	for row in fl.rows:
		for p in FlowFlames.ends(d.radius, row, 5.0):
			assert_float(p.length()).is_equal_approx(d.radius, 0.1)  # 두 끝 = 판정 끝
	for f in DirAccess.get_files_at("res://data/enemies/patch"):
		var o := load("res://data/enemies/patch/" + f.trim_suffix(".remap")) as GroundPatchData
		if o:
			assert_object(o.flame).override_failure_message(f).is_null()
