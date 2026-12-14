extends GdUnitTestSuite
## 무대 색 맞추기 (EnemyToneData, 12-14 묵포공): 넣은 적만 켜지고, 3D·구운 그림 재질 둘 다 같은 값이 들어가며,
## 빨강(예고 전용)·금색(무력화 전용)을 몸에 칠하지 않는다. 넣지 않은 적은 예전 그대로 (tone_on 꺼짐).

const SQUIRREL := "res://data/enemies/mukpodo_squirrel.tres"


func _live(d: EnemyData) -> ShaderMaterial:
	var l := load("res://data/live3d/mukpodo_squirrel.tres") as Live3DHeroData
	return EnemySprite3D.material_for(d, l, null)


func test_squirrel_tone_on_both_paths() -> void:
	var d := load(SQUIRREL) as EnemyData
	assert_object(d.tone).is_not_null()
	var t := d.tone
	for m: ShaderMaterial in [_live(d), EnemyLook.material_for(d)]:
		assert_bool(m.get_shader_parameter("tone_on") == true).is_true()
		assert_float(float(m.get_shader_parameter("tone_sat"))).is_equal_approx(t.saturation, 0.001)
		assert_float(float(m.get_shader_parameter("tone_shadow"))).is_equal_approx(t.shadow, 0.001)
		assert_float(float(m.get_shader_parameter("ink_outline_px"))).is_equal_approx(t.ink_outline_px, 0.001)


## 묵포공 값: 채도를 반 아래로 (먹 무대), 붉은 복면은 먹색으로 덮는다.
func test_squirrel_values_are_ink() -> void:
	var t := (load(SQUIRREL) as EnemyData).tone
	assert_float(t.saturation).is_less(0.5)
	assert_float(t.cloth_mix).is_greater(0.9)
	assert_float(t.shadow).is_greater(0.3)


## 바꾸는 색 셋 모두 빨강·금색이 아니다 (채도 낮은 먹 쪽, 또는 붉은 기·노란 기가 강하지 않음).
func test_no_red_or_gold_in_tone_colors() -> void:
	var t := (load(SQUIRREL) as EnemyData).tone
	for c: Color in [t.cloth_color, t.warm_color, t.shadow_color]:
		var red := c.s > 0.45 and (c.h < 0.05 or c.h > 0.93)
		var gold := c.s > 0.45 and c.h > 0.08 and c.h < 0.17
		assert_bool(red or gold).override_failure_message("tone color %s" % c).is_false()


## 넣지 않은 적은 그대로 (셰이더 기본 tone_on = false).
func test_other_enemy_untouched() -> void:
	var d := (load(SQUIRREL) as EnemyData).duplicate() as EnemyData
	d.tone = null
	var m := _live(d)
	assert_bool(m.get_shader_parameter("tone_on") == true).is_false()
	var o := load("res://data/enemies/mk_beast.tres") as EnemyData
	assert_object(o.tone).is_null()
	assert_bool(EnemyLook.material_for(o).get_shader_parameter("tone_on") == true).is_false()


## 묵포공 걷기 (12-14): 3D 'run'은 옮겨 손질한 Lean_Forward_Sprint와 그 보폭 185.5px/s.
## 굽기 작업(tools/bake/jobs)의 run은 시트 굽기용(Walk_Fight_Forward) 그대로라, 다시 포장(pack_model sync)하면
## 이 동작·고개 들기가 사라진다 — 그때 이 시험이 막는다.
func test_squirrel_run_clip_pinned() -> void:
	var l := load("res://data/live3d/mukpodo_squirrel.tres") as Live3DHeroData
	assert_str(String(l.clip("run").get("file", ""))).is_equal("res://assets/live3d/mukpodo_squirrel/anims/leanforwardsprint.res")
	assert_float(l.run_px_per_sec).is_equal_approx(185.5, 0.01)
	var move := (load(SQUIRREL) as EnemyData).move_speed
	assert_float(move / l.run_px_per_sec).is_less(1.6)  # 재생 상한(EnemySprite3D.run_rate) 안: 발이 미끄러지지 않게
