extends GdUnitTestSuite
## 우두머리·중간 우두머리 먹 테두리 + 발밑 먹 고리 (BossInk, data/feel/boss_ink.tres, 알파 시험 의견 0.4.3):
## 등급(우두머리 > 중간 > 0), 구운 그림·3D 같은 값, 먹색(붉은 인주 아님), 예고 중 고리 옅게.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := "res://data/enemies/waegun_commander.tres"
const MID := "res://data/enemies/waegun_gunner_captain.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const SHADERS := ["res://shaders/enemy_rim.gdshader", "res://shaders/enemy_live_body.gdshaderinc"]


## 전장이 남긴 겉모습 전역 값(또렷하게·등급 사다리)을 비운다: 등급 사다리는 지금 구운 재질에만 들어가 (3D는 19.2)
## 켜진 채 남으면 구운·3D 비교가 앞 시험 순서에 따라 갈린다 (19.1.1 lane 48440783643).
func before_test() -> void:
	EnemyLook.clarity = null
	EnemyLook.tier_look = null


func after_test() -> void:
	EnemyLook.clarity = null
	EnemyLook.tier_look = null


func test_tiers_boss_mid_and_plain() -> void:
	assert_int(BossInk.tier(load(BOSS))).is_equal(2)
	assert_int(BossInk.tier(load(MID))).is_equal(1)
	assert_int(BossInk.tier(load(SOLDIER))).is_equal(0)
	for p in ["res://data/enemies/boss_general.tres", "res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]:
		assert_int(BossInk.tier(load(p))).override_failure_message(p).is_equal(2)


## 고리는 우두머리가 중간 우두머리보다 진하고 두껍다, 일반 적은 없음.
## 먹 테두리: 2026-11-30 "먹 테두리 별로야, 끄자"(우두머리 3px 굵은 테)로 껐다가, 2026-12-03 사용자 OK "기술 효과 속에서도 적이 떠 보이게
## 모든 적(졸병~우두머리)에 얇은 먹 윤곽" → 모든 단계 같은 얇은 윤곽 (2px 이하, 굵은 테로 돌아가지 않게).
func test_boss_is_stronger_than_mid_and_plain_has_none() -> void:
	var d := BossInk.data()
	assert_str(d.resource_path).is_equal(BossInk.DATA_PATH)
	for tier in [0, 1, 2]:
		var o := d.outline(tier)
		assert_float(o.x).override_failure_message("tier %d px" % tier).is_between(0.5, 2.0)
		assert_float(o.y).override_failure_message("tier %d alpha" % tier).is_between(0.3, 1.0)
	assert_float(d.ring(2).y).is_greater(d.ring(1).y)
	assert_float(d.ring(2).z).is_greater(d.ring(1).z)
	assert_float(d.ring(0).y).is_equal(0.0)


## 값은 데이터에 (Codex c955ced7): boss_ink.tres가 내보내는 값을 모두 적어 둔다 (스크립트 기본값에만 기대지 않게).
func test_every_value_is_written_in_the_tres() -> void:
	var src := FileAccess.get_file_as_string(BossInk.DATA_PATH)
	for p in BossInkData.new().get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["usage"] & PROPERTY_USAGE_STORAGE:
			assert_bool(src.contains("\n%s = " % p["name"])).override_failure_message(String(p["name"])).is_true()


## 먹색: 어둡고 붉은 기가 없다 (붉은 인주는 적 위험 표시 몫).
func test_outline_is_dark_ink_not_red_seal() -> void:
	var c := BossInk.data().outline_color
	assert_float(c.get_luminance()).is_less(0.15)
	assert_float(c.r - maxf(c.g, c.b)).is_less(0.05)
	assert_float(c.a).is_equal(1.0)


## 구운 그림 재질(EnemyLook)과 3D 재질(EnemySprite3D)이 같은 테두리 값, 일반 적도 얇은 윤곽 (2026-12-03).
func test_baked_and_live_materials_share_the_outline() -> void:
	var d := BossInk.data()
	var keep := [d.boss_outline_px, d.boss_outline_alpha, d.mid_outline_px, d.mid_outline_alpha]
	d.boss_outline_px = 3.0  # 다른 값으로 바꿔도 두 재질에 같이 가는지 본다
	d.boss_outline_alpha = 0.9
	d.mid_outline_px = 2.0
	d.mid_outline_alpha = 0.7
	EnemyLook._cache.clear()
	_check_materials()
	d.boss_outline_px = keep[0]
	d.boss_outline_alpha = keep[1]
	d.mid_outline_px = keep[2]
	d.mid_outline_alpha = keep[3]
	EnemyLook._cache.clear()


func _check_materials() -> void:
	var boss: EnemyData = load(BOSS)
	var baked := EnemyLook.material_for(boss)
	var live := EnemySprite3D.material_for(boss, EnemySprite3D.live_data(boss), null)
	var o := BossInk.data().outline(2)
	for m: ShaderMaterial in [baked, live]:
		assert_float(float(m.get_shader_parameter("ink_outline_px"))).is_equal(o.x)
		assert_float(float(m.get_shader_parameter("ink_outline_alpha"))).is_equal(o.y)
		assert_object(m.get_shader_parameter("ink_outline_color")).is_equal(BossInk.data().outline_color)
	var mid := EnemyLook.material_for(load(MID))
	assert_float(float(mid.get_shader_parameter("ink_outline_px"))).is_equal(BossInk.data().outline(1).x)
	var plain := EnemyLook.material_for(load(SOLDIER))
	assert_object(plain).is_not_null()
	if plain:  # 일반 적도 얇은 윤곽 (2026-12-03)
		assert_float(float(plain.get_shader_parameter("ink_outline_alpha"))).is_equal(BossInk.data().outline(0).y)


## 두 셰이더 모두 같은 이름의 테두리 값을 받는다 (헤드리스는 셰이더를 컴파일하지 않으니 글자로 본다).
func test_both_shaders_declare_the_outline_uniforms() -> void:
	for path in SHADERS:
		var src := FileAccess.get_file_as_string(path)
		for u in ["uniform float ink_outline_px", "uniform float ink_outline_alpha", "uniform vec4 ink_outline_color"]:
			assert_bool(src.contains(u)).override_failure_message("%s: %s" % [path, u]).is_true()


## 3D 대장도 켜면 먹 테두리 재질 (실제 적 노드).
func test_live_commander_sprite_gets_the_outline() -> void:
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(BOSS)
	add_child(auto_free(e))
	ProjectSettings.set_setting(Switch.SETTING, was)
	var m := e.sprite.material as ShaderMaterial
	assert_float(float(m.get_shader_parameter("ink_outline_alpha"))).is_equal(BossInk.data().outline(2).y)


## 고리: 우두머리 > 중간 > 0, 그 적이 예고 중이면 ring_windup_mult배로 옅게 (예고를 가리지 않게).
func test_ring_fades_while_the_enemy_winds_up() -> void:
	var e := _enemy(BOSS)
	var full := BossInk.ring_alpha(e)
	assert_float(full).is_equal(BossInk.data().ring(2).y)
	assert_float(BossInk.ring_alpha(_enemy(MID))).is_equal(BossInk.data().ring(1).y)
	assert_float(BossInk.ring_alpha(_enemy(SOLDIER))).is_equal(0.0)
	e.attack.state = EnemyAttack.State.WINDUP
	assert_float(BossInk.ring_alpha(e)).is_equal_approx(full * BossInk.data().ring_windup_mult, 0.0001)
	assert_float(BossInk.data().ring_windup_mult).is_less(1.0)


func _enemy(path: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	return e


## --- 대비색 (사용자 0.4.3 "대비색을 빨리 하자") ---

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]


## 네 전장 모두 대비색이 있고, 붉은 인주가 아니며, 바닥색과 멀다 (보색 쪽).
func test_every_stage_has_a_non_red_contrast_far_from_its_floor() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var c := st.boss_contrast_color
		assert_float(c.a).override_failure_message(id).is_greater(0.0)
		assert_bool(c.r > 0.6 and c.g < 0.5 and c.b < 0.5).override_failure_message("%s red %s" % [id, c]).is_false()
		var f := st.floor_base
		var dist := Vector3(c.r - f.r, c.g - f.g, c.b - f.b).length()
		assert_float(dist).override_failure_message("%s %s vs floor %s" % [id, c, f]).is_greater(0.4)


## 대비색은 선명한 보라가 아니다 (12-15 기술 색 주인: 보라는 사임당만, 대장은 선명한 보라를 피한다 — 12-16 초충도·묵포도 보라 기운 고침).
func test_no_stage_contrast_is_vivid_purple() -> void:
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st == null or st.boss_contrast_color.a <= 0.0:
			continue
		var c := st.boss_contrast_color
		var purple := c.h > 0.66 and c.h < 0.9 and c.s > 0.35 and c.v > 0.3
		assert_bool(purple).override_failure_message("%s 보라 대비색 %s" % [f, c]).is_false()


## 대비색은 금빛이 아니다 (12-17 메인 '금=기꺾만': 우두머리 몸 둘레 금빛 후광을 세 검토가 모두 지적). 받아치기 창·광폭 터짐도 금빛 아님.
func test_no_gold_glow_on_bosses() -> void:
	var gold := func(c: Color) -> bool: return c.h > 0.08 and c.h < 0.17 and c.s > 0.35 and c.v > 0.6
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st and st.boss_contrast_color.a > 0.0:
			assert_bool(gold.call(st.boss_contrast_color)).override_failure_message("%s 금빛 대비색" % f).is_false()
	assert_bool(gold.call(BossCounter.DATA.color)).is_false()
	assert_bool(gold.call(BossFrenzyData.new().burst_gold)).is_false()


## 우두머리 테두리빛은 대비색 쪽으로 많이, 중간 우두머리는 덜, 일반 적은 그대로 (채도 1). 대비색이 없으면 아무것도 안 바뀐다.
func test_contrast_pulls_boss_rim_more_than_mid_and_leaves_trash() -> void:
	var col := Color(0.36, 0.26, 0.8, 1)
	var d := BossInk.data()
	var out := {}
	for p in [BOSS, MID, SOLDIER]:
		var e: EnemyData = load(p)
		var m := ShaderMaterial.new()
		m.set_shader_parameter("rim_color", e.rim_color)
		m.set_shader_parameter("rim_width", e.rim_width)
		BossInk.apply_contrast(m, e, col)
		var rc: Color = m.get_shader_parameter("rim_color")
		out[p] = [Vector3(rc.r - col.r, rc.g - col.g, rc.b - col.b).length(), Vector3(rc.r - e.rim_color.r, rc.g - e.rim_color.g, rc.b - e.rim_color.b).length(), float(m.get_shader_parameter("body_sat"))]
	assert_float(out[BOSS][2]).is_equal(d.boss_contrast_sat)
	assert_float(out[MID][2]).is_equal(d.mid_contrast_sat)
	assert_float(out[SOLDIER][2]).is_equal(1.0)
	assert_float(out[SOLDIER][1]).is_equal(0.0)  # 일반 적 테두리 그대로
	assert_float(out[BOSS][1]).is_greater(out[MID][1])  # 우두머리가 더 많이 기운다
	var e2: EnemyData = load(BOSS)
	var off := ShaderMaterial.new()
	off.set_shader_parameter("rim_color", e2.rim_color)
	BossInk.apply_contrast(off, e2, Color(0, 0, 0, 0))
	assert_object(off.get_shader_parameter("rim_color")).is_equal(e2.rim_color)
	assert_float(float(off.get_shader_parameter("body_sat"))).is_equal(1.0)


## 구운 그림과 3D 재질이 같은 대비 값, 전장이 바뀌면 다른 재질 (캐시가 전장을 넘지 않는다).
func test_contrast_is_shared_by_baked_and_live_and_per_stage() -> void:
	var keep := BossInk.stage_color
	var boss: EnemyData = load(BOSS)
	BossInk.stage_color = Color(0.75, 0.88, 1, 1)
	var a := EnemyLook.material_for(boss)
	var live := EnemySprite3D.material_for(boss, EnemySprite3D.live_data(boss), null)
	for key in ["rim_color", "body_sat", "halo_alpha", "ghost_rim_mix"]:
		assert_str(var_to_str(live.get_shader_parameter(key))).override_failure_message(key).is_equal(var_to_str(a.get_shader_parameter(key)))
	BossInk.stage_color = Color(1, 0.82, 0.4, 1)
	var b := EnemyLook.material_for(boss)
	assert_object(b).is_not_same(a)
	assert_object(b.get_shader_parameter("rim_color")).is_not_equal(a.get_shader_parameter("rim_color"))
	BossInk.stage_color = keep


## 두 셰이더 모두 채도 값을 받는다.
func test_both_shaders_declare_body_sat() -> void:
	for path in SHADERS:
		var src := FileAccess.get_file_as_string(path)
		assert_bool(src.contains("uniform float body_sat = 1.0")).override_failure_message(path).is_true()
		assert_bool(src.contains("if (body_sat != 1.0) {")).override_failure_message(path + ": 일반 적은 채도 계산을 건너뛴다 (Codex 86163bb0)").is_true()
		assert_int(src.count("body_sat);")).override_failure_message(path).is_equal(1)  # 계산은 갈래 안 한 곳뿐


## Codex 34411b53 ②: 폭만 남고 진하기 0이면 (또는 반대) 재질은 폭 0 → 망령 테두리 자리가 예전 그대로.
func test_half_off_outline_sends_zero_width() -> void:
	var d := BossInk.data()
	var keep := [d.boss_outline_px, d.boss_outline_alpha]
	var m := ShaderMaterial.new()
	d.boss_outline_px = 3.0
	d.boss_outline_alpha = 0.0
	BossInk.apply(m, load(BOSS))
	assert_float(float(m.get_shader_parameter("ink_outline_px"))).is_equal(0.0)
	d.boss_outline_px = 0.0
	d.boss_outline_alpha = 0.9
	BossInk.apply(m, load(BOSS))
	assert_float(float(m.get_shader_parameter("ink_outline_alpha"))).is_equal(0.0)
	d.boss_outline_px = keep[0]
	d.boss_outline_alpha = keep[1]
	for path in SHADERS:  # 셰이더도 같은 규칙 (폭·진하기 둘 다 있을 때만 망령 테두리를 민다)
		var src := FileAccess.get_file_as_string(path)
		assert_bool(src.contains("(ink_outline_alpha > 0.0 && ink_outline_px > 0.0) ? ink_outline_px : 0.0")).override_failure_message(path).is_true()
		assert_bool(src.contains("rim_width + ink_outline_px")).override_failure_message(path).is_false()


## Codex 34411b53 ①: 3D 화면 셰이더의 테두리·번짐 표본은 모두 화면 밖이면 0 (a_in) — 맨 texture(...).a 합이 없다.
func test_live_shader_rim_samples_are_masked_to_the_frame() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/enemy_live_body.gdshaderinc")
	var start := src.find("float ink_px")
	var stop := src.find("float halo =")
	assert_int(start).is_greater(0)
	var part := src.substr(start, stop - start)
	for line in part.split("\n"):
		if "texture(TEXTURE" in line:  # 한 줄의 표본마다 a_in으로 감쌌다
			assert_bool(line.count("texture(TEXTURE") == line.count("a_in(")).override_failure_message(line).is_true()


## 거인 테두리 보정 (12-20 소다 회색 조사): 그림 배율이 사람 대장보다 큰 초거대는 테두리 폭·번짐을 ref/배율로 줄여 화면 두께를 맞춘다.
func test_giant_rim_fit_pure() -> void:
	assert_float(BossInk.rim_fit(2.43, 1.0)).is_equal(1.0)  # 작은 그림은 그대로 (키우지 않음)
	assert_float(BossInk.rim_fit(2.43, 4.86)).is_equal_approx(0.5, 0.001)
	assert_float(BossInk.rim_fit(0.0, 3.0)).is_equal(1.0)  # 끔


func test_live_giant_rim_is_thinner_and_human_boss_is_not() -> void:
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var giant := _enemy("res://data/enemies/tsushima_pirate_chief.tres")
	var human := _enemy(BOSS)
	ProjectSettings.set_setting(Switch.SETTING, was)
	var gm := giant.sprite.material as ShaderMaterial
	var base: Vector2 = gm.get_meta(&"rim_base")
	var k := BossInk.rim_fit(BossInk.data().giant_rim_ref_look, giant.data.sprite_scale * EnemySprite.look(giant))
	assert_float(k).is_less(0.7)
	assert_float(float(gm.get_shader_parameter("rim_width"))).is_equal_approx(base.x * k, 0.001)
	assert_float(float(gm.get_shader_parameter("halo_alpha"))).is_equal_approx(base.y * k, 0.001)
	assert_bool((human.sprite.material as ShaderMaterial).has_meta(&"rim_base")).is_false()


## 정예·중장·대장은 먹 테두리만 (사용자 12-22 "대장 주위 흰색 오라 빼자"): 구운 그림·3D 모두 바깥 번짐 0, 밝은 테 진하기 0. 졸병은 그대로.
func test_no_light_rim_or_halo_from_elites_up() -> void:
	var keep := BossInk.stage_color
	BossInk.stage_color = Color(0.9, 0.95, 1, 1)
	for id: String in ["myeongnyang_kurushima", "noryang_shimazu", "waegun_commander", "waegun_drummer", "my_raid_warrior"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var mats: Array[ShaderMaterial] = [EnemyLook.material_for(d)]
		var live := EnemySprite3D.live_data(d)
		if live:
			mats.append(EnemySprite3D.material_for(d, live, null))
		for m in mats:
			assert_float(float(m.get_shader_parameter("halo_alpha"))).override_failure_message(id).is_equal(0.0)
			assert_float((m.get_shader_parameter("rim_color") as Color).a).override_failure_message(id).is_equal(0.0)
			assert_float(float(m.get_shader_parameter("ink_outline_px"))).override_failure_message(id).is_greater(0.0)  # 먹 테두리는 남음
	var grunt := EnemyLook.material_for(load("res://data/enemies/waegun_soldier.tres") as EnemyData)
	assert_float((grunt.get_shader_parameter("rim_color") as Color).a).is_greater(0.0)
	BossInk.stage_color = keep


## 정예 성질 테두리 색은 성질을 알리는 표시라 남는다 (번짐만 없음).
func test_elite_trait_rim_stays() -> void:
	var affix := EliteAffixData.new()
	affix.id = &"aura_test"
	affix.rim_color = Color(0.2, 0.9, 0.3, 1.0)
	var m := EnemyLook.material_for(load("res://data/enemies/my_raid_warrior.tres") as EnemyData, affix)
	var rim := m.get_shader_parameter("rim_color") as Color
	assert_float(rim.a).is_greater(0.5)
	assert_float(rim.h).is_equal_approx(affix.rim_color.h, 0.02)  # 색 맞추기(color_fix)가 채도만 조금 다듬는다
	assert_float(float(m.get_shader_parameter("halo_alpha"))).is_equal(0.0)
