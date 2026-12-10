extends GdUnitTestSuite
## 광개토 낙뢰 '기 모았다 쾅' (사용자 2026-12-08, ChargeBuildupFx): 모을수록 번개 기운·어두운 하늘이 차오르고, 놓으면
## 끝 큰 벼락까지 붙잡았다가 쾅에 번쩍이며 밝아진다. 그림만 (판정·피해 그대로). 숫자는 데이터에서 읽는다.

const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const DT := 1.0 / 60.0

var player: Player
var arena: Node2D
var enemies: Array = []


func before_test() -> void:
	GameTime.reset()
	enemies = []
	arena = Node2D.new()
	arena.name = "Arena"
	add_child(auto_free(arena))
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = GW
	add_child(player)
	player.global_position = Vector2(300, 300)


func after_test() -> void:
	GameTime.reset()
	var fx := ChargeBuildupFx.of(player)
	if fx:
		fx.free()


func _data() -> ChargeBuildupData:
	return (GW.kit.charge as LightningSkill).buildup


func test_data_is_brush_and_not_red() -> void:
	var d := _data()
	assert_object(d).is_not_null()
	assert_object(d.spark_art).is_not_null()
	assert_object(d.sky_art).is_not_null()
	assert_float(d.sky_max).is_between(0.1, 0.6)  # 적 예고가 읽히게 너무 어둡지 않게
	for c: Color in [d.spark_color, d.flash_color]:
		assert_float(c.r - c.g).is_less(0.25)  # 빨강은 적 예고 전용


## 모을수록 차오름: 하늘 진하기·번개 획 수. 하늘은 바닥(Arena) 바로 위 층.
func test_charging_builds_sky_and_sparks() -> void:
	var d := _data()
	var fx := ChargeBuildupFx._make(player, d)
	fx.charge(0.2)
	fx._process(DT)
	var low := fx.sky_a
	var low_n := fx._sparks.size()
	fx.charge(1.0)
	fx._flicker_left = 0.0
	fx._process(DT)
	assert_float(fx.sky_a).is_equal_approx(d.sky_max, 0.001)
	assert_float(low).is_less(fx.sky_a)
	assert_int(fx._sparks.size()).is_equal(d.spark_count.y)
	assert_int(low_n).is_less(fx._sparks.size())
	assert_object(fx._sky.get_parent()).is_same(arena)
	assert_vector(fx.global_position).is_equal(player.global_position)


## 놓으면 큰 벼락까지 붙잡고, 쾅에 번쩍 → 밝아지며 사라진다. 다 못 모으고 놓으면 바로 밝아진다.
func test_release_holds_until_boom_then_fades() -> void:
	var d := _data()
	var fx := ChargeBuildupFx._make(player, d)
	fx.charge(1.0)
	fx._process(DT)
	ChargeBuildupFx.release(player, 0.4)
	assert_int(fx.state).is_equal(ChargeBuildupFx.State.HOLD)
	fx._process(0.2)
	assert_float(fx.sky_a).is_equal_approx(d.sky_max, 0.001)  # 붙잡는 중
	ChargeBuildupFx.boom(player)
	assert_float(fx._flash_left).is_greater(0.0)
	assert_int(fx.state).is_equal(ChargeBuildupFx.State.FADE)
	fx._process(d.fade_time + d.flash_time + 0.05)
	assert_bool(fx.is_queued_for_deletion()).is_true()


func test_short_release_fades_at_once() -> void:
	var fx := ChargeBuildupFx._make(player, _data())
	fx.charge(0.5)
	ChargeBuildupFx.release(player, 0.0)
	assert_int(fx.state).is_equal(ChargeBuildupFx.State.FADE)


## 낙뢰를 다 모아 쓰면: 놓는 순간 붙잡고, 끝 큰 벼락이 떨어질 때 쾅. 피해는 스위치와 상관없이 같다.
func test_full_lightning_cast_booms_on_the_big_bolt() -> void:
	var s := GW.kit.charge as LightningSkill
	var fx := ChargeBuildupFx._make(player, s.buildup)
	fx.charge(1.0)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = player.global_position + Vector2(120, 0)
	enemies.append(e)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies
	ctx.skill = s
	s.cast(ctx, 1.0)
	assert_int(fx.state).is_equal(ChargeBuildupFx.State.HOLD)
	for i in 90:  # 큰 벼락 = 0.065 × 16 + 0.1 = 1.14초 (12-07 '빨리 많이')
		for n in get_children():
			if n is WaveRake and not n.is_queued_for_deletion():
				(n as WaveRake)._physics_process(DT)
	assert_int(fx.state).is_equal(ChargeBuildupFx.State.FADE)  # 큰 벼락 = 쾅
	assert_float(fx._flash_left).is_greater(0.0)


## 이어 치기로 다시 시전돼도 밝아지는 하늘을 다시 붙잡지 않는다 (검토 361b758e).
func test_release_after_boom_does_not_hold_again() -> void:
	var fx := ChargeBuildupFx._make(player, _data())
	fx.charge(1.0)
	ChargeBuildupFx.release(player, 0.4)
	ChargeBuildupFx.boom(player)
	ChargeBuildupFx.release(player, 0.4)
	assert_int(fx.state).is_equal(ChargeBuildupFx.State.FADE)


## 하늘은 낮은 체력 먹빛 바로 뒤 (무대 위험 예고보다 아래).
func test_sky_sits_right_after_low_hp_vignette() -> void:
	var low := Node2D.new()
	low.name = "LowHpVignette"
	arena.add_child(low)
	var hazard := Node2D.new()
	arena.add_child(hazard)
	var fx := ChargeBuildupFx._make(player, _data())
	assert_int(fx._sky.get_index()).is_equal(low.get_index() + 1)
	assert_int(fx._sky.get_index()).is_less(hazard.get_index())
