extends GdUnitTestSuite
## 처치 한 박자 + 먹 튀김 (feel/enemy-react): 멈춤 설정 끔을 지킴, 한 프레임 20마리, 조각 상한.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	Feedback.instance = null
	GameTime.tracing = false
	GameTime.trace.clear()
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


## 처치 멈춤은 간격 규칙으로 한 번만: 멈춤 기록(GameTime.trace)으로 센다. 끝난 뒤 is_stopped()를 보면 적 20마리를 만드는 실제 시간이
## 멈춤(0.07초)보다 길어 이미 풀려 있어 혼자 돌려도 실패했다 (통합 12-02, bcd701d2부터).
func test_twenty_kills_in_one_frame_cap_ink_and_beat() -> void:
	var f := _feedback(true)
	GameTime.tracing = true
	GameTime.trace.clear()
	for i in 20:
		_kill_one(f)
	GameTime.tracing = false
	assert_int(f.kill_fx.corpse_count()).is_less_equal(f.feel.max_corpses)
	assert_int(f.kill_fx.drop_count()).is_less_equal(f.feel.max_drops)
	var kills := GameTime.trace.filter(func(t: Array) -> bool: return String(t[3]).begins_with("feedback_kill.gd"))
	assert_int(kills.size()).is_equal(1)
	assert_float(float(kills[0][1])).is_equal_approx(f.feel.kill_freeze, 0.0001)


func test_ink_bits_are_capped() -> void:
	var k: KillFx = auto_free(KillFx.new())
	for i in k.feel.max_kill_bits * 2:
		k.death_burst(Vector2(i, 0), &"paper", true)
	assert_int(k.bit_count()).is_less_equal(k.feel.max_kill_bits)
	assert_int(k.bit_count()).is_greater(0)


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)
