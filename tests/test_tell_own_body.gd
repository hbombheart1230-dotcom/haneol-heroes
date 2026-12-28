extends GdUnitTestSuite
## 예고 띠가 치는 적의 몸짓을 덮지 않게 (12-29): 졸병의 몸 자리에서만 옅게, 영웅 둘레·판정·층은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
var _alpha: float


func before_test() -> void:
	_alpha = TelegraphStyleData.default().own_alpha


func after_test() -> void:
	TelegraphStyleData.default().own_alpha = _alpha


func _foe(id: String, at: Vector2) -> Enemy:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load("res://data/enemies/%s.tres" % id)
	e.position = at
	e.target = p
	add_child(e)
	e.set_physics_process(false)
	e.attack.state = EnemyAttack.State.READY
	assert_bool(EnemyAttackPhase.begin(e.attack, e.global_position, p)).is_true()
	return e


func _rim(e: Enemy) -> TelegraphRim:
	return e.get_node("TelegraphRim") as TelegraphRim


func test_grunt_tell_fades_only_over_its_own_body() -> void:
	var e := _foe("waegun_soldier", Vector2(-80, 80))
	var rim := _rim(e)
	var z := rim.z_index
	rim._process(0.016)
	var m := rim.material as ShaderMaterial
	assert_object(m).is_not_null()
	assert_object(rim.fill_top.material).is_same(m)
	assert_int(rim.z_index).is_equal(z)
	var box := TellOwnBody.body(e)
	assert_vector(m.get_shader_parameter(&"body")).is_equal(box.position)
	assert_float(box.position.x).is_equal(e.global_position.x)
	assert_float(box.position.y).is_less(e.global_position.y)
	assert_float(m.get_shader_parameter(&"own_alpha")).is_between(0.15, 0.25)  # 사라지지는 않는다
	assert_vector(m.get_shader_parameter(&"hero")).is_equal((e.target as Player).global_position)
	assert_float((m.get_shader_parameter(&"hero_keep") as Vector2).x).is_greater_equal(40.0)  # 영웅 발밑은 그대로


func test_switch_off_and_big_foes_and_running_charge_stay_as_before() -> void:
	var e := _foe("waegun_soldier", Vector2(-80, 80))
	var rim := _rim(e)
	rim._process(0.016)
	TelegraphStyleData.default().own_alpha = 1.0
	rim._process(0.016)
	assert_object(rim.material).is_null()
	assert_object(rim.fill_top.material).is_null()
	TelegraphStyleData.default().own_alpha = _alpha
	assert_bool(TellOwnBody.applies(e)).is_true()
	e.data = e.data.duplicate()
	e.data.is_elite = true
	assert_bool(TellOwnBody.applies(e)).is_false()


## 원은 테가 피할 자리의 전부: 0.6 아래로 안 내려가고, 어깨 아래에서는 그대로. 띠·부채꼴은 온 몸에서 own_alpha.
func test_round_tell_keeps_its_rim() -> void:
	for id: String in ["jurchen_soldier", "cc_mouse", "waegun_soldier"]:
		var e := _foe(id, Vector2(-80, 80))
		e.attack.data = e.data.attack  # 여진 전사는 버릇으로 돌진을 고르기도 한다: 여기서는 제 원 공격
		var rim := _rim(e)
		rim._process(0.016)
		var m := rim.material as ShaderMaterial
		var is_round := id != "waegun_soldier"
		assert_bool(TellOwnBody.is_round(e)).is_equal(is_round)
		if is_round:
			assert_float(m.get_shader_parameter(&"own_alpha")).is_greater_equal(0.6)
			assert_float(m.get_shader_parameter(&"above_y")).is_between(e.global_position.y - 120.0, e.global_position.y - 70.0)
		else:
			assert_float(m.get_shader_parameter(&"own_alpha")).is_less(0.3)
			assert_float(m.get_shader_parameter(&"above_y")).is_greater(e.global_position.y + 1000.0)


## 옅어지는 몫을 셰이더와 같은 식으로: 영웅 45px 안은 하나도 안 옅고, 몸 밖도 그대로.
func test_hero_feet_are_never_dimmed() -> void:
	var src := (load("res://shaders/tell_own_body.gdshader") as Shader).code
	assert_str(src).contains("smoothstep(hero_keep.x, hero_keep.y, distance(at, hero))")
	assert_str(src).contains("mix(1.0, own_alpha, inside * far)")
	var s := TelegraphStyleData.default()
	assert_float(s.own_hero_keep.x).is_less(s.own_hero_keep.y)
	assert_float(s.own_soft).is_greater(0.0)  # smoothstep 두 끝이 같으면 정해지지 않는다
