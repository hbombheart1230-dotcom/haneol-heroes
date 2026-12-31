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


## 기마 다섯 (12-29 사용자 "기마병 중장들 너무 칙칙해"): 색 맞추기가 켜져 있고 검게 누르지 않으며, 대비로 어두운 쪽을 더 누르지 않는다.
const RIDERS: Array[String] = ["yodong_rider", "gu_yan_rider", "fg_rider", "manchuria_ring_rider", "yodong_ring_rider", "fg_ring_rider"]


func test_riders_are_lifted_not_blackened() -> void:
	for id in RIDERS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(d.tone).override_failure_message(id).is_not_null()
		assert_float(d.tone.shadow).override_failure_message(id).is_equal(0.0)
		assert_float(d.tone.lift).override_failure_message(id).is_greater(0.0)
		assert_float(d.body_contrast).override_failure_message(id).is_less_equal(1.05)
		var path := "res://data/live3d/%s.tres" % id
		if ResourceLoader.exists(path):
			var l := load(path) as Live3DHeroData
			assert_float(float(l.ink["wash_amount"])).override_failure_message(id).is_less_equal(0.2)
			var m := EnemySprite3D.material_for(d, l, null)
			assert_float(float(m.get_shader_parameter("tone_sat"))).override_failure_message(id).is_equal_approx(d.tone.saturation, 0.001)


## 객귀 말만 따로 칠한다 (밤색 몸·먹빛 갈기): 같은 몸을 쓰는 모용 기마의 말 그림은 그대로.
func test_ghost_horse_has_its_own_coat() -> void:
	var coats := {}
	for id: String in ["yodong_rider", "gu_yan_rider"]:
		var l := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		var n: Node = auto_free((load(l.model_path) as PackedScene).instantiate())
		var m := (n.find_child("Horse", true, false) as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		assert_int(m.cull_mode).is_equal(BaseMaterial3D.CULL_DISABLED)
		coats[id] = m.albedo_texture.resource_path.get_file()
	assert_dict(coats).is_equal({"yodong_rider": "horse_albedo.png", "gu_yan_rider": "ghost_horse_albedo.png"})


## 먹 테두리를 얇게 하려고 우두머리 테두리 폭을 줄이지 않는다: 치기 직전 호박 테가 그 폭으로 선다 (독립 검토 12-29). 바깥 먹선(line_px)만 가늘게.
func test_riders_keep_the_amber_strike_band() -> void:
	for id: String in ["yodong_rider", "gu_yan_rider", "fg_rider"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var m := EnemySprite3D.material_for(d, load("res://data/live3d/%s.tres" % id) as Live3DHeroData, null)
		assert_float(float(m.get_shader_parameter("ink_outline_px"))).override_failure_message(id).is_greater_equal(BossInk.data().outline(1).x)


## 고리 기마의 색을 고쳐도 갈로한 필살의 말 떼는 그대로 (독립 검토 12-29).
func test_herd_contrast_is_its_own() -> void:
	assert_float((load("res://data/vfx/pilsal/galohan_herd.tres") as StampedeData).contrast).is_equal_approx(1.2, 0.001)
