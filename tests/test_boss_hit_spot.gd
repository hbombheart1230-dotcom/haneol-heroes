extends GdUnitTestSuite
## 맞은 데만 번쩍 (BossHitSpot, 메인 12-23): 틀 대장은 매 타 맞은 자리 둘레만 밝아졌다 마르고, 몸 전체 번쩍은 큰 타에만.
## 단계마다 크기·길이·세기가 다르고 (갑옷 < 휘청 < 기꺾, 무적 없음), 몸이 이미 밝으면 약하게. 잡몹·정예는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const TRASH := preload("res://data/enemies/chaser.tres")
const DATA := preload("res://data/feel/boss_hit_tiers.tres")

var player: Player
var sp: EnemySpawner
var now_ms := 5000


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now_ms = 5000
	GameTime.clock = func() -> float: return float(now_ms)


func after_test() -> void:
	GameTime.clock = Callable()
	EnemyAttack.active_windups = 0


func _spawn(d: EnemyData) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


func test_values_step_up_by_tier() -> void:
	assert_float(DATA.bounce.spot_glow).is_equal(0.0)  # 무적: 없음 (튕김)
	assert_float(DATA.armor.spot_glow).is_between(0.5, 0.7)  # 갑옷도 "맞긴 맞았다"는 읽힘
	assert_float(DATA.stagger.spot_glow).is_greater(DATA.armor.spot_glow + 0.1)
	assert_float(DATA.groggy.spot_glow).is_greater(DATA.stagger.spot_glow + 0.1)  # 기꺾은 크기보다 세기로
	assert_float(DATA.armor.spot_radius).is_less(DATA.stagger.spot_radius)
	assert_float(DATA.stagger.spot_radius).is_between(45.0, 60.0)
	assert_float(DATA.groggy.spot_radius).is_between(58.0, 62.0)  # 72는 몸 절반을 덮음
	for r: BossHitTierRow in [DATA.armor, DATA.stagger, DATA.groggy]:
		assert_float(r.spot_time).is_between(0.05, 0.12)  # 초당 12번쯤까지 매 타
	assert_float(DATA.spot_bright_mult).is_less(0.5)
	assert_float(DATA.stagger.spot_hold).is_between(0.05, 0.12)  # 영웅 획이 옅어진 뒤에도 보이게
	assert_float(BossHitSpot.glow_at(50.0, 100.0, 0.8, 80.0)).is_equal(0.8)
	assert_float(BossHitSpot.glow_at(190.0, 100.0, 0.8, 80.0)).is_equal(0.0)
	assert_bool(DATA.body_flash_big_only).is_true()


func test_pure_spot_and_fade() -> void:
	# 영웅이 아래에서 위로 침 (dir 위쪽): 맞은 자리는 몸 가운데 아래쪽, 세로는 눕힘 절반
	var p := BossHitSpot.spot_at(Vector2(10, 20), Vector2.UP, 40.0, 0.5)
	assert_vector(p).is_equal_approx(Vector2(10, 30), Vector2(0.01, 0.01))
	assert_vector(BossHitSpot.spot_at(Vector2.ZERO, Vector2.RIGHT, 40.0, 0.5)).is_equal_approx(Vector2(-20, 0), Vector2(0.01, 0.01))
	assert_vector(BossHitSpot.spot_at(Vector2(3, 4), Vector2.ZERO, 40.0, 0.5)).is_equal(Vector2(3, 4))
	assert_float(BossHitSpot.glow_at(0.0, 100.0, 0.8)).is_equal_approx(0.8, 0.001)
	assert_float(BossHitSpot.glow_at(25.0, 100.0, 0.8)).is_equal_approx(0.8, 0.001)
	assert_float(BossHitSpot.glow_at(62.5, 100.0, 0.8)).is_equal_approx(0.4, 0.001)
	assert_float(BossHitSpot.glow_at(100.0, 100.0, 0.8)).is_equal(0.0)
	assert_float(BossHitSpot.glow_at(10.0, 0.0, 0.8)).is_equal(0.0)


## 매 타 켜지고 (쉼 없음), 단계 값대로, 마르면 꺼진다.
func test_every_hit_lights_then_dries() -> void:
	var b := _spawn(BOSS)
	var m := b.sprite.material as ShaderMaterial
	assert_object(m).is_not_null()
	BossHitSpot.hit(b, DATA.armor, Vector2.UP, DATA)
	assert_float(float(m.get_shader_parameter(&"hit_glow"))).is_equal_approx(DATA.armor.spot_glow, 0.001)
	var s0: Vector3 = m.get_shader_parameter(&"hit_spot")
	assert_float(s0.z).is_greater(0.0)
	now_ms += 20
	BossHitSpot.hit(b, DATA.stagger, Vector2.UP, DATA)  # 바로 다음 타도 켜진다
	assert_int(int(b.get_meta(BossHitSpot.COUNT))).is_equal(2)
	var s1: Vector3 = m.get_shader_parameter(&"hit_spot")
	assert_float(s1.z).is_greater(s0.z)  # 휘청이 더 크다
	assert_float(float(m.get_shader_parameter(&"hit_glow"))).is_equal_approx(DATA.stagger.spot_glow, 0.001)
	now_ms += int(DATA.stagger.spot_hold * 1000.0 * 0.9)
	BossHitSpot.tick(b)
	assert_float(float(m.get_shader_parameter(&"hit_glow"))).is_equal_approx(DATA.stagger.spot_glow, 0.001)  # 획이 지나갈 때까지 그대로
	now_ms += int(DATA.stagger.spot_hold * 1000.0 * 0.1 + DATA.stagger.spot_time * 1000.0 * 0.6) + 1
	BossHitSpot.tick(b)
	assert_float(float(m.get_shader_parameter(&"hit_glow"))).is_between(0.01, DATA.stagger.spot_glow - 0.01)
	now_ms += 200
	BossHitSpot.tick(b)
	assert_float(float(m.get_shader_parameter(&"hit_glow"))).is_equal(0.0)
	assert_bool(b.has_meta(BossHitSpot.META)).is_false()
	BossHitSpot.hit(b, DATA.bounce, Vector2.UP, DATA)  # 무적: 안 켬
	assert_bool(b.has_meta(BossHitSpot.META)).is_false()


## 몸 전체가 이미 밝으면 (예고·받아치기·몸 전체 번쩍) 약하게.
func test_weaker_while_body_is_bright() -> void:
	var b := _spawn(BOSS)
	var m := b.sprite.material as ShaderMaterial
	b.sprite.modulate = Color(1.6, 1.6, 1.6, 1.0)
	assert_bool(BossHitSpot.bright(b)).is_true()
	BossHitSpot.hit(b, DATA.stagger, Vector2.UP, DATA)
	assert_float(float(m.get_shader_parameter(&"hit_glow"))).is_equal_approx(DATA.stagger.spot_glow * DATA.spot_bright_mult, 0.001)
	b.sprite.modulate = Color(1, 1, 1, 2.5)  # 번쩍 양이 실림
	assert_bool(BossHitSpot.bright(b)).is_true()
	b.sprite.modulate = Color.WHITE
	assert_bool(BossHitSpot.bright(b)).is_false()


## 몸 전체 번쩍: 틀 대장은 큰 타에만, 잡몹은 늘.
func test_body_flash_only_on_big_hits_for_bosses() -> void:
	var b := _spawn(BOSS)
	var big := Feedback.feel_data().big_hit_damage
	assert_bool(BossHitTier.body_flash(b, 5, false)).is_false()
	assert_bool(BossHitTier.body_flash(b, 5, true)).is_true()
	assert_bool(BossHitTier.body_flash(b, big, false)).is_true()
	var t := _spawn(TRASH)
	assert_bool(BossHitTier.body_flash(t, 5, false)).is_true()
	var off := DATA.duplicate() as BossHitTierData
	off.body_flash_big_only = false
	assert_bool(BossHitTier.body_flash(b, 5, false, off)).is_true()


## 두 적 셰이더가 같은 값을 읽는다 (2D 시트·실시간 3D).
func test_both_enemy_shaders_use_the_spot() -> void:
	assert_str(FileAccess.get_file_as_string("res://shaders/enemy_tone.gdshaderinc")).contains("uniform vec3 hit_spot")
	for p: String in ["res://shaders/enemy_live_body.gdshaderinc", "res://shaders/enemy_rim.gdshader"]:
		var src := FileAccess.get_file_as_string(p)
		assert_str(src).contains("enemy_tone.gdshaderinc")
		assert_str(src).contains("hit_spot_amount(")
