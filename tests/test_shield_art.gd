extends GdUnitTestSuite
## 방패병 구운 그림 (tools/bake/make_shield_jobs.py): 동작 칸이 다 있고, 방패 자리 계산.

const GRUNTS := ["shield_wa_56", "shield_wa_69", "shield_north", "shield_biryeo"]
const KEYS := ["idle", "run", "attack", "guard", "break", "hit", "death"]
## 방패병은 넘어지지 않아(슈퍼아머·무게 등급 넘어짐 없음) 쓰는 방패병 시트엔 down을 싣지 않는다 (test_sprites 안 넘어지는 적 규칙). 안 쓰는 69판은 굽힌 그대로.
const NO_DOWN := ["shield_wa_56", "shield_north", "shield_biryeo"]


func _sheet(id: String) -> SpriteSheetSet:
	return load("res://assets/sprites/%s/%s.tres" % [id, id]) as SpriteSheetSet


func test_shield_grunts_have_every_clip() -> void:
	for id in GRUNTS:
		var s := _sheet(id)
		assert_object(s).override_failure_message(id).is_not_null()
		for key in KEYS:
			assert_bool(s.has_anim(key)).override_failure_message("%s %s" % [id, key]).is_true()
		assert_bool(s.has_anim("down")).override_failure_message("%s down" % id).is_equal(not NO_DOWN.has(id))


func test_shield_pushes_out_and_falls() -> void:
	var hold := ShieldProp.offsets("hold", 0.5, 0.4, 1.0)
	assert_float(ShieldProp.offsets("push", 0.5, 0.4, 1.0).x).is_greater(hold.x + 0.3)
	assert_float(ShieldProp.offsets("push", 0.0, 0.4, 1.0).x).is_equal_approx(hold.x, 0.001)
	var broke := ShieldProp.offsets("break", 1.0, 0.4, 1.0)
	assert_float(broke.y).is_less(hold.y)
	assert_float(broke.z).is_greater(1.0)


## 무너진 방패병은 눕지 않는다 (12-30 사용자 "들어 눕는건 뭐야"): 돌지도 뜨지도 않고, 누운 칸(death 3번째 뒤)을 쓰지 않으며, 끝에는 도로 선다.
func test_a_fallen_shieldman_kneels_instead_of_lying_down() -> void:
	var d := ShieldMarch.DATA
	assert_int(d.fall_cells.size()).is_equal(d.fall_anims.size())
	assert_int(d.fall_until.size()).is_equal(d.fall_anims.size())
	for id in d.fall_ids:
		var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
		e.data = load("res://data/enemies/%s.tres" % id)
		add_child(e)
		e.set_physics_process(false)
		assert_bool(e.reaction.knock_down(Feedback.feel_data().impact_data())).override_failure_message(id).is_true()
		var names := {}
		while e.reaction.is_down():
			EnemySprite.update(e, false)
			var cell := String(e.sprite.animation).get_slice("_", 0)
			names[cell] = true
			assert_float(e.sprite.rotation).is_equal(0.0)
			assert_float(e.reaction.down_left if e.sprite.position.y < e.data.sprite_offset.y * EnemySprite.look(e) - 1.0 else 0.0).is_equal(0.0)
			assert_int(e.sprite.frame).is_equal(ShieldPose.fall(e)[1])
			if cell == "death":
				assert_int(e.sprite.frame).is_less(3)
			EnemySprite.start_hit(e)  # 꿇은 채 맞아도 그 칸 그대로 (개별 멈춤 동안 선 그림이 비치지 않게)
			assert_str(String(e.sprite.animation).get_slice("_", 0)).is_equal(cell)
			e.reaction.tick(1.0 / 60.0)
		assert_bool(names.has("death")).is_true()
		assert_array(ShieldPose.fall(e)).is_empty()
