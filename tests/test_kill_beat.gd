extends GdUnitTestSuite
## 처치 한 박자 + 먹 튀김 (feel/enemy-react): 멈춤 설정 끔을 지킴, 한 프레임 20마리, 조각 상한.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")


func after_test() -> void:
	Feedback.instance = null
	GameTime.reset()


func _feedback(stop_on: bool) -> Feedback:
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	var p: Player = auto_free(Player.new())
	var c := SkillCaster.new()
	c.name = "SkillCaster"
	c.player = p
	c.hit_stop_enabled = stop_on
	p.add_child(c)
	add_child(p)
	f.player = p
	add_child(f)
	return f


func _feedback_beside(stop_on: bool) -> Feedback:  # BossSim 배치: 캐스터를 영웅 옆에 둔다
	var f := _feedback(true)
	f.player.get_node("SkillCaster").queue_free()
	var c := SkillCaster.new()
	c.player = f.player
	c.hit_stop_enabled = stop_on
	add_child(auto_free(c))
	return f


func test_kill_beat_respects_hit_stop_off_for_caster_beside_hero() -> void:
	var f := _feedback_beside(false)
	_kill_one(f)
	assert_bool(GameTime.is_stopped()).is_false()


func _kill_one(f: Feedback) -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.target = f.player
	e.health.damage(9999)


func test_kill_beat_stops_time_when_enabled() -> void:
	var f := _feedback(true)
	_kill_one(f)
	assert_bool(GameTime.is_stopped()).is_true()


func test_kill_beat_respects_hit_stop_off() -> void:
	var f := _feedback(false)
	_kill_one(f)
	assert_bool(GameTime.is_stopped()).is_false()


func test_twenty_kills_in_one_frame_cap_ink_and_beat() -> void:
	var f := _feedback(true)
	for i in 20:
		_kill_one(f)
	assert_int(f.kill_fx.corpse_count()).is_less_equal(f.feel.max_corpses)
	assert_int(f.kill_fx.drop_count()).is_less_equal(f.feel.max_drops)
	assert_bool(GameTime.is_stopped()).is_true()  # 간격 규칙으로 한 번만 걸린다


func test_ink_bits_are_capped() -> void:
	var k: KillFx = auto_free(KillFx.new())
	for i in k.feel.max_kill_bits * 2:
		k.death_burst(Vector2(i, 0), &"paper", true)
	assert_int(k.bit_count()).is_less_equal(k.feel.max_kill_bits)
	assert_int(k.bit_count()).is_greater(0)
