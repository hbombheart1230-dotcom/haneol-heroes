extends GdUnitTestSuite
## 우두머리·중간 우두머리 먹 테두리 + 발밑 먹 고리 (BossInk, data/feel/boss_ink.tres, 알파 시험 의견 0.4.3):
## 등급(우두머리 > 중간 > 0), 구운 그림·3D 같은 값, 먹색(붉은 인주 아님), 예고 중 고리 옅게.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := "res://data/enemies/waegun_commander.tres"
const MID := "res://data/enemies/waegun_gunner_captain.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const SHADERS := ["res://shaders/enemy_rim.gdshader", "res://shaders/enemy_live.gdshader"]


func test_tiers_boss_mid_and_plain() -> void:
	assert_int(BossInk.tier(load(BOSS))).is_equal(2)
	assert_int(BossInk.tier(load(MID))).is_equal(1)
	assert_int(BossInk.tier(load(SOLDIER))).is_equal(0)
	for p in ["res://data/enemies/boss_general.tres", "res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]:
		assert_int(BossInk.tier(load(p))).override_failure_message(p).is_equal(2)


## 고리는 우두머리가 중간 우두머리보다 진하고 두껍다, 일반 적은 없음.
## 먹 테두리는 사용자 결정(2026-11-30 "먹 테두리 별로야, 끄자")으로 둘 다 0 — 데이터 칸·코드는 남겨 다시 켤 수 있다.
func test_boss_is_stronger_than_mid_and_plain_has_none() -> void:
	var d := BossInk.data()
	assert_str(d.resource_path).is_equal(BossInk.DATA_PATH)
	assert_vector(d.outline(2)).is_equal(Vector2.ZERO)
	assert_vector(d.outline(1)).is_equal(Vector2.ZERO)
	assert_vector(d.outline(0)).is_equal(Vector2.ZERO)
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


## 구운 그림 재질(EnemyLook)과 3D 재질(EnemySprite3D)이 같은 테두리 값, 일반 적은 0.
func test_baked_and_live_materials_share_the_outline() -> void:
	var d := BossInk.data()
	var keep := [d.boss_outline_px, d.boss_outline_alpha, d.mid_outline_px, d.mid_outline_alpha]
	d.boss_outline_px = 3.0  # 지금은 꺼져(0) 있으니 다시 켰을 때 두 재질에 같이 가는지 본다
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
	if plain:
		assert_float(float(plain.get_shader_parameter("ink_outline_alpha"))).is_equal(0.0)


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
